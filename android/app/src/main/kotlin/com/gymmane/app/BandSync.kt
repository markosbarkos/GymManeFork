package com.gymmane.app

import android.content.Context
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.TimeUnit
import kotlin.coroutines.cancellation.CancellationException
import kotlin.coroutines.resume
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull

object BandSync {
    private const val HOURLY = "gymmane.band_sync"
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

    fun schedule(context: Context) {
        if (!XiaomiBridge.signedIn(context)) return cancel(context)
        try {
            WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                HOURLY,
                ExistingPeriodicWorkPolicy.UPDATE,
                PeriodicWorkRequestBuilder<BandSyncWorker>(1, TimeUnit.HOURS).build()
            )
        } catch (_: RuntimeException) {
            return
        }
    }

    fun cancel(context: Context) {
        try {
            WorkManager.getInstance(context).cancelUniqueWork(HOURLY)
        } catch (_: RuntimeException) {
            return
        }
    }
}

class BandSyncWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        try {
            sync(applicationContext)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Throwable) {
            Log.w("GymMane", "Background sync failed", e)
        }
        return Result.success()
    }

    private suspend fun sync(app: Context) {
        if (!XiaomiBridge.signedIn(app)) return BandSync.cancel(app)
        if (withContext(Dispatchers.IO) { BandApp.wake(app) }) delay(UPLOAD)
        withContext(Dispatchers.Main) {
            val main = BandSync.main
            if (main != null) askMain(main) else runHeadless(app)
        }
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
        private const val ENTRY = "bandSync"
        private const val LIMIT = 100_000L
        private const val UPLOAD = 30_000L
    }
}
