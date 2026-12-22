package com.gymmane.app

import android.annotation.SuppressLint
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.res.ColorStateList
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Outline
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.net.http.SslError
import android.os.Build
import android.os.Bundle
import android.text.TextUtils
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.ViewOutlineProvider
import android.webkit.CookieManager
import android.webkit.RenderProcessGoneDetail
import android.webkit.SslErrorHandler
import android.webkit.WebChromeClient
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebStorage
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import android.window.OnBackInvokedDispatcher
import androidx.core.content.res.ResourcesCompat
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import kotlin.math.max
import kotlin.math.roundToInt

class XiaomiSignInActivity : Activity() {
    private var web: WebView? = null
    private var cover: View? = null
    private var words: TextView? = null
    private var line: ProgressBar? = null
    private var place: TextView? = null
    private var page = ""
    private var first = -1
    private var loads = 0
    private var covered = true
    private var hidden = false
    private var drawn = false
    private var broken = false
    private var told = false
    private var gone = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val look = look
        if (look == null || latest.isEmpty() || intent.getIntExtra(TICKET, 0) != wanted) {
            gone = true
            finish()
            return
        }
        shown = this
        page = latest
        val made = try {
            build(look)
        } catch (_: RuntimeException) {
            null
        }
        if (made == null) {
            end("failed")
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val first = OnBackInvokedDispatcher.PRIORITY_DEFAULT
            onBackInvokedDispatcher.registerOnBackInvokedCallback(first) { back() }
        }
        forget { if (!gone) load(made) }
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() = back()

    override fun onDestroy() {
        if (!gone && isFinishing) say("closed")
        gone = true
        if (shown === this) shown = null
        web?.let { old ->
            web = null
            old.stopLoading()
            old.webChromeClient = null
            (old.parent as? ViewGroup)?.removeView(old)
            old.clearHistory()
            old.clearCache(true)
            old.destroy()
            forget {}
        }
        super.onDestroy()
    }

    private fun back() {
        val view = web
        val at = view?.copyBackForwardList()?.currentIndex ?: 0
        val inside = !covered && !told && first in 0 until at
        if (view != null && inside && view.canGoBack()) view.goBack() else end("closed")
    }

    private fun say(event: String, more: Map<String, Any?> = emptyMap()) {
        tell?.invoke(event, more)
    }

    private fun end(event: String?, more: Map<String, Any?> = emptyMap()) {
        if (gone) return
        gone = true
        if (event != null) say(event, more)
        finish()
    }

    private fun paint() {
        val on = hidden || !drawn
        val view = cover ?: return
        if (on == covered) return
        covered = on
        view.animate().cancel()
        if (on) {
            view.alpha = 1f
            view.visibility = View.VISIBLE
        } else {
            view.animate().alpha(0f).setDuration(180).withEndAction { view.visibility = View.GONE }
        }
    }

    private fun hide() {
        hidden = true
        words?.text = look?.signing
        web?.clearFocus()
        WindowCompat.getInsetsController(window, window.decorView).hide(WindowInsetsCompat.Type.ime())
        paint()
    }

    private fun show() {
        hidden = false
        val view = web
        if (view != null && (broken || ticketOf(view.url) != ticketOf(page))) {
            words?.text = look?.opening
            load(view)
        }
        paint()
    }

    private fun turn(next: String) {
        page = next
        val view = web ?: return
        if (!hidden && ticketOf(view.url) != null) view.loadUrl(next)
    }

    private fun load(view: WebView) {
        val mine = ++loads
        drawn = false
        broken = false
        view.loadUrl(page)
        view.postDelayed({ if (mine == loads && !drawn && !hidden) end("failed", mapOf("offline" to true)) }, PATIENCE)
    }

    private fun check(at: Uri) {
        if (told || gone) return
        for (host in setOf(ACCOUNT, at.host.orEmpty())) {
            if (!host.endsWith(ACCOUNT)) continue
            val all = CookieManager.getInstance().getCookie("https://$host/pass/serviceLogin") ?: continue
            val pass = cookie(all, "passToken") ?: continue
            val user = cookie(all, "userId") ?: continue
            told = true
            hide()
            say(
                "signed",
                mapOf(
                    "pass" to pass,
                    "user" to user,
                    "cUser" to cookie(all, "cUserId"),
                    "device" to cookie(all, "deviceId"),
                ),
            )
            return
        }
    }

    private fun stale(url: Uri) = url.path == CONFIRM && ticketOf("$url") != ticketOf(page)

    private inner class Client : WebViewClient() {
        override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
            if (!request.isForMainFrame) return false
            val url = request.url
            if (!xiaomi(url)) {
                if (url.scheme == "https" || url.scheme == "http") end("outside")
                return true
            }
            check(url)
            if (!stale(url)) return false
            view.loadUrl(page)
            return true
        }

        override fun onPageStarted(view: WebView, url: String?, favicon: Bitmap?) {
            val at = Uri.parse(url.orEmpty())
            place?.text = at.host
            check(at)
            if (stale(at)) view.post { if (!gone && stale(Uri.parse(view.url.orEmpty()))) view.loadUrl(page) }
        }

