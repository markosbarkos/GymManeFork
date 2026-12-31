package com.gymmane.app

import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.view.InputDevice
import android.view.MotionEvent
import android.view.ViewConfiguration
import android.view.WindowManager
import androidx.wear.ambient.AmbientLifecycleObserver
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterShellArgs
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private var pendingSound: MethodChannel.Result? = null
    private var incomingChannel: MethodChannel? = null
    private var rotaryChannel: MethodChannel? = null
    private var openChannel: MethodChannel? = null
    private var screenChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (!packageManager.hasSystemFeature(PackageManager.FEATURE_WATCH)) return
        runCatching {
            lifecycle.addObserver(
                AmbientLifecycleObserver(
                    this,
                    object : AmbientLifecycleObserver.AmbientLifecycleCallback {
                        override fun onEnterAmbient(ambientDetails: AmbientLifecycleObserver.AmbientDetails) {
                            screenChannel?.invokeMethod("ambient", true)
                        }

                        override fun onExitAmbient() {
                            screenChannel?.invokeMethod("ambient", false)
                        }
                    },
                ),
            )
        }
    }

    private var reused = false
    private var keepEngine = false

    override fun provideFlutterEngine(context: Context): FlutterEngine? {
        val e = kept ?: return null
        kept = null
        reused = true
        return e
    }

    override fun shouldDestroyEngineWithHost(): Boolean = !keepEngine

    override fun shouldHandleDeeplinking(): Boolean = false

    override fun getFlutterShellArgs(): FlutterShellArgs {
        val args = super.getFlutterShellArgs()
        GraphicsMode.starting(this)
        if (GraphicsMode.compat(this)) args.add(GraphicsMode.DISABLE_IMPELLER)
        return args
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, "gymmane/graphics").setMethodCallHandler { call, result ->
            when (call.method) {
                "state" -> result.success(
                    mapOf("compat" to GraphicsMode.compat(this), "detected" to GraphicsMode.detected(this)),
                )
                "ready" -> {
                    GraphicsMode.ready(this)
                    result.success(null)
                }
                "set" -> {
                    result.success(null)
                    val on = call.argument<Boolean>("compat") ?: false
                    window.decorView.postDelayed({ GraphicsMode.setAndRestart(this, on) }, 150)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, "gymmane/haptics").setMethodCallHandler { call, result ->
            if (call.method != "buzz") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            buzz(call.argument<Boolean>("brief") == true)
            result.success(null)
        }

        val incoming = MethodChannel(messenger, "gymmane/incoming")
        incoming.setMethodCallHandler { call, result ->
            if (call.method != "take") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            takeIncoming(intent) { result.success(it) }
        }
        incomingChannel = incoming

        val screen = MethodChannel(messenger, "gymmane/screen")
        screenChannel = screen
        screen.setMethodCallHandler { call, result ->
            val on = call.argument<Boolean>("on") ?: false
            when (call.method) {
                "keepOn" -> {
                    keepScreenOn = on
                    applyWindow()
                    result.success(null)
                }
                "smooth" -> {
                    fastest = on
                    applyWindow()
                    result.success(null)
                }
                "bright" -> {
                    brightness = if (on) WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_FULL else WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                    applyWindow()
                    result.success(null)
                }
                "dim" -> {
                    brightness = if (on) 0.02f else WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                    applyWindow()
                    result.success(null)
                }
                "ongoing" -> {
                    if (on) WearOngoing.start(this, call.argument<String>("title") ?: "GymMane") else WearOngoing.stop(this)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        rotaryChannel = MethodChannel(messenger, "gymmane/rotary")

        val open = MethodChannel(messenger, "gymmane/open")
        open.setMethodCallHandler { call, result ->
            if (call.method != "take") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            result.success(takeOpen(intent))
        }
        openChannel = open

        val app = applicationContext
        for (notifier in LiveNotifier.all) {
            val live = MethodChannel(messenger, notifier.dartChannel)
            live.setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        val args = call.arguments as? Map<*, *>
                        if (args != null) notifier.update(app, args)
                        result.success(null)
                    }
                    "end" -> {
                        notifier.cancel(app)
                        result.success(null)
                        releaseKept(flutterEngine)
                    }
                    "takePending" -> result.success(notifier.takePending(app))
                    else -> result.notImplemented()
                }
            }
            notifier.dart = live
        }

        MethodChannel(messenger, "gymmane/device").setMethodCallHandler { call, result ->
            when (call.method) {
                "isWatch" -> result.success(packageManager.hasSystemFeature(PackageManager.FEATURE_WATCH))
                "pickSound" -> pickSound(call.argument<String>("current"), result)
                "isLowEnd" -> {
                    val am = getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
                    val info = android.app.ActivityManager.MemoryInfo()
                    am.getMemoryInfo(info)
                    result.success(am.isLowRamDevice || info.totalMem < 3_500_000_000L)
                }
                "headphones" -> result.success(headphonesConnected())
                "openApp" -> {
                    val target = call.argument<String>("package")
                    val launch = target?.let { packageManager.getLaunchIntentForPackage(it) }
                    if (launch == null) {
                        result.success(false)
                    } else {
                        launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        result.success(runCatching { startActivity(launch) }.isSuccess)
                    }
                }
                "maxRefresh" -> result.success(maxRefreshRate())
                "setHighRefresh" -> {
                    highRefresh = call.argument<Boolean>("on") ?: false
                    setHighRefresh(highRefresh)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        HealthBridge.attach(this, MethodChannel(messenger, HealthBridge.CHANNEL))
        LibrePodsBridge.attach(this, MethodChannel(messenger, LibrePodsBridge.CHANNEL))
        BackupBridge.attach(this, MethodChannel(messenger, BackupBridge.CHANNEL))
        SoundBridge.attach(this, MethodChannel(messenger, SoundBridge.CHANNEL))
        AppIconBridge.attach(this, MethodChannel(messenger, AppIconBridge.CHANNEL))
        NfcBridge.attach(this, MethodChannel(messenger, NfcBridge.CHANNEL))
        VoiceBridge.attach(this, MethodChannel(messenger, VoiceBridge.CHANNEL))
        WearSurfaces.attach(this, MethodChannel(messenger, WearSurfaces.CHANNEL))
        WatchLinkBridge.attach(this, MethodChannel(messenger, WatchLinkBridge.CHANNEL))
        QuickTiles.attach(this, MethodChannel(messenger, QuickTiles.CHANNEL))
        ShakeBridge.attach(this, MethodChannel(messenger, ShakeBridge.CHANNEL))
        HeartBridge.attach(this, MethodChannel(messenger, HeartBridge.CHANNEL))
        StrapBridge.attach(this, MethodChannel(messenger, StrapBridge.CHANNEL))
        XiaomiBridge.attach(this, MethodChannel(messenger, XiaomiBridge.CHANNEL))
        BandSync.watchMain(flutterEngine)
        front = flutterEngine

        if (reused) {
            applyWindow()
            if (highRefresh) setHighRefresh(true)
            deliver(intent)
        }
    }

    private fun applyWindow() {
        if (keepScreenOn) {
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
        val params = window.attributes
        params.screenBrightness = brightness
        params.preferredRefreshRate = if (fastest) topRate() else 0f
        window.attributes = params
    }

    private fun topRate(): Float {
        @Suppress("DEPRECATION")
        val shown = windowManager.defaultDisplay ?: return 0f
        val now = shown.mode
        return shown.supportedModes
            .filter { it.physicalWidth == now.physicalWidth && it.physicalHeight == now.physicalHeight }
            .maxOfOrNull { it.refreshRate } ?: 0f
    }

    private fun currentDisplay(): android.view.Display? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) display else @Suppress("DEPRECATION") windowManager.defaultDisplay

    private fun headphonesConnected(): Boolean {
        return try {
            val am = getSystemService(Context.AUDIO_SERVICE) as android.media.AudioManager
            am.getDevices(android.media.AudioManager.GET_DEVICES_OUTPUTS).any {
                when (it.type) {
                    android.media.AudioDeviceInfo.TYPE_WIRED_HEADSET,
                    android.media.AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
                    android.media.AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
                    android.media.AudioDeviceInfo.TYPE_BLUETOOTH_SCO,
                    android.media.AudioDeviceInfo.TYPE_USB_HEADSET,
                    android.media.AudioDeviceInfo.TYPE_HEARING_AID -> true
                    else -> Build.VERSION.SDK_INT >= 31 && it.type == android.media.AudioDeviceInfo.TYPE_BLE_HEADSET
                }
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun maxRefreshRate(): Double {
        val d = currentDisplay() ?: return 60.0
        return d.supportedModes.maxOfOrNull { it.refreshRate.toDouble() } ?: d.refreshRate.toDouble()
    }

    private fun setHighRefresh(on: Boolean) {
        val d = currentDisplay() ?: return
        val params = window.attributes
        if (on) {
            val now = d.mode
            val best = d.supportedModes
                .filter { it.physicalWidth == now.physicalWidth && it.physicalHeight == now.physicalHeight }
                .maxByOrNull { it.refreshRate } ?: return
            params.preferredDisplayModeId = best.modeId
            params.preferredRefreshRate = best.refreshRate
        } else {
            params.preferredDisplayModeId = 0
            params.preferredRefreshRate = 0f
        }
        window.attributes = params
    }

    @Deprecated("Deprecated in Java")
    private fun pickSound(current: String?, result: MethodChannel.Result) {
        pendingSound?.success(null)
        pendingSound = result
        val intent = Intent(android.media.RingtoneManager.ACTION_RINGTONE_PICKER).apply {
            putExtra(android.media.RingtoneManager.EXTRA_RINGTONE_TYPE, android.media.RingtoneManager.TYPE_NOTIFICATION)
            putExtra(android.media.RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, false)
            putExtra(android.media.RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, false)
            if (!current.isNullOrEmpty()) {
                putExtra(android.media.RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, Uri.parse(current))
            }
        }
        try {
            startActivityForResult(intent, SOUND_REQUEST)
        } catch (_: Exception) {
            pendingSound = null
            result.success(null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == SOUND_REQUEST) {
            val result = pendingSound
            pendingSound = null
            val uri: Uri? = if (resultCode == RESULT_OK && data != null) {
                if (Build.VERSION.SDK_INT >= 33) {
                    data.getParcelableExtra(android.media.RingtoneManager.EXTRA_RINGTONE_PICKED_URI, Uri::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    data.getParcelableExtra(android.media.RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
                }
            } else null
            if (uri == null) {
                result?.success(null)
            } else {
                val name = try {
                    android.media.RingtoneManager.getRingtone(this, uri)?.getTitle(this)
                } catch (_: Exception) {
                    null
                }
                result?.success(mapOf("uri" to uri.toString(), "name" to (name ?: "")))
            }
            return
        }
        if (BackupBridge.onActivityResult(this, requestCode, resultCode, data)) return
        if (StrapBridge.onActivityResult(requestCode, resultCode, data)) return
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        if (HealthBridge.onPermissionResult(requestCode, grantResults)) return
        if (WatchLinkBridge.onPermissionResult(requestCode, grantResults)) return
        if (HeartBridge.onPermissionResult(requestCode, grantResults)) return
        if (StrapBridge.onPermissionResult(requestCode, grantResults)) return
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun dispatchGenericMotionEvent(event: MotionEvent): Boolean {
        val channel = rotaryChannel
        if (channel != null &&
            event.action == MotionEvent.ACTION_SCROLL &&
            event.isFromSource(InputDevice.SOURCE_ROTARY_ENCODER)
        ) {
            val factor = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                ViewConfiguration.get(this).scaledVerticalScrollFactor
            } else {
                64f
            }
            channel.invokeMethod("scroll", (-event.getAxisValue(MotionEvent.AXIS_SCROLL) * factor).toDouble())
            return true
        }
        return super.dispatchGenericMotionEvent(event)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        rotaryChannel = null
        openChannel = null
        val last = front === flutterEngine
        keepEngine = last && LiveNotifier.anyActive
        if (last) {
            front = null
            NfcBridge.detach(this)
            WatchLinkBridge.detach()
            HealthBridge.channel = null
            if (keepEngine) {
                kept = flutterEngine
            } else {
                LiveNotifier.all.forEach { it.dart = null }
                ShakeBridge.detach(this)
                StrapBridge.detach()
            }
        }
        if (isFinishing) WearOngoing.stop(this)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        deliver(intent)
    }

    private fun deliver(intent: Intent) {
        val open = takeOpen(intent)
        if (open != null) {
            openChannel?.invokeMethod("open", open)
            return
        }
        if (HealthBridge.takeUsage(intent)) {
            HealthBridge.channel?.invokeMethod("usage", null)
            return
        }
        takeIncoming(intent) { text -> if (text != null) incomingChannel?.invokeMethod("incoming", text) }
    }

    override fun onResume() {
        super.onResume()
        if (keepScreenOn) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        NfcBridge.resume(this)
    }

    override fun onPause() {
        NfcBridge.pause(this)
        super.onPause()
    }

    private fun takeOpen(intent: Intent?): String? {
        if (NfcBridge.isToday(intent)) return "nfc/today"
        val route = intent?.getStringExtra(OPEN_EXTRA) ?: return null
        intent.removeExtra(OPEN_EXTRA)
        return route
    }

    private fun takeIncoming(intent: Intent?, done: (String?) -> Unit) {
        if (intent == null || intent.action == Intent.ACTION_VIEW_PERMISSION_USAGE) return done(null)
        if (intent.action == android.nfc.NfcAdapter.ACTION_NDEF_DISCOVERED) return done(null)
        val sent = intent.action == Intent.ACTION_SEND
        val file = if (sent) streamOf(intent) else intent.data.takeIf { intent.action == Intent.ACTION_VIEW }
        val words = if (sent) intent.getStringExtra(Intent.EXTRA_TEXT) else null
        intent.action = Intent.ACTION_MAIN
        intent.data = null
        if (file == null) return done(words)
        val resolver = applicationContext.contentResolver
        thread {
            val text = readText(resolver, file) ?: words
            Handler(Looper.getMainLooper()).post { done(text) }
        }
    }

    @Suppress("DEPRECATION")
    private fun streamOf(intent: Intent): Uri? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }

    private fun readText(resolver: ContentResolver, uri: Uri): String? = try {
        resolver.openInputStream(uri)?.use { stream ->
            val all = ByteArrayOutputStream()
            val part = ByteArray(16_384)
            var n = stream.read(part)
            while (n >= 0 && all.size() <= INCOMING_MOST) {
                all.write(part, 0, n)
                n = stream.read(part)
            }
            if (all.size() > INCOMING_MOST) null else String(all.toByteArray(), Charsets.UTF_8)
        }
    } catch (e: Exception) {
        null
    }

    @Suppress("DEPRECATION")
    private fun buzz(brief: Boolean) {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
        } else {
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        val pattern = if (brief) longArrayOf(0, 380) else longArrayOf(0, 350, 180, 350, 180, 600)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createWaveform(pattern, -1))
        } else {
            vibrator.vibrate(pattern, -1)
        }
    }

    companion object {
        private const val SOUND_REQUEST = 7311
        private const val RELEASE_GRACE_MS = 3000L
        private const val INCOMING_MOST = 2_000_000

        private var kept: FlutterEngine? = null
        private var front: FlutterEngine? = null
        private var keepScreenOn = false
        private var fastest = false
        private var brightness = WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
        private var highRefresh = false

        private fun releaseKept(engine: FlutterEngine) {
            Handler(Looper.getMainLooper()).postDelayed({
                if (kept === engine && !LiveNotifier.anyActive) {
                    kept = null
                    LiveNotifier.all.forEach { it.dart = null }
                    StrapBridge.detach()
                    engine.destroy()
                }
            }, RELEASE_GRACE_MS)
        }
    }
}
