package com.roidnet.securityplusprep

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Exposes the launch intent's extras to Dart so a debug build can be started
 * straight into a screen for emulator screenshots. Release builds ignore it.
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "roidnet/launch")
            .setMethodCallHandler { call, result ->
                if (call.method == "extras") {
                    val map = HashMap<String, Any>()
                    intent?.extras?.keySet()?.forEach { key ->
                        val value = intent.extras?.get(key)
                        if (value is String || value is Boolean || value is Int) {
                            map[key] = value as Any
                        }
                    }
                    result.success(map)
                } else {
                    result.notImplemented()
                }
            }
    }
}
