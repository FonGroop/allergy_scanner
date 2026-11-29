package com.example.allergy_scanner

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var ocr: NativeOcrHandler? = null

    private var accountExport: AccountExport? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        accountExport = AccountExport(this, flutterEngine.dartExecutor.binaryMessenger)
        ocr = NativeOcrHandler(applicationContext)
        NativeOcrApi.setUp(flutterEngine.dartExecutor.binaryMessenger, ocr)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (accountExport?.onActivityResult(requestCode, resultCode, data) == true) return
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        NativeOcrApi.setUp(flutterEngine.dartExecutor.binaryMessenger, null)
        accountExport?.close()
        accountExport = null
        ocr?.close()
        ocr = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
