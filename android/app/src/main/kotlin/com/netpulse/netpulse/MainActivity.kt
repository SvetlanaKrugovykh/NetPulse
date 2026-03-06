package com.netpulse.netpulse

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Register the native ping/scan channel.
        // All heavy network operations run on background threads - never on the main thread.
        NetworkPlugin.register(
            flutterEngine.dartExecutor.binaryMessenger,
            applicationContext
        )
    }
}

