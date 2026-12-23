package com.gymmane.app

import android.content.ContentProviderClient
import android.content.Context
import android.content.pm.PackageManager
import android.content.pm.ProviderInfo
import android.os.Handler
import android.os.Looper
import android.os.PowerManager

object BandApp {
    private const val HOLD = 60_000L
    private val official = listOf("com.xiaomi.wearable", "com.mi.health")
    private val main = Handler(Looper.getMainLooper())
    private val held = mutableListOf<ContentProviderClient>()
    private val letGo = Runnable { hold(emptyList()) }

    fun unrestricted(context: Context): Boolean? {
        val app = official.firstOrNull { installed(context, it) } ?: return null
        val power = context.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return null
        return power.isIgnoringBatteryOptimizations(app)
    }

    fun wake(context: Context): Boolean {
        val open = official.filter { installed(context, it) }.mapNotNull { app ->
            doors(context, app).firstNotNullOfOrNull { door -> knock(context, door) }
        }
        if (open.isNotEmpty()) hold(open)
        return open.isNotEmpty()
    }

    private fun knock(context: Context, door: String): ContentProviderClient? = try {
        context.contentResolver.acquireUnstableContentProviderClient(door)
    } catch (_: RuntimeException) {
        null
    }

    private fun hold(open: List<ContentProviderClient>) {
        val before = synchronized(held) {
            val old = held.toList()
            held.clear()
            held.addAll(open)
            old
        }
        main.removeCallbacks(letGo)
        if (open.isNotEmpty()) main.postDelayed(letGo, HOLD)
        before.forEach { it.close() }
    }

    private fun installed(context: Context, app: String): Boolean =
        context.packageManager.getLaunchIntentForPackage(app) != null

    private fun doors(context: Context, app: String): List<String> {
        val found = try {
            context.packageManager.getPackageInfo(app, PackageManager.GET_PROVIDERS).providers
        } catch (_: Exception) {
            null
        }
        return found.orEmpty()
            .filter { it.exported && it.enabled && allowed(context, it) }
            .sortedByDescending { it.processName?.endsWith(":device") == true }
            .mapNotNull { it.authority?.substringBefore(';')?.takeIf(String::isNotEmpty) }
    }

    private fun allowed(context: Context, door: ProviderInfo): Boolean {
        val needs = listOf(door.readPermission, door.writePermission)
        return needs.any { it == null || context.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }
    }
}
