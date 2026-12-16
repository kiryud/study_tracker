package dev.kiryud.study_tracker

import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder

/// 측정 중 앱을 살려 두는 포그라운드 서비스(뼈대 (최신):318). 알림은
/// [MeasureNotifier]가 만들고, 측정이 끝나면 [MeasureNotifier.hide]가 내린다.
/// 앱 화면을 닫아도(최근 앱에서 밀어도) 측정 알림은 남고, 다시 열면 이어서 잰다.
class MeasureService : Service() {
    companion object {
        @Volatile
        var running = false
            private set

        /// 측정 알림을 띄우거나 고친다(spec은 저장된 뒤)
        fun show(c: Context) {
            if (running) {
                MeasureNotifier.refresh(c)
                return
            }
            val i = Intent(c, MeasureService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) c.startForegroundService(i) else c.startService(i)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val spec = Bridge.loadSpec(this)
        if (spec == null) {
            stopSelf()
            return START_NOT_STICKY
        }
        val (n, next) = MeasureNotifier.build(this, spec)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(MeasureNotifier.NOTIF_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(MeasureNotifier.NOTIF_ID, n)
        }
        running = true
        MeasureNotifier.schedule(this, spec.optString("key"), next)
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        running = false
        super.onDestroy()
    }
}

/// 예약한 시간 이벤트(포모도로 단계 끝·시험 단계 끝)
class MeasureAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        MeasureNotifier.onEvent(
            context,
            intent.getStringExtra("key") ?: return,
            intent.getBooleanExtra("lapEnd", false)
        )
    }
}

/// 상태 표시줄의 종료(뼈대 (최신):189): 누른 순간의 시계로 모두 멈추기를
/// 보낸다. 앱 엔진이 없으면 받아 두었다가 앱을 열 때 넘긴다.
class MeasureStopReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val spec = Bridge.loadSpec(context) ?: return
        val stop: Map<String, Any?> = ClockRead.stamp(context) + ("key" to spec.optString("key"))
        MeasureNotifier.hide(context)
        Bridge.deliver(context, "stop", stop) { Bridge.keepStop(it, stop) }
    }
}
