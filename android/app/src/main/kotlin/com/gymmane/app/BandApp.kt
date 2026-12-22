package com.gymmane.app

import android.content.Context
import android.content.pm.PackageManager
import android.content.pm.ProviderInfo
import android.os.PowerManager

object BandApp {
    private val official = listOf("com.xiaomi.wearable", "com.mi.health")

    fun unrestricted(context: Context): Boolean? {
        val app = HealthBridge.bandApps.firstOrNull { installed(context, it) } ?: return null
        val power = context.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return null
        return power.isIgnoringBatteryOptimizations(app)
    }

    fun wake(context: Context): Boolean = official.filter { installed(context, it) }.any { app ->
        doors(context, app).any { door ->
            try {
                val client = context.contentResolver.acquireUnstableContentProviderClient(door)
                client?.close()
                client != null
            } catch (_: RuntimeException) {
                false
            }
        }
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
