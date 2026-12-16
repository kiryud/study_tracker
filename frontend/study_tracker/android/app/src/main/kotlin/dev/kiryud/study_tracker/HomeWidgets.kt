package dev.kiryud.study_tracker

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.Paint
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

/// 홈 화면 위젯: 오늘의 복습, 오늘의 루틴(뼈대 (최신):183~186). 크기는 1×1과 2×1.
///
/// 보일 내용은 Dart가 앱 상태에서 계산해 며칠 치를 넘겨 둔다(`home_widgets.dart`).
/// 여기서는 지금이 든 날의 것을 골라 그리고, 그날이 끝나는 순간(하루 시작
/// 시각)에 다시 그린다. 루틴 줄을 누르면 그 자리에서 체크를 바꿔 그리고, 앱의
/// 루틴 체크와 같은 이벤트로 Dart에 보낸다(연결 (최신):54, 203).
object HomeWidgets {
    enum class Kind(val open: String, val nameRes: Int) {
        REVIEW("reminder_review", R.string.widget_review),
        ROUTINE("reminder_routine", R.string.widget_routine),
    }

    /// 위젯 하나의 종류와 칸 수(가로)
    class Spec(val provider: Class<out AppWidgetProvider>, val kind: Kind, val cols: Int)

    val specs = listOf(
        Spec(ReviewWidget1::class.java, Kind.REVIEW, 1),
        Spec(ReviewWidget2::class.java, Kind.REVIEW, 2),
        Spec(RoutineWidget1::class.java, Kind.ROUTINE, 1),
        Spec(RoutineWidget2::class.java, Kind.ROUTINE, 2),
    )

    // ── 내용 ──

    /// Dart가 넘긴 내용으로 바꾼다. Dart가 아직 반영하지 않은 위젯 체크(받아 둔
    /// 것)는 그 위에 다시 얹어, 앱 상태가 위젯 체크를 덮어쓰지 않게 한다.
    fun set(c: Context, json: String) {
        val payload = runCatching { JSONObject(json) }.getOrNull() ?: return
        for (k in Bridge.keptRoutineChecks(c)) {
            mark(payload, k.getString("routineId"), k.getBoolean("done"), k.getLong("atMs"))
        }
        store(c, payload)
        updateAll(c)
    }

    /// 위젯에서 루틴을 체크했다: 누른 순간이 든 날의 그 루틴을 바꿔 그린다
    fun check(c: Context, routineId: String, done: Boolean, atMs: Long) {
        val payload = load(c) ?: return
        mark(payload, routineId, done, atMs)
        store(c, payload)
        updateAll(c)
    }

    private fun load(c: Context): JSONObject? =
        Bridge.prefs(c).getString(Bridge.KEY_WIDGETS, null)?.let { runCatching { JSONObject(it) }.getOrNull() }

    private fun store(c: Context, payload: JSONObject) {
        Bridge.prefs(c).edit().putString(Bridge.KEY_WIDGETS, payload.toString()).commit()
    }

    private fun days(payload: JSONObject): List<JSONObject> =
        (payload.optJSONArray("days") ?: JSONArray()).let { a -> (0 until a.length()).map { a.getJSONObject(it) } }

    /// [atMs]가 든 날(없으면 null: 넘겨받은 날들이 다 지났다)
    private fun dayAt(payload: JSONObject, atMs: Long): JSONObject? =
        days(payload).firstOrNull { atMs >= it.getLong("fromMs") && atMs < it.getLong("toMs") }

    private fun mark(payload: JSONObject, routineId: String, done: Boolean, atMs: Long) {
        val list = dayAt(payload, atMs)?.optJSONArray("routines") ?: return
        for (i in 0 until list.length()) {
            val r = list.getJSONObject(i)
            if (r.getString("id") == routineId) r.put("done", done)
        }
    }

    // ── 그리기 ──

    fun updateAll(c: Context) {
        val mgr = AppWidgetManager.getInstance(c)
        val now = System.currentTimeMillis()
        val today = load(c)?.let { dayAt(it, now) }
        for (spec in specs) {
            for (id in mgr.getAppWidgetIds(ComponentName(c, spec.provider))) {
                mgr.updateAppWidget(id, views(c, spec, today, mgr.getAppWidgetOptions(id)))
            }
        }
        scheduleDayEnd(c, today)
    }

