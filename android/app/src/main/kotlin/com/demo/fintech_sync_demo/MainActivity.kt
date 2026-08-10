package com.demo.fintech_sync_demo

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Main Activity with MethodChannel registration for certificate pinning.
 *
 * [Interview note]: The MethodChannel is registered here in the Activity
 * lifecycle. When Dart calls `MethodChannel('com.demo.fintechsync/security')`,
 * this is where the call lands. We delegate to CertPinning for the actual
 * SPKI hash verification.
 */
class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.demo.fintechsync/security"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val certPinning = CertPinning()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "verifyCertificate" -> {
                        val host = call.argument<String>("host")
                        if (host != null) {
                            certPinning.verifyCertificate(host) { success ->
                                runOnUiThread {
                                    result.success(success)
                                }
                            }
                        } else {
                            result.error("INVALID_ARGUMENT", "Host is required", null)
                        }
                    }
                    "isPinningAvailable" -> {
                        result.success(true)
                    }
                    else -> {
                        result.notImplemented()
                    }
                }
            }
    }
}
