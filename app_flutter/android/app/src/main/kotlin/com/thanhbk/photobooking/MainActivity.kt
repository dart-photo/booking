package com.thanhbk.photobooking

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannels()
    }

    /**
     * `setSecure` (lib/core/platform/secure_screen.dart): while on, the window is left out of
     * screenshots, recordings and the recent apps list. A new activity starts with it off.
     */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "photobooking/secure_screen")
            .setMethodCallHandler { call, result ->
                if (call.method != "setSecure") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                if (call.arguments == true) {
                    window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                } else {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                }
                result.success(null)
            }
    }

    /**
     * `default` makes sound; `quiet` is for pushes inside the user's quiet hours
     * (no sound, no vibration). The server picks one per push (plan 10a, S17.02).
     */
    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val manager = getSystemService(NotificationManager::class.java) ?: return
        manager.createNotificationChannel(
            NotificationChannel("default", "Thông báo", NotificationManager.IMPORTANCE_HIGH),
        )
        val quiet = NotificationChannel(
            "quiet",
            "Thông báo yên lặng",
            NotificationManager.IMPORTANCE_LOW,
        )
        quiet.setSound(null, null)
        quiet.enableVibration(false)
        manager.createNotificationChannel(quiet)
    }
}