    /// 가로·세로 화면마다 높이가 달라, 각 높이에 들어가는 줄 수로 따로 그린다
    private fun views(c: Context, spec: Spec, today: JSONObject?, options: Bundle): RemoteViews {
        val land = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT)
        val port = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT)
        if (land <= 0 || port <= 0 || land == port) return layout(c, spec, today, maxOf(land, port))
        return RemoteViews(layout(c, spec, today, land), layout(c, spec, today, port))
    }

    /// 높이 [heightDp]에 온전히 들어가는 줄 수(적어도 한 줄). 크기를 모르면 한 줄.
    private fun rowsThatFit(c: Context, heightDp: Int): Int {
        val res = c.resources
        val h = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, heightDp.toFloat(), res.displayMetrics)
        val body = h - 2 * res.getDimension(R.dimen.widget_pad) -
            res.getDimension(R.dimen.widget_head_h) - res.getDimension(R.dimen.widget_gap)
        return maxOf(1, (body / res.getDimension(R.dimen.widget_row_h)).toInt())
    }

    private fun layout(c: Context, spec: Spec, today: JSONObject?, heightDp: Int): RemoteViews {
        val v = RemoteViews(c.packageName, R.layout.widget_home)
        v.setTextViewText(R.id.widget_name, c.getString(spec.kind.nameRes))
        // 줄이 아닌 곳을 누르면 리마인더의 그 구역(연결 (최신):202~203)
        v.setOnClickPendingIntent(android.R.id.background, MeasureNotifier.openIntent(c, spec.kind.open, REQ_OPEN))
        val wide = spec.cols > 1
        v.setViewVisibility(R.id.widget_page, if (wide) View.VISIBLE else View.GONE)
        v.setViewVisibility(R.id.widget_col2, if (wide) View.VISIBLE else View.GONE)
        v.removeAllViews(R.id.widget_col1)
        v.removeAllViews(R.id.widget_col2)

        val rows = when (spec.kind) {
            Kind.REVIEW -> reviewRows(c, today)
            Kind.ROUTINE -> routineRows(c, today)
        }
        val perCol = rowsThatFit(c, heightDp)
        rows.take(perCol * spec.cols).forEachIndexed { i, row ->
            v.addView(if (i < perCol) R.id.widget_col1 else R.id.widget_col2, row)
        }
        return v
    }

    private fun items(today: JSONObject?, key: String): List<JSONObject> =
        (today?.optJSONArray(key) ?: JSONArray()).let { a -> (0 until a.length()).map { a.getJSONObject(it) } }

    private fun reviewRows(c: Context, today: JSONObject?): List<RemoteViews> {
        // 넘겨받은 날이 다 지났으면(today == null) 아는 것이 없으니 비워 둔다
        if (today == null) return emptyList()
        val list = items(today, "reviews")
        if (list.isEmpty()) {
            return listOf(RemoteViews(c.packageName, R.layout.widget_row_text).apply {
                setTextViewText(R.id.row_text, c.getString(R.string.widget_review_empty))
            })
        }
        return list.map { r ->
            RemoteViews(c.packageName, R.layout.widget_row_review).apply {
                setTextViewText(R.id.row_title, r.optString("title"))
                setTextViewText(R.id.row_stage, c.getString(R.string.widget_stage, r.optInt("stage")))
                val color = runCatching { Color.parseColor(r.optString("color")) }.getOrNull()
                    ?: c.getColor(R.color.widget_mute)
                setInt(R.id.row_dot, "setColorFilter", color)
            }
        }
    }

    private fun routineRows(c: Context, today: JSONObject?): List<RemoteViews> =
        items(today, "routines").map { r ->
            val done = r.optBoolean("done")
            RemoteViews(c.packageName, R.layout.widget_row_routine).apply {
                setTextViewText(R.id.row_title, r.optString("title"))
                setImageViewResource(R.id.row_check, if (done) R.drawable.widget_check_on else R.drawable.widget_check_off)
                setTextColor(R.id.row_title, c.getColor(if (done) R.color.widget_mute else R.color.widget_ink))
                setInt(
                    R.id.row_title, "setPaintFlags",
                    Paint.ANTI_ALIAS_FLAG or (if (done) Paint.STRIKE_THRU_TEXT_FLAG else 0)
                )
                setOnClickPendingIntent(R.id.row, checkIntent(c, r.getString("id"), !done))
            }
        }

    private fun checkIntent(c: Context, routineId: String, done: Boolean): PendingIntent =
        PendingIntent.getBroadcast(
            c, 0,
            Intent(c, WidgetCheckReceiver::class.java).setData(
                Uri.Builder().scheme("study-tracker").authority("routine")
                    .appendPath(routineId).appendQueryParameter(WidgetCheckReceiver.Q_DONE, done.toString()).build()
            ),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

    // ── 날이 바뀔 때 ──

    /// 지금 보이는 날이 끝나는 순간에 다시 그리도록 예약한다(기기를 깨우지는 않는다)
    private fun scheduleDayEnd(c: Context, today: JSONObject?) {
        val am = c.getSystemService(AlarmManager::class.java)
        val pi = PendingIntent.getBroadcast(
            c, 0, Intent(c, WidgetDayReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        am.cancel(pi)
        val at = today?.getLong("toMs") ?: return
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()) {
            am.setExact(AlarmManager.RTC, at, pi)
        } else {
            am.set(AlarmManager.RTC, at, pi)
        }
    }

    private const val REQ_OPEN = 3
}

/// 위젯 공통: 놓일 때·크기가 바뀔 때 다시 그린다
abstract class HomeWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) =
        HomeWidgets.updateAll(context)

    override fun onAppWidgetOptionsChanged(
        context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int, newOptions: Bundle,
    ) = HomeWidgets.updateAll(context)
}

class ReviewWidget1 : HomeWidget()
class ReviewWidget2 : HomeWidget()
class RoutineWidget1 : HomeWidget()
class RoutineWidget2 : HomeWidget()

/// 위젯의 루틴 줄을 눌렀다: 그 자리에서 체크를 바꿔 그리고, 앱의 루틴 체크와
/// 같은 이벤트로 Dart에 보낸다. 앱 엔진이 없으면 받아 두었다가 앱이 상태를
/// 읽을 때 넘긴다.
class WidgetCheckReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val data = intent.data ?: return
        val routineId = data.lastPathSegment ?: return
        val done = data.getQueryParameter(Q_DONE)?.toBooleanStrictOrNull() ?: return
        val atMs = System.currentTimeMillis()
        val check = mapOf("routineId" to routineId, "done" to done, "atMs" to atMs)
        // 받아 두기를 먼저: Dart가 이 체크를 반영하기 전에 보낸 내용이 와도 체크가 남는다
        HomeWidgets.check(context, routineId, done, atMs)
        Bridge.deliver(context, "routineCheck", check) { Bridge.keepRoutineCheck(it, check) }
    }

    companion object {
        const val Q_DONE = "done"
    }
}

/// 하루 시작 시각이 지났다: 다음 날 것으로 다시 그린다
class WidgetDayReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) = HomeWidgets.updateAll(context)
}
