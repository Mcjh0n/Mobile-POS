package com.example.pos_mobile

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import android.view.WindowManager
import java.io.File
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var secretScreenCount = 0

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pos_mobile/printer")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "trustedClock" -> result.success(
                        mapOf(
                            "elapsedMillis" to SystemClock.elapsedRealtime(),
                            "bootId" to runCatching {
                                File("/proc/sys/kernel/random/boot_id").readText().trim()
                            }.getOrDefault("boot-${Settings.Global.getInt(contentResolver, Settings.Global.BOOT_COUNT, 0)}")
                        )
                    )
                    "hasBluetoothPermission" -> result.success(
                        Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                            (checkSelfPermission(Manifest.permission.BLUETOOTH_CONNECT) ==
                                PackageManager.PERMISSION_GRANTED &&
                             checkSelfPermission(Manifest.permission.BLUETOOTH_SCAN) ==
                                PackageManager.PERMISSION_GRANTED)
                    )
                    "openBluetoothSettings" -> {
                        try {
                            startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
                            result.success(null)
                        } catch (error: android.content.ActivityNotFoundException) {
                            result.error("UNAVAILABLE", "Bluetooth settings are unavailable.", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pos_mobile/security")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setSecretScreen" -> {
                        val enabled = call.arguments as? Boolean
                        if (enabled == null) {
                            result.error("INVALID_ARGUMENT", "Expected a boolean.", null)
                        } else {
                            secretScreenCount = (secretScreenCount + if (enabled) 1 else -1).coerceAtLeast(0)
                            if (secretScreenCount > 0) {
                                window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            } else {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            }
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
