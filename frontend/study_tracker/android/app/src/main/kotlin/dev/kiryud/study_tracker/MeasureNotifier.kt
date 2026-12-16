package dev.kiryud.study_tracker

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import org.json.JSONObject

/// 상태 표시줄·잠금 화면의 측정 알림(뼈대 (최신):188~190, 313~318).
///
/// 알림 내용은 Dart가 측정 상태에서 계산해 넘긴 값(measure_notice.dart의
/// MeasureNotice)에서만 만든다. 흐르는 시간은 OS의 크로노미터가 그리고, 다음
/// 시간 이벤트(포모도로 단계 끝·시험 단계 끝)는 그 값에서 계산한 마감 시각
/// 하나만 예약한다. 이벤트가 오거나 앱이 깨어나 값을 다시 보내면 다시
/// 계산한다(같은 값이면 같은 예약).
object MeasureNotifier {
    const val NOTIF_ID = 1001
    private const val CHANNEL_ID = "measure"
    private const val CHANNEL_NAME = "측정 중"
    private const val STOP_LABEL = "종료"
    private const val PRIMARY = 0xFF50BCDF.toInt()

    /// 포모도로 한 바퀴(집중+휴식)가 끝날 때의 진동
    private val LAP_VIBRATION = longArrayOf(0, 400, 200, 400)

    /// 다음 시간 이벤트: 그 단조 시계 시각, 한 바퀴 끝이면 진동
    data class Next(val atMono: Long, val lapEnd: Boolean)

