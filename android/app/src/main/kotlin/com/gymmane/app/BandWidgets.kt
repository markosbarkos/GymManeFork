package com.gymmane.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Typeface
import android.text.TextUtils
import android.text.TextPaint
import android.widget.RemoteViews
import androidx.core.content.res.ResourcesCompat
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.text.NumberFormat
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import java.util.concurrent.TimeUnit
import kotlin.coroutines.resume
import kotlin.math.min
import kotlin.math.roundToInt
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull

private object BandArt {
    const val W = 155f
    const val SCALE = 3f
    const val PAD = 16f
    const val ICON_TOP = 15f
    const val ICON = 16f
    const val RING_X = 77.5f
    const val RING_Y = 70f
    const val RING_R = 33f
    const val RING_STROKE = 7f
    const val SHARE = 20f
    const val COUNT_BASE = 128f
    const val COUNT = 21f
    const val LABEL_BASE = 145f
    const val LABEL = 11.5f
    const val HOURS_BASE = 88f
    const val HOURS = 40f
    const val UNIT = 15f
    const val WHEN_BASE = 110f
    const val WHEN = 12.5f
    const val BAR_TOP = 125f
    const val BAR = 8f
    const val GAP = 2f
    const val RADIUS = 24f
    val STAGES = listOf("deep", "light", "rem", "awake", "asleep")

    private var bold: Typeface? = null
    private var semi: Typeface? = null

    class Look(private val data: SharedPreferences, private val night: Boolean) {
        fun color(key: String, day: Int, dark: Int): Int {
            val raw = data.getString(if (night) "${key}_night" else key, null) ?: data.getString(key, null)
            return runCatching { Color.parseColor(raw) }.getOrDefault(if (night) dark else day)
        }

        val text get() = color("band_text", 0xFF1A1713.toInt(), Color.WHITE)
        val dim get() = color("band_dim", 0xFF5F574F.toInt(), 0xFF9A9A9A.toInt())
        val track get() = color("band_track", 0xFFECE8E3.toInt(), 0xFF2B2B2B.toInt())
    }

    fun boldFont(context: Context): Typeface = bold ?: (
        runCatching { ResourcesCompat.getFont(context, R.font.nunito_extrabold) }.getOrNull()
            ?: Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        ).also { bold = it }

    fun semiFont(context: Context): Typeface = semi ?: (
        runCatching { Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/Nunito-SemiBold.ttf") }.getOrNull()
            ?: boldFont(context)
        ).also { semi = it }

    fun canvas(): Pair<Bitmap, Canvas> {
        val px = (W * SCALE).toInt()
        val bitmap = Bitmap.createBitmap(px, px, Bitmap.Config.ARGB_8888)
        return bitmap to Canvas(bitmap).apply { scale(SCALE, SCALE) }
    }

    fun card(canvas: Canvas, data: SharedPreferences, night: Boolean) {
        if (data.getString("widget_card", null) != null) return
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = if (night) 0xFF1C1C1C.toInt() else Color.WHITE }
        canvas.drawRoundRect(RectF(0f, 0f, W, W), RADIUS, RADIUS, paint)
    }

    fun icon(context: Context, canvas: Canvas, res: Int, tint: Int) {
        val drawable = context.getDrawable(res)?.mutate() ?: return
        drawable.setTint(tint)
        drawable.setBounds(0, 0, (ICON * SCALE).toInt(), (ICON * SCALE).toInt())
        canvas.save()
        canvas.translate(PAD, ICON_TOP)
        canvas.scale(1 / SCALE, 1 / SCALE)
        drawable.draw(canvas)
        canvas.restore()
    }

