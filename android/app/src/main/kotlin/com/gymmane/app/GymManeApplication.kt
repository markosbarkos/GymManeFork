package com.gymmane.app

import android.app.Application
import android.util.Log
import androidx.work.Configuration
import io.flutter.FlutterInjector
import java.io.File
import java.util.concurrent.Executors
import kotlin.concurrent.thread

class GymManeApplication : Application(), Configuration.Provider {
    override val workManagerConfiguration: Configuration by lazy {
        Configuration.Builder()
            .setTaskExecutor(
                Executors.newFixedThreadPool(4) { work ->
                    Thread(work, "band-work").apply { setUncaughtExceptionHandler { _, e -> noted(e) } }
                }
            )
            .setInitializationExceptionHandler { noted(it) }
            .setSchedulingExceptionHandler { noted(it) }
            .build()
    }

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

    private fun noted(problem: Throwable) {
        Log.w("GymMane", "Background work failed", problem)
    }

    private fun dropOldFiles() {
        listOf("home_widget", "widget_frames").forEach { File(filesDir, it).deleteRecursively() }
        deleteSharedPreferences("HomeWidgetPreferences")
    }
}
