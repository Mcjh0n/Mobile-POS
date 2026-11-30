package com.example.pos_mobile

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pos_mobile/printer")
            .setMethodCallHandler { call, result ->
                when (call.method) {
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
    }
}
