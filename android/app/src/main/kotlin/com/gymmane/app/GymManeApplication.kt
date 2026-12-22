package com.gymmane.app

import android.app.Application
import io.flutter.FlutterInjector
import java.io.File
import kotlin.concurrent.thread

class GymManeApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        thread { runCatching { dropOldFiles() } }
        GraphicsMode.judgeLastLaunch(this)
        if (!GraphicsMode.compat(this)) return
        try {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(this)
            loader.ensureInitializationComplete(this, arrayOf(GraphicsMode.DISABLE_IMPELLER))
        } catch (e: Throwable) {
        }
    }

    private fun dropOldFiles() {
        listOf("home_widget", "widget_frames").forEach { File(filesDir, it).deleteRecursively() }
        deleteSharedPreferences("HomeWidgetPreferences")
    }
}
