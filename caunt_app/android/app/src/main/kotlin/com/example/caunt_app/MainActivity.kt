package com.example.caunt_app

import android.app.AlarmManager
import android.content.Context
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "caunt_app/exact_alarm"

    override fun configureFlutterEngine(flutterEngine: io.flutter.embedding.engine.FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "canScheduleExactAlarms") {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                    result.success(am.canScheduleExactAlarms())
                } else {
                    result.success(true) // Android 12 öncesi otomatik true
                }
            } else {
                result.notImplemented()
            }
        }
    }
}
