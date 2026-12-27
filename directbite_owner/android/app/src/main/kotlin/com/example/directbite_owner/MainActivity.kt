package com.example.directbite_owner

import android.app.NotificationChannel
import android.app.NotificationManager
import android.media.Ringtone
import android.media.RingtoneManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var orderRingtone: Ringtone? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "order_alerts",
                "Order alerts",
                NotificationManager.IMPORTANCE_HIGH
            )
            getSystemService(NotificationManager::class.java)
                .createNotificationChannel(channel)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.example.directbite_owner/order_alert"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    try {
                        if (startOrderRingtone()) {
                            result.success(null)
                        } else {
                            result.error(
                                "NO_RINGTONE",
                                "No system ringtone is available.",
                                null
                            )
                        }
                    } catch (error: Exception) {
                        result.error(
                            "RINGTONE_START_FAILED",
                            error.message,
                            error.javaClass.name
                        )
                    }
                }
                "stop" -> {
                    stopOrderRingtone()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        stopOrderRingtone()
        super.onDestroy()
    }

    private fun startOrderRingtone(): Boolean {
        if (orderRingtone?.isPlaying == true) return true
        val ringtoneUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            ?: return false
        val ringtone = RingtoneManager.getRingtone(this, ringtoneUri) ?: return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            ringtone.setLooping(true)
        }
        ringtone.play()
        orderRingtone = ringtone
        return true
    }

    private fun stopOrderRingtone() {
        orderRingtone?.stop()
        orderRingtone = null
    }
}