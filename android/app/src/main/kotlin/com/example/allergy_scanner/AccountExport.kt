package com.example.allergy_scanner

import android.app.Activity
import android.content.Intent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

class AccountExport(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "allergy_scanner/account_export")
    private var pending: Pair<String, MethodChannel.Result>? = null

    init {
        channel.setMethodCallHandler { call, result ->
            val json = call.arguments as? String
            when {
                call.method != "saveJson" -> result.notImplemented()
                json == null -> result.error("invalid-data", null, null)
                pending != null -> result.error("busy", null, null)
                else -> {
                    pending = Pair(json, result)
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/json"
                        putExtra(Intent.EXTRA_LOCAL_ONLY, true)
                        putExtra(Intent.EXTRA_TITLE, "allergy-scanner.json")
                    }
                    try {
                        activity.startActivityForResult(intent, REQUEST_CODE)
                    } catch (_: Exception) {
                        pending = null
                        result.error("picker-unavailable", null, null)
                    }
                }
            }
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val (json, result) = pending ?: return true
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(false)
            return true
        }
        Thread {
            try {
                val stream = activity.contentResolver.openOutputStream(uri, "wt")
                    ?: throw java.io.IOException("Unable to open document")
                stream.bufferedWriter(Charsets.UTF_8).use { it.write(json) }
                activity.runOnUiThread { result.success(true) }
            } catch (_: Exception) {
                activity.runOnUiThread { result.error("write-failed", null, null) }
            }
        }.start()
        return true
    }

    fun close() {
        channel.setMethodCallHandler(null)
        pending?.second?.success(false)
        pending = null
    }

    private companion object {
        const val REQUEST_CODE = 0x4A53
    }
}
