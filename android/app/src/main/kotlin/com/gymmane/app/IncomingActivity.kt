package com.gymmane.app

import android.app.Activity
import android.content.ClipData
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle

class IncomingActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val main = Intent.makeMainActivity(ComponentName(this, MainActivity::class.java))
        when (intent.action) {
            Intent.ACTION_VIEW -> carry(main, intent.data)
            Intent.ACTION_SEND -> {
                main.putExtra(Intent.EXTRA_TEXT, intent.getStringExtra(Intent.EXTRA_TEXT))
                carry(main, streamOf(intent))
            }
            Intent.ACTION_VIEW_PERMISSION_USAGE -> main.putExtra(USAGE_EXTRA, true)
            else -> if (NfcBridge.isToday(intent)) main.putExtra(OPEN_EXTRA, "nfc/today")
        }
        for (grant in listOf(Intent.FLAG_GRANT_READ_URI_PERMISSION, 0)) {
            if (runCatching { startActivity(main.setFlags(ONE_APP or grant)) }.isSuccess) break
        }
        finish()
    }

    private fun carry(main: Intent, file: Uri?) {
        if (file != null) main.clipData = ClipData.newRawUri("", file)
    }

    @Suppress("DEPRECATION")
    private fun streamOf(intent: Intent): Uri? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }

    private companion object {
        const val ONE_APP = Intent.FLAG_ACTIVITY_NEW_TASK or
            Intent.FLAG_ACTIVITY_CLEAR_TOP or
            Intent.FLAG_ACTIVITY_SINGLE_TOP
    }
}
