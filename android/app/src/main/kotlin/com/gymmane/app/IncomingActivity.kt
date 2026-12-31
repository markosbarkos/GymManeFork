package com.gymmane.app

import android.app.Activity
import android.content.Intent
import android.os.Bundle

class IncomingActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val main = Intent(intent).setClass(this, MainActivity::class.java)
        if (main.hasCategory(Intent.CATEGORY_INFO)) {
            main.removeCategory(Intent.CATEGORY_INFO)
            main.setAction(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        }
        for (grant in listOf(Intent.FLAG_GRANT_READ_URI_PERMISSION, 0)) {
            if (runCatching { startActivity(main.setFlags(ONE_APP or grant)) }.isSuccess) break
        }
        finish()
    }

    private companion object {
        const val ONE_APP = Intent.FLAG_ACTIVITY_NEW_TASK or
            Intent.FLAG_ACTIVITY_CLEAR_TOP or
            Intent.FLAG_ACTIVITY_SINGLE_TOP
    }
}
