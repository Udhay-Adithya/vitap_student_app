package com.udhay.vitapstudentapp

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.udhay.vitapstudentapp/gmail")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val intent = packageManager.getLaunchIntentForPackage("com.google.android.gm")
                if (intent == null) {
                    result.success(false)
                } else {
                    startActivity(intent)
                    result.success(true)
                }
            }
    }
}