    fun ensureChannel(c: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = c.getSystemService(NotificationManager::class.java)
        if (nm.getNotificationChannel(CHANNEL_ID) != null) return
        nm.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, CHANNEL_NAME, NotificationManager.IMPORTANCE_LOW).apply {
                setShowBadge(false)
                enableVibration(false)
                setSound(null, null)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
        )
    }

    /// 알림 한 장과 다음 시간 이벤트
    fun build(c: Context, spec: JSONObject): Pair<Notification, Next?> {
        ensureChannel(c)
        val nowMono = SystemClock.elapsedRealtime()
        val nowWall = System.currentTimeMillis()
        fun wallOf(mono: Long) = nowWall + (mono - nowMono)

        @Suppress("DEPRECATION")
        val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(c, CHANNEL_ID)
        } else {
            Notification.Builder(c).setPriority(Notification.PRIORITY_LOW)
        }
        b.setSmallIcon(R.drawable.ic_stat_measure)
            .setColor(PRIMARY)
            .setContentTitle(spec.optString("title"))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(openIntent(c, "tracker"))
            .addAction(
                Notification.Action.Builder(null, STOP_LABEL, stopIntent(c)).build()
            )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            b.setCategory(Notification.CATEGORY_STOPWATCH)
            b.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
        }

        var next: Next? = null
        when (spec.optString("mode")) {
            "up" -> {
                b.setUsesChronometer(true).setShowWhen(true).setWhen(wallOf(spec.getLong("baseMono")))
            }
            "cycle" -> {
                val base = spec.getLong("baseMono")
                val focus = spec.getLong("focusMs")
                val brk = spec.getLong("breakMs")
                val withBreak = spec.optBoolean("withBreak")
                val cycle = focus + brk
                val e = maxOf(0L, nowMono - base)
                val k = e / cycle
                val inCycle = e - k * cycle
                val lapEndMono = base + (k + 1) * cycle
                val (label, end) = when {
                    !withBreak -> null to lapEndMono
                    inCycle < focus -> spec.optString("focusLabel") to base + k * cycle + focus
                    else -> spec.optString("breakLabel") to lapEndMono
                }
                if (label != null) b.setContentText(label)
                b.setUsesChronometer(true).setChronometerCountDown(true).setShowWhen(true).setWhen(wallOf(end))
                next = Next(end, end == lapEndMono)
            }
            "steps" -> {
                val steps = spec.getJSONArray("steps")
                val all = (0 until steps.length()).map { steps.getJSONObject(it) }
                val cur = all.firstOrNull { it.getLong("endMono") > nowMono } ?: all.lastOrNull()
                if (cur != null) {
                    val end = cur.getLong("endMono")
                    b.setContentText(cur.optString("label"))
                    if (end > nowMono) {
                        b.setUsesChronometer(true).setChronometerCountDown(true).setShowWhen(true).setWhen(wallOf(end))
                        next = Next(end, false)
                    } else {
                        b.setShowWhen(false)
                    }
                }
            }
            else -> {
                b.setContentText(spec.optString("text")).setShowWhen(false)
            }
        }
        return b.build() to next
    }

    /// 알림을 다시 그리고 다음 이벤트를 예약한다(서비스가 떠 있을 때)
    fun refresh(c: Context) {
        val spec = Bridge.loadSpec(c) ?: return
        val (n, next) = build(c, spec)
        c.getSystemService(NotificationManager::class.java).notify(NOTIF_ID, n)
        schedule(c, spec.optString("key"), next)
    }

    /// 측정을 끝낸다: 예약·알림·서비스를 모두 내린다
    fun hide(c: Context) {
        Bridge.saveSpec(c, null)
        cancelAlarm(c)
        c.stopService(Intent(c, MeasureService::class.java))
        c.getSystemService(NotificationManager::class.java).cancel(NOTIF_ID)
    }

    // ── 시간 이벤트 ──

    private var listener: AlarmManager.OnAlarmListener? = null

    /// 다음 이벤트 하나만 예약한다(같은 PendingIntent라 다시 부르면 바뀐다).
    /// 정확한 알람 권한이 있으면 기기가 잠들어도 깨우는 정확한 알람, 없으면
    /// 권한이 필요 없는 정확한 알람(OnAlarmListener: 서비스가 프로세스를
    /// 살려 두는 동안)으로 예약한다.
    fun schedule(c: Context, key: String, next: Next?) {
        cancelAlarm(c)
        if (next == null) return
        val am = c.getSystemService(AlarmManager::class.java)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()) {
            am.setExactAndAllowWhileIdle(
                AlarmManager.ELAPSED_REALTIME_WAKEUP, next.atMono, alarmIntent(c, key, next.lapEnd)
            )
        } else {
            val app = c.applicationContext
            val l = AlarmManager.OnAlarmListener { onEvent(app, key, next.lapEnd) }
            listener = l
            am.setExact(
                AlarmManager.ELAPSED_REALTIME_WAKEUP, next.atMono, "study_tracker:measure", l,
                Handler(Looper.getMainLooper())
            )
        }
    }

    private fun cancelAlarm(c: Context) {
        val am = c.getSystemService(AlarmManager::class.java)
        am.cancel(alarmIntent(c, "", false))
        listener?.let { am.cancel(it) }
        listener = null
    }

    /// 예약한 이벤트가 왔다: 그 측정이 아직이면 한 바퀴 끝에 진동하고 다시 그린다
    fun onEvent(c: Context, key: String, lapEnd: Boolean) {
        val spec = Bridge.loadSpec(c) ?: return
        if (spec.optString("key") != key || !MeasureService.running) return
        if (lapEnd) vibrate(c)
        refresh(c)
    }

    private fun vibrate(c: Context) {
        val v: Vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            c.getSystemService(VibratorManager::class.java).defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            c.getSystemService(Vibrator::class.java)
        }
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        @Suppress("DEPRECATION")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            v.vibrate(VibrationEffect.createWaveform(LAP_VIBRATION, -1), attrs)
        } else {
            v.vibrate(LAP_VIBRATION, -1, attrs)
        }
    }

    // ── 누르는 곳 ──

    private fun alarmIntent(c: Context, key: String, lapEnd: Boolean): PendingIntent =
        PendingIntent.getBroadcast(
            c, 0,
            Intent(c, MeasureAlarmReceiver::class.java)
                .putExtra("key", key)
                .putExtra("lapEnd", lapEnd),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

    private fun stopIntent(c: Context): PendingIntent =
        PendingIntent.getBroadcast(
            c, 1, Intent(c, MeasureStopReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

    /// 앱을 열어 [where]로 간다(MainActivity가 Dart에 넘김)
    fun openIntent(c: Context, where: String, requestCode: Int = 2): PendingIntent =
        PendingIntent.getActivity(
            c, requestCode,
            Intent(c, MainActivity::class.java)
                .setAction("study_tracker.open.$where")
                .putExtra(MainActivity.EXTRA_OPEN, where)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
}