    fun text(font: Typeface, size: Float, tint: Int) = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
        typeface = font
        textSize = size
        color = tint
    }

    fun fitted(paint: TextPaint, text: String, room: Float): String =
        TextUtils.ellipsize(text, paint, room, TextUtils.TruncateAt.END).toString()

    fun steps(context: Context, data: SharedPreferences, night: Boolean): Bitmap {
        val look = Look(data, night)
        val (bitmap, canvas) = canvas()
        card(canvas, data, night)
        val tone = look.color("band_steps", 0xFF3D7A52.toInt(), 0xFF8FA377.toInt())
        icon(context, canvas, R.drawable.ic_band_steps, tone)
        val ring = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = RING_STROKE
            color = look.track
        }
        canvas.drawCircle(RING_X, RING_Y, RING_R, ring)
        val fresh = data.getString("band_today", null) == dayStamp(logicalDay(data))
        val steps = if (fresh) data.getString("steps_value", null)?.toIntOrNull() ?: 0 else 0
        val goal = data.getString("steps_goal", null)?.toIntOrNull() ?: 0
        val share = if (goal > 0) steps.toFloat() / goal else 0f
        if (share > 0f) {
            ring.color = tone
            ring.strokeCap = Paint.Cap.ROUND
            val box = RectF(RING_X - RING_R, RING_Y - RING_R, RING_X + RING_R, RING_Y + RING_R)
            canvas.drawArc(box, -90f, 360f * min(share, 1f), false, ring)
        }
        val pct = text(boldFont(context), SHARE, look.text).apply { textAlign = Paint.Align.CENTER }
        val shown = "${(share * 100).roundToInt()}%"
        val room = (RING_R - RING_STROKE) * 2 - 6
        val wide = pct.measureText(shown)
        if (wide > room) pct.textSize *= room / wide
        val metrics = pct.fontMetrics
        canvas.drawText(shown, RING_X, RING_Y - (metrics.ascent + metrics.descent) / 2, pct)
        val count = text(boldFont(context), COUNT, look.text)
        canvas.drawText(NumberFormat.getIntegerInstance(Locale.US).format(steps), PAD, COUNT_BASE, count)
        val label = text(semiFont(context), LABEL, look.dim)
        canvas.drawText(fitted(label, data.getString("steps_label", null).orEmpty(), W - PAD * 2), PAD, LABEL_BASE, label)
        return bitmap
    }

    fun sleep(context: Context, data: SharedPreferences, night: Boolean): Bitmap {
        val look = Look(data, night)
        val (bitmap, canvas) = canvas()
        card(canvas, data, night)
        icon(context, canvas, R.drawable.ic_band_sleep, look.color("band_moon", 0xFF9A6A12.toInt(), 0xFFE0B15A.toInt()))
        val day = data.getString("sleep_day", null).orEmpty()
        val hours = data.getString("sleep_hours", null).orEmpty().ifEmpty { "—" }
        val big = text(boldFont(context), HOURS, look.text)
        canvas.drawText(hours, PAD, HOURS_BASE, big)
        if (day.isEmpty()) return bitmap
        val unit = text(semiFont(context), UNIT, look.dim)
        canvas.drawText(data.getString("sleep_unit", null).orEmpty(), PAD + big.measureText(hours) + 4, HOURS_BASE, unit)
        val label = text(semiFont(context), WHEN, look.dim)
        canvas.drawText(fitted(label, whenOf(data, day), W - PAD * 2), PAD, WHEN_BASE, label)
        val parts = data.getString("sleep_parts", null).orEmpty().split(',').mapNotNull { item ->
            val bits = item.split(':')
            val minutes = bits.getOrNull(1)?.toIntOrNull() ?: 0
            if (bits.size == 2 && bits[0] in STAGES && minutes > 0) bits[0] to minutes else null
        }
        val total = parts.sumOf { it.second }
        if (total <= 0) return bitmap
        val width = W - PAD * 2
        val room = width - GAP * (parts.size - 1)
        canvas.save()
        canvas.clipPath(Path().apply {
            addRoundRect(RectF(PAD, BAR_TOP, PAD + width, BAR_TOP + BAR), BAR / 2, BAR / 2, Path.Direction.CW)
        })
        var x = PAD
        val fill = Paint(Paint.ANTI_ALIAS_FLAG)
        for ((stage, minutes) in parts) {
            val w = room * minutes / total
            fill.color = look.color("band_$stage", 0xFF3268A0.toInt(), 0xFF7FA8C9.toInt())
            canvas.drawRect(x, BAR_TOP, x + w, BAR_TOP + BAR, fill)
            x += w + GAP
        }
        canvas.restore()
        return bitmap
    }

    private fun whenOf(data: SharedPreferences, day: String): String {
        val today = logicalDay(data)
        if (day == dayStamp(today)) return data.getString("sleep_today", null).orEmpty()
        val yesterday = (today.clone() as Calendar).apply { add(Calendar.DAY_OF_YEAR, -1) }
        if (day == dayStamp(yesterday)) return data.getString("sleep_yesterday", null).orEmpty()
        val parsed = runCatching { SimpleDateFormat("yyyy-MM-dd", Locale.US).parse(day) }.getOrNull() ?: return ""
        return SimpleDateFormat("MMM d", Locale.US).format(parsed)
    }
}

private fun bandOpen(context: Context, route: String, code: Int): PendingIntent = PendingIntent.getActivity(
    context,
    code,
    Intent(context, MainActivity::class.java)
        .putExtra(OPEN_EXTRA, route)
        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
)

abstract class BandWidgetProvider(private val route: String) : DayWidgetProvider() {
    abstract fun art(context: Context, data: SharedPreferences, night: Boolean): Bitmap

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val day = art(context, widgetData, false)
        val night = art(context, widgetData, true)
        val open = bandOpen(context, route, route.hashCode())
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_stats).apply {
                setImageViewBitmap(R.id.widget_image, day)
                setImageViewBitmap(R.id.widget_image_night, night)
                setOnClickPendingIntent(R.id.widget_image, open)
                setOnClickPendingIntent(R.id.widget_image_night, open)
                bindCard(widgetData)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
        scheduleNewDay(context)
    }

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        BandSync.schedule(context, placed = true, now = true)
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        BandSync.cancelIfUnused(context)
    }
}

