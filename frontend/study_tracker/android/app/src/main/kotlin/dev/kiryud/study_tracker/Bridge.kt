package dev.kiryud.study_tracker

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.content.SharedPreferences
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

/// 앱(Dart)과 앱 바깥(상태 표시줄 알림·홈 화면 위젯)을 잇는 곳.
///
/// 앱 바깥에서 생긴 일은 앱 엔진이 있으면 바로 Dart에 보내고(앱 안 동작과 같은
/// 이벤트로 처리), 엔진이 없거나 Dart가 아직 상태를 읽지 않았으면 받아 두었다가
/// Dart가 `takeInbox`로 가져간다.
object Bridge {
    private const val PREFS = "st_platform"
    private const val KEY_SPEC = "measure_spec"
    private const val KEY_STOP = "pending_stop"
    private const val KEY_ROUTINES = "routine_queue"
    private const val KEY_OPEN = "open"
    const val KEY_WIDGETS = "widget_payload"
    const val KEY_NOTIF_ASKED = "notif_asked"

    /// 지금 붙어 있는 앱 엔진의 채널(없으면 null)
    @Volatile
    var channel: MethodChannel? = null

    fun prefs(c: Context): SharedPreferences =
        c.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    // ── 측정 알림 ──

    fun loadSpec(c: Context): JSONObject? =
        prefs(c).getString(KEY_SPEC, null)?.let { runCatching { JSONObject(it) }.getOrNull() }

    fun saveSpec(c: Context, json: String?) {
        prefs(c).edit().apply {
            if (json == null) remove(KEY_SPEC) else putString(KEY_SPEC, json)
        }.commit()
    }

    // ── Dart로 보내기 ──

    /// [method]를 Dart에 보낸다. 엔진이 없거나 Dart가 거절하면 [keep]으로 받아 둔다.
    fun deliver(c: Context, method: String, args: Map<String, Any?>, keep: (Context) -> Unit) {
        val app = c.applicationContext
        Handler(Looper.getMainLooper()).post {
            val ch = channel
            if (ch == null) {
                keep(app)
                return@post
            }
            ch.invokeMethod(method, args, object : MethodChannel.Result {
                override fun success(result: Any?) {}
                override fun error(code: String, message: String?, details: Any?) = keep(app)
                override fun notImplemented() = keep(app)
            })
        }
    }

    fun keepStop(c: Context, stop: Map<String, Any?>) {
        prefs(c).edit().putString(KEY_STOP, JSONObject(stop).toString()).commit()
    }

    fun keepRoutineCheck(c: Context, check: Map<String, Any?>) {
        val p = prefs(c)
        val arr = runCatching { JSONArray(p.getString(KEY_ROUTINES, "[]")) }.getOrDefault(JSONArray())
        arr.put(JSONObject(check))
        p.edit().putString(KEY_ROUTINES, arr.toString()).commit()
    }

    /// 받아 둔 위젯 체크(위젯이 Dart가 반영하기 전에도 체크를 보이게)
    fun keptRoutineChecks(c: Context): List<JSONObject> {
        val arr = runCatching { JSONArray(prefs(c).getString(KEY_ROUTINES, "[]")) }.getOrDefault(JSONArray())
        return (0 until arr.length()).map { arr.getJSONObject(it) }
    }

    fun keepOpen(c: Context, where: String) {
        prefs(c).edit().putString(KEY_OPEN, where).commit()
    }

    /// 받아 둔 것을 넘기고 비운다
    fun takeInbox(c: Context): Map<String, Any?> {
        val p = prefs(c)
        val stop = p.getString(KEY_STOP, null)?.let { runCatching { toMap(JSONObject(it)) }.getOrNull() }
        val routines = keptRoutineChecks(c).map { toMap(it) }
        val open = p.getString(KEY_OPEN, null)
        p.edit().remove(KEY_STOP).remove(KEY_ROUTINES).remove(KEY_OPEN).commit()
        val alive = if (MeasureService.running) loadSpec(c)?.optString("key") else null
        return mapOf("stop" to stop, "aliveKey" to alive, "routineChecks" to routines, "open" to open)
    }

    // ── 내보내기(백업 파일 저장) ──

    /// 저장 위치를 고르는 시스템 창. [fileName]이 기본 파일 이름이다.
    fun createDocumentIntent(fileName: String): Intent =
        Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "application/json"
            putExtra(Intent.EXTRA_TITLE, fileName)
        }

    /// 고른 [uri]에 [text]를 쓴다(있던 내용은 지움). 못 쓰면 예외.
    fun writeDocument(c: Context, uri: Uri, text: String) {
        val out = c.contentResolver.openOutputStream(uri, "wt")
            ?: throw java.io.IOException("openOutputStream returned null")
        out.use { it.write(text.toByteArray(Charsets.UTF_8)) }
    }

    private fun toMap(o: JSONObject): Map<String, Any?> =
        o.keys().asSequence().associateWith { k -> o.get(k).takeIf { it != JSONObject.NULL } }
}
