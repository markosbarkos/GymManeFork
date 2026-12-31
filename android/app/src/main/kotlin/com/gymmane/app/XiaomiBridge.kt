package com.gymmane.app

import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyPermanentlyInvalidatedException
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.plugin.common.MethodChannel
import java.security.GeneralSecurityException
import java.security.KeyStore
import java.util.concurrent.Executors
import javax.crypto.AEADBadTagException
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import kotlin.concurrent.thread

object XiaomiBridge {
    const val CHANNEL = "gymmane/xiaomi"
    private const val FILE = "xiaomi"
    private const val ENTRY = "keys"
    private const val ALIAS = "gymmane.xiaomi"
    private const val STORE = "AndroidKeyStore"
    private const val CIPHER = "AES/GCM/NoPadding"
    private const val IV = 12

    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    @Volatile
    private var changes = 0

    fun attach(activity: Activity, channel: MethodChannel) {
        val context = activity.applicationContext
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "load" -> BandSync.afterHeadless {
                    reply(result) { read(context).also { if (!it.isNullOrEmpty()) BandSync.schedule(context) } }
                }
                "save" -> {
                    val keys = call.argument<String>("keys").orEmpty()
                    changes++
                    reply(result) { save(context, keys).also { if (it) BandSync.schedule(context) } }
                }
                "forget" -> {
                    changes++
                    reply(result) { forget(context).also { BandSync.cancel(context) } }
                }
                "front" -> result.success(front(activity))
                "open" -> result.success(
                    XiaomiSignInActivity.open(activity, call.arguments as? Map<*, *>) { event, more ->
                        channel.invokeMethod("page", more + ("event" to event))
                    },
                )
                "turn" -> {
                    XiaomiSignInActivity.turn(call.argument<String>("page").orEmpty())
                    result.success(null)
                }
                "cover" -> {
                    XiaomiSignInActivity.cover(call.argument<Boolean>("on") ?: false)
                    result.success(null)
                }
                "close" -> {
                    XiaomiSignInActivity.close()
                    result.success(null)
                }
                "wake" -> thread { BandApp.wake(context) }.also { result.success(null) }
                "unrestricted" -> result.success(BandApp.unrestricted(context))
                else -> result.notImplemented()
            }
        }
    }

    fun signedIn(context: Context): Boolean = prefs(context).getString(ENTRY, null) != null

    fun attachBackground(context: Context, channel: MethodChannel) {
        val app = context.applicationContext
        val start = changes
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "load" -> reply(result) { read(app) }
                "save" -> {
                    val keys = call.argument<String>("keys").orEmpty()
                    reply(result) { changes == start && save(app, keys) }
                }
                "front" -> result.success(false)
                else -> result.notImplemented()
            }
        }
    }

    private fun reply(result: MethodChannel.Result, work: () -> Any?) {
        worker.execute {
            val value = try {
                work()
            } catch (_: Exception) {
                null
            }
            main.post { result.success(value) }
        }
    }

    private fun front(activity: Activity): Boolean = try {
        val flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
        activity.startActivity(Intent.makeMainActivity(ComponentName(activity, MainActivity::class.java)).addFlags(flags))
        true
    } catch (_: RuntimeException) {
        false
    }

    private fun secret(): SecretKey {
        val store = KeyStore.getInstance(STORE).apply { load(null) }
        (store.getKey(ALIAS, null) as? SecretKey)?.let { return it }
        val spec = KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build()
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, STORE).apply { init(spec) }.generateKey()
    }

    private fun prefs(context: Context) = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    private fun read(context: Context): String? {
        for (left in 1 downTo 0) {
            try {
                return load(context).orEmpty()
            } catch (_: AEADBadTagException) {
                return ""
            } catch (_: KeyPermanentlyInvalidatedException) {
                return ""
            } catch (_: IllegalArgumentException) {
                return ""
            } catch (_: Exception) {
                if (left > 0) Thread.sleep(400)
            }
        }
        return null
    }

    private fun load(context: Context): String? {
        val held = prefs(context).getString(ENTRY, null) ?: return null
        val sealed = Base64.decode(held, Base64.NO_WRAP)
        val cipher = Cipher.getInstance(CIPHER)
        cipher.init(Cipher.DECRYPT_MODE, secret(), GCMParameterSpec(128, sealed, 0, IV))
        return String(cipher.doFinal(sealed, IV, sealed.size - IV), Charsets.UTF_8)
    }

    private fun seal(keys: String): ByteArray {
        val cipher = Cipher.getInstance(CIPHER)
        cipher.init(Cipher.ENCRYPT_MODE, secret())
        return cipher.iv + cipher.doFinal(keys.toByteArray(Charsets.UTF_8))
    }

    private fun save(context: Context, keys: String): Boolean {
        val sealed = try {
            seal(keys)
        } catch (_: GeneralSecurityException) {
            drop()
            seal(keys)
        }
        return prefs(context).edit().putString(ENTRY, Base64.encodeToString(sealed, Base64.NO_WRAP)).commit()
    }

    private fun forget(context: Context): Boolean {
        val gone = prefs(context).edit().clear().commit()
        drop()
        return gone
    }

    private fun drop() = KeyStore.getInstance(STORE).apply { load(null) }.deleteEntry(ALIAS)
}