        override fun doUpdateVisitedHistory(view: WebView, url: String?, isReload: Boolean) =
            check(Uri.parse(url.orEmpty()))

        override fun onPageCommitVisible(view: WebView, url: String?) = ready(view)

        override fun onPageFinished(view: WebView, url: String?) {
            ready(view)
            check(Uri.parse(url.orEmpty()))
        }

        override fun onReceivedError(view: WebView, request: WebResourceRequest, error: WebResourceError) {
            val dropped = error.description?.contains("ABORTED") == true
            if (request.isForMainFrame && !dropped) lost()
        }

        override fun onReceivedSslError(view: WebView, handler: SslErrorHandler, error: SslError) {
            handler.cancel()
            if (!drawn) lost()
        }

        override fun onRenderProcessGone(view: WebView, detail: RenderProcessGoneDetail): Boolean {
            end("failed")
            return true
        }

        private fun lost() {
            broken = true
            if (!hidden) end("failed", mapOf("offline" to true))
        }

        private fun ready(view: WebView) {
            if (first < 0) first = view.copyBackForwardList().currentIndex
            drawn = true
            paint()
        }
    }

    private inner class Chrome : WebChromeClient() {
        override fun onProgressChanged(view: WebView, newProgress: Int) {
            line?.progress = newProgress
            line?.visibility = if (newProgress >= 100) View.INVISIBLE else View.VISIBLE
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun build(look: Look): WebView {
        window.setBackgroundDrawable(ColorDrawable(look.back))
        WindowCompat.setDecorFitsSystemWindows(window, false)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.VANILLA_ICE_CREAM) {
            @Suppress("DEPRECATION")
            window.statusBarColor = Color.TRANSPARENT
            @Suppress("DEPRECATION")
            window.navigationBarColor = Color.TRANSPARENT
        }
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(look.back)
        }
        ViewCompat.setOnApplyWindowInsetsListener(root) { view, insets ->
            val bars = insets.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout())
            val keys = insets.getInsets(WindowInsetsCompat.Type.ime())
            view.setPadding(bars.left, bars.top, bars.right, max(bars.bottom, keys.bottom))
            WindowInsetsCompat.CONSUMED
        }
        root.addView(top(look), LinearLayout.LayoutParams(MATCH, dp(60)))
        val progress = ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal).apply {
            max = 100
            progressTintList = ColorStateList.valueOf(look.accent)
            progressBackgroundTintList = ColorStateList.valueOf(Color.TRANSPARENT)
        }
        line = progress
        root.addView(progress, LinearLayout.LayoutParams(MATCH, dp(3)))
        val body = FrameLayout(this).apply {
            val round = dp(22)
            clipToOutline = true
            outlineProvider = object : ViewOutlineProvider() {
                override fun getOutline(view: View, outline: Outline) =
                    outline.setRoundRect(0, 0, view.width, view.height + round, round.toFloat())
            }
        }
        val view = WebView(this).apply {
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.allowFileAccess = false
            settings.allowContentAccess = false
            settings.setGeolocationEnabled(false)
            settings.mixedContentMode = WebSettings.MIXED_CONTENT_NEVER_ALLOW
            webViewClient = Client()
            webChromeClient = Chrome()
        }
        CookieManager.getInstance().setAcceptCookie(true)
        body.addView(view, FrameLayout.LayoutParams(MATCH, MATCH))
        body.addView(waiting(look), FrameLayout.LayoutParams(MATCH, MATCH))
        root.addView(body, LinearLayout.LayoutParams(MATCH, 0, 1f))
        setContentView(root)
        WindowCompat.getInsetsController(window, root).apply {
            isAppearanceLightStatusBars = !look.dark
            isAppearanceLightNavigationBars = !look.dark
        }
        web = view
        return view
    }

    private fun top(look: Look): View = FrameLayout(this).apply {
        fun line(size: Float, tone: Int, bold: Boolean) = TextView(context).apply {
            textSize = size
            typeface = font(bold)
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
            gravity = Gravity.CENTER
            includeFontPadding = false
            setTextColor(tone)
        }
        val names = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
        names.addView(line(17f, look.text, true).apply { text = look.title }, LinearLayout.LayoutParams(MATCH, WRAP))
        val host = line(12f, look.dim, false).apply { text = Uri.parse(page).host }
        names.addView(host, LinearLayout.LayoutParams(MATCH, WRAP).apply { topMargin = dp(3) })
        place = host
        val middle = FrameLayout.LayoutParams(MATCH, WRAP, Gravity.CENTER)
        middle.setMargins(dp(72), 0, dp(72), 0)
        addView(names, middle)
        val cross = object : View(context) {
            private val ink = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = look.text
                style = Paint.Style.STROKE
                strokeCap = Paint.Cap.ROUND
                strokeWidth = dp(2).toFloat()
            }

            override fun onDraw(canvas: Canvas) {
                val x = width / 2f
                val y = height / 2f
                val r = dp(5).toFloat()
                canvas.drawLine(x - r, y - r, x + r, y + r, ink)
                canvas.drawLine(x + r, y - r, x - r, y + r, ink)
            }
        }
        cross.background = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(look.raised)
            setStroke(dp(1), look.edge)
        }
        cross.contentDescription = look.close
        cross.isFocusable = true
        cross.setOnClickListener { end("closed") }
        val corner = FrameLayout.LayoutParams(dp(40), dp(40), Gravity.CENTER_VERTICAL or Gravity.START)
        corner.marginStart = dp(20)
        addView(cross, corner)
    }

    private fun waiting(look: Look): View = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        gravity = Gravity.CENTER
        isClickable = true
        setBackgroundColor(look.back)
        addView(
            ProgressBar(context).apply { indeterminateTintList = ColorStateList.valueOf(look.accent) },
            LinearLayout.LayoutParams(dp(34), dp(34)),
        )
        val note = TextView(context).apply {
            text = look.opening
            textSize = 15f
            typeface = font(false)
            gravity = Gravity.CENTER
            setTextColor(look.dim)
            setPadding(dp(24), dp(16), dp(24), dp(48))
        }
        addView(note, LinearLayout.LayoutParams(MATCH, WRAP))
        words = note
        cover = this
    }

    private fun font(bold: Boolean): Typeface = runCatching {
        if (bold) ResourcesCompat.getFont(this, R.font.nunito_extrabold)
        else Typeface.createFromAsset(assets, "flutter_assets/assets/fonts/Nunito-SemiBold.ttf")
    }.getOrNull() ?: Typeface.DEFAULT_BOLD

    private fun dp(n: Int): Int = (n * resources.displayMetrics.density).roundToInt()

    private class Look(from: Map<*, *>) {
        private val all = from
        val back = tone("back", Color.BLACK)
        val raised = tone("raised", Color.DKGRAY)
        val edge = tone("edge", Color.GRAY)
        val text = tone("text", Color.WHITE)
        val dim = tone("dim", Color.LTGRAY)
        val accent = tone("accent", Color.WHITE)
        val dark = all["dark"] as? Boolean ?: true
        val title = word("title")
        val close = word("close")
        val opening = word("opening")
        val signing = word("signing")

        private fun tone(key: String, or: Int): Int = (all[key] as? Number)?.toInt() ?: or

        private fun word(key: String): String = all[key] as? String ?: ""
    }

    companion object {
        private const val PAGE = "page"
        private const val TICKET = "ticket"
        private const val ACCOUNT = "account.xiaomi.com"
        private const val CONFIRM = "/longPolling/login"
        private const val PATIENCE = 40_000L
        private const val MATCH = ViewGroup.LayoutParams.MATCH_PARENT
        private const val WRAP = ViewGroup.LayoutParams.WRAP_CONTENT

        @SuppressLint("StaticFieldLeak")
        private var shown: XiaomiSignInActivity? = null
        private var tell: ((String, Map<String, Any?>) -> Unit)? = null
        private var look: Look? = null
        private var latest = ""
        private var wanted = 0
        private var tickets = 0

        fun open(activity: Activity, args: Map<*, *>?, heard: (String, Map<String, Any?>) -> Unit): Boolean {
            val page = args?.get(PAGE) as? String ?: return false
            if (!xiaomi(Uri.parse(page))) return false
            val checks = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
            if (checks && WebView.getCurrentWebViewPackage() == null) return false
            shown?.end(null)
            look = Look(args)
            tell = heard
            latest = page
            wanted = ++tickets
            return try {
                activity.startActivity(Intent(activity, XiaomiSignInActivity::class.java).putExtra(TICKET, wanted))
                true
            } catch (_: RuntimeException) {
                wanted = 0
                false
            }
        }

        fun turn(page: String) {
            if (!xiaomi(Uri.parse(page))) return
            latest = page
            shown?.turn(page)
        }

        fun cover(on: Boolean) {
            if (on) shown?.hide() else shown?.show()
        }

        fun close() {
            wanted = 0
            shown?.end(null)
        }

        private fun forget(then: () -> Unit) {
            WebStorage.getInstance().deleteAllData()
            CookieManager.getInstance().removeAllCookies { then() }
        }

        private fun xiaomi(url: Uri): Boolean {
            if (url.scheme != "https") return false
            val host = url.host?.lowercase() ?: return false
            return listOf("xiaomi.com", "mi.com").any { host == it || host.endsWith(".$it") }
        }

        private fun ticketOf(url: String?): String? =
            url?.let(Uri::parse)?.takeIf { it.isHierarchical }?.getQueryParameter("ticket")

        private fun cookie(all: String, name: String): String? = all.split(';')
            .map { it.trim() }
            .firstOrNull { it.startsWith("$name=") }
            ?.substring(name.length + 1)
            ?.trim('"')
            ?.takeUnless { it.isEmpty() || it.equals("EXPIRED", ignoreCase = true) }
    }
}
