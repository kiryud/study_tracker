package dev.kiryud.study_tracker

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

/// 복습 OS 푸시 알림(뼈대 (최신):66, 609 · 연결 (최신):52).
///
/// 무엇을 언제 알릴지는 Dart가 복습 데이터·설정에서 계산해 목록으로 넘긴다
/// (review_notices.dart). 여기서는 그 목록을 받아 두고, 가장 이른 것 하나만
/// 예약한다. 그 시각이 오면 그때까지의 것을 알림으로 띄우고 다음 것을
/// 예약한다. 목록이 같으면 아무것도 바꾸지 않으므로 몇 번 다시 받아도 예약이
/// 겹치지 않는다. 기기를 다시 켜면 받아 둔 목록으로 다시 예약한다.
object ReviewNotifier {
    private const val CHANNEL_ID = "review"
    private const val CHANNEL_NAME = "복습 알림"
    private const val KEY_LIST = "review_list"
    /// 이 시각까지의 알림은 이미 처리했다(띄웠거나, 지난 것이라 건너뜀)
    private const val KEY_DONE_UNTIL = "review_done_until"
    private const val PRIMARY = 0xFF50BCDF.toInt()

    /// Dart가 넘긴 목록으로 예약을 통째로 바꾼다
    fun set(c: Context, json: String) {
        val p = Bridge.prefs(c)
        if (p.getString(KEY_LIST, null) == json) {
            // 같은 목록: 예약은 그대로(앱을 다시 켠 경우 등에 대비해 걸어만 둔다)
            schedule(c)
            return
        }
        // 목록이 바뀌었다: 목록에서 빠진 것(끝낸 복습 등)은 떠 있는 알림도 내리고,
        // 지금보다 앞선 시각의 것은 알리지 않는다
        val kept = runCatching { JSONArray(json) }.getOrDefault(JSONArray())
            .let { a -> (0 until a.length()).map { a.getJSONObject(it).getInt("id") }.toSet() }
        val nm = c.getSystemService(NotificationManager::class.java)
        for (old in load(c)) if (old.getInt("id") !in kept) nm.cancel(old.getInt("id"))
        p.edit().putString(KEY_LIST, json).putLong(KEY_DONE_UNTIL, System.currentTimeMillis()).commit()
        schedule(c)
    }

    private fun load(c: Context): List<JSONObject> {
        val arr = runCatching { JSONArray(Bridge.prefs(c).getString(KEY_LIST, "[]")) }.getOrDefault(JSONArray())
        return (0 until arr.length()).map { arr.getJSONObject(it) }
    }

    /// 아직 처리하지 않은 것 가운데 가장 이른 시각 하나만 예약한다
    fun schedule(c: Context) {
        val am = c.getSystemService(AlarmManager::class.java)
        val pi = alarmIntent(c)
        am.cancel(pi)
        val doneUntil = Bridge.prefs(c).getLong(KEY_DONE_UNTIL, 0L)
        val next = load(c).map { it.getLong("atMs") }.filter { it > doneUntil }.minOrNull() ?: return
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()) {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pi)
        } else {
            // 정확한 알람 권한이 없으면 기기가 쉬는 중에도 울리는 부정확한 알람
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pi)
        }
    }

    /// 예약한 시각이 왔다: 그때까지의 것을 띄우고 다음 것을 예약한다
    fun onAlarm(c: Context) {
        val p = Bridge.prefs(c)
        val doneUntil = p.getLong(KEY_DONE_UNTIL, 0L)
        val now = System.currentTimeMillis()
        val nm = c.getSystemService(NotificationManager::class.java)
        for (n in load(c)) {
            val at = n.getLong("atMs")
            if (at <= doneUntil || at > now) continue
            nm.notify(n.getInt("id"), build(c, n))
        }
        p.edit().putLong(KEY_DONE_UNTIL, now).commit()
        schedule(c)
    }

    /// 기기를 다시 켰다: 꺼져 있던 동안 지난 것은 건너뛰고 다시 예약한다
    fun onBoot(c: Context) {
        Bridge.prefs(c).edit().putLong(KEY_DONE_UNTIL, System.currentTimeMillis()).commit()
        schedule(c)
    }

    private fun ensureChannel(c: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = c.getSystemService(NotificationManager::class.java)
        if (nm.getNotificationChannel(CHANNEL_ID) != null) return
        nm.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, CHANNEL_NAME, NotificationManager.IMPORTANCE_DEFAULT)
        )
    }

    private fun build(c: Context, n: JSONObject): Notification {
        ensureChannel(c)
        @Suppress("DEPRECATION")
        val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(c, CHANNEL_ID)
        } else {
            Notification.Builder(c)
        }
        val body = n.optString("body")
        b.setSmallIcon(R.drawable.ic_stat_review)
            .setColor(PRIMARY)
            .setContentTitle(n.optString("title"))
            .setWhen(n.getLong("atMs"))
            .setShowWhen(true)
            .setAutoCancel(true)
            .setCategory(Notification.CATEGORY_REMINDER)
            .setContentIntent(MeasureNotifier.openIntent(c, n.optString("open"), n.getInt("id")))
        if (body.isNotEmpty()) b.setContentText(body)
        return b.build()
    }

    private fun alarmIntent(c: Context): PendingIntent =
        PendingIntent.getBroadcast(
            c, 0, Intent(c, ReviewAlarmReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
}

/// 예약한 복습 알림 시각
class ReviewAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) = ReviewNotifier.onAlarm(context)
}

/// 기기를 다시 켜면 알람이 지워지므로 받아 둔 목록으로 다시 예약하고, 홈 화면
/// 위젯도 지금 날짜로 다시 그린다(날 바뀜 예약 포함)
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return
        ReviewNotifier.onBoot(context)
        HomeWidgets.updateAll(context)
    }
}