class StepsWidgetProvider : BandWidgetProvider("steps") {
    override fun art(context: Context, data: SharedPreferences, night: Boolean) = BandArt.steps(context, data, night)
}

class SleepWidgetProvider : BandWidgetProvider("sleep") {
    override fun art(context: Context, data: SharedPreferences, night: Boolean) = BandArt.sleep(context, data, night)
}

object BandSync {
    private const val PERIODIC = "gymmane.band_sync"
    private const val NOW = "gymmane.band_sync_now"
    private val providers = listOf(StepsWidgetProvider::class.java, SleepWidgetProvider::class.java)
    private val waiting = ArrayDeque<() -> Unit>()
    private var headless = false

    @Volatile
    var main: FlutterEngine? = null
        private set

    fun watchMain(engine: FlutterEngine) {
        if (main === engine) return
        main = engine
        engine.addEngineLifecycleListener(object : FlutterEngine.EngineLifecycleListener {
            override fun onPreEngineRestart() {}

            override fun onEngineWillDestroy() {
                if (main === engine) main = null
            }
        })
    }

    fun afterHeadless(work: () -> Unit) {
        if (headless) waiting.addLast(work) else work()
    }

    fun headlessStarted() {
        headless = true
    }

    fun headlessEnded() {
        headless = false
        while (waiting.isNotEmpty()) waiting.removeFirst()()
    }

    private fun placed(context: Context): Boolean {
        val manager = AppWidgetManager.getInstance(context) ?: return false
        return providers.any { manager.getAppWidgetIds(ComponentName(context, it)).isNotEmpty() }
    }

    fun schedule(context: Context, placed: Boolean = placed(context), now: Boolean = false) {
        if (!placed && !XiaomiBridge.signedIn(context)) return
        try {
            val work = WorkManager.getInstance(context)
            work.enqueueUniquePeriodicWork(
                PERIODIC,
                ExistingPeriodicWorkPolicy.UPDATE,
                PeriodicWorkRequestBuilder<BandSyncWorker>(if (placed) 30 else 60, TimeUnit.MINUTES).build()
            )
            if (!now) return
            work.enqueueUniqueWork(
                NOW,
                ExistingWorkPolicy.KEEP,
                OneTimeWorkRequestBuilder<BandSyncWorker>().build()
            )
        } catch (_: RuntimeException) {
            return
        }
    }

    fun cancelIfUnused(context: Context) {
        if (placed(context)) return
        if (XiaomiBridge.signedIn(context)) return schedule(context, placed = false)
        WorkManager.getInstance(context).apply {
            cancelUniqueWork(PERIODIC)
            cancelUniqueWork(NOW)
        }
    }

    fun redraw(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        for (provider in providers) {
            val ids = manager.getAppWidgetIds(ComponentName(context, provider))
            if (ids.isEmpty()) continue
            context.sendBroadcast(
                Intent(context, provider)
                    .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                    .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            )
        }
    }
}

class BandSyncWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        val app = applicationContext
        withContext(Dispatchers.IO) { BandApp.wake(app) }
        if (XiaomiBridge.signedIn(app)) {
            withContext(Dispatchers.Main) {
                val main = BandSync.main
                if (main != null) askMain(main) else runHeadless(app)
            }
        }
        BandSync.redraw(app)
        return Result.success()
    }

    private suspend fun askMain(main: FlutterEngine) {
        withTimeoutOrNull(LIMIT) {
            suspendCancellableCoroutine<Unit> { done ->
                val finish = { if (done.isActive) done.resume(Unit) }
                MethodChannel(main.dartExecutor.binaryMessenger, CHANNEL).invokeMethod(
                    "refresh",
                    null,
                    object : MethodChannel.Result {
                        override fun success(result: Any?) = finish()

                        override fun error(code: String, message: String?, details: Any?) = finish()

                        override fun notImplemented() = finish()
                    }
                )
            }
        }
    }

    private suspend fun runHeadless(app: Context) {
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(app)
        loader.ensureInitializationComplete(app, null)
        BandSync.headlessStarted()
        var engine: FlutterEngine? = null
        try {
            engine = FlutterEngine(app)
            val messenger = engine.dartExecutor.binaryMessenger
            XiaomiBridge.attachBackground(app, MethodChannel(messenger, XiaomiBridge.CHANNEL))
            withTimeoutOrNull(LIMIT) {
                suspendCancellableCoroutine<Unit> { done ->
                    MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
                        result.success(null)
                        if (call.method == "done" && done.isActive) done.resume(Unit)
                    }
                    engine.dartExecutor.executeDartEntrypoint(
                        DartExecutor.DartEntrypoint(loader.findAppBundlePath(), ENTRY)
                    )
                }
            }
        } finally {
            engine?.destroy()
            BandSync.headlessEnded()
        }
    }

    companion object {
        private const val CHANNEL = "gymmane/band_job"
        private const val ENTRY = "bandWidgetSync"
        private const val LIMIT = 100_000L
    }
}
