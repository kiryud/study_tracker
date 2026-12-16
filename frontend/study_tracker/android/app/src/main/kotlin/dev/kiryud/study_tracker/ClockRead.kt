package dev.kiryud.study_tracker

import android.content.Context
import android.os.Build
import android.os.SystemClock
import android.provider.Settings

/// 시계를 한 번 읽은 값: 벽시계·단조 시계(elapsedRealtime)·부팅 식별값.
/// Dart의 ClockStamp와 같은 꼴(`study_tracker/clock`의 read와 같은 규칙).
object ClockRead {
    fun stamp(context: Context): Map<String, Any> {
        val wall = System.currentTimeMillis()
        val mono = SystemClock.elapsedRealtime()
        val bootCount = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            Settings.Global.getInt(context.contentResolver, Settings.Global.BOOT_COUNT, -1)
        } else {
            -1
        }
        return if (bootCount >= 0) {
            mapOf("wallMs" to wall, "monoMs" to mono, "bootKind" to "exact", "bootValue" to "android-$bootCount")
        } else {
            mapOf("wallMs" to wall, "monoMs" to mono, "bootKind" to "bootWall", "bootValue" to wall - mono)
        }
    }
}
