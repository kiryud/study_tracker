package dev.kiryud.study_tracker

import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // 측정 시계: 단조 시계(기기가 잠든 시간 포함)와 부팅 식별값
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "study_tracker/clock")
            .setMethodCallHandler { call, result ->
                if (call.method != "read") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val mono = SystemClock.elapsedRealtime()
                val bootCount = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    Settings.Global.getInt(contentResolver, Settings.Global.BOOT_COUNT, -1)
                } else {
                    -1
                }
                result.success(
                    if (bootCount >= 0) {
                        mapOf("monoMs" to mono, "bootKind" to "exact", "bootValue" to "android-$bootCount")
                    } else {
                        mapOf("monoMs" to mono, "bootKind" to "bootWall", "bootValue" to System.currentTimeMillis() - mono)
                    }
                )
            }
    }
}
