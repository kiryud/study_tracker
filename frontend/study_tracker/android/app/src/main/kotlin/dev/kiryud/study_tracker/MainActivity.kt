package dev.kiryud.study_tracker

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        /// 알림·위젯을 눌러 앱을 열 때 갈 곳(Dart의 openFromOutside)
        const val EXTRA_OPEN = "st_open"
        private const val REQ_NOTIF = 7
        private const val REQ_SAVE_DOCUMENT = 8
    }

    /// 저장 위치 창이 떠 있는 동안의 내보내기 요청(쓸 글자, Dart에 돌려줄 결과)
    private var pendingSave: Pair<String, MethodChannel.Result>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        // 측정 시계: 단조 시계(기기가 잠든 시간 포함)와 부팅 식별값
        MethodChannel(messenger, "study_tracker/clock")
            .setMethodCallHandler { call, result ->
                if (call.method != "read") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                result.success(ClockRead.stamp(this))
            }
        // 앱 바깥(측정 알림·홈 화면 위젯)
        val platform = MethodChannel(messenger, "study_tracker/platform")
        platform.setMethodCallHandler { call, result ->
            when (call.method) {
                "measureShow" -> {
                    Bridge.saveSpec(this, call.argument<String>("spec"))
                    askNotificationPermissionOnce()
                    MeasureService.show(this)
                    result.success(null)
                }
                "measureHide" -> {
                    MeasureNotifier.hide(this)
                    result.success(null)
                }
                "reviewSet" -> {
                    ReviewNotifier.set(this, call.argument<String>("list") ?: "[]")
                    result.success(null)
                }
                "widgetsUpdate" -> {
                    HomeWidgets.set(this, call.argument<String>("payload") ?: "{}")
                    result.success(null)
                }
                "takeInbox" -> result.success(Bridge.takeInbox(this))
                "saveDocument" -> saveDocument(
                    call.argument<String>("name") ?: "",
                    call.argument<String>("text") ?: "",
                    result,
                )
                else -> result.notImplemented()
            }
        }
        Bridge.channel = platform
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        Bridge.channel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // 앱이 꺼져 있을 때 눌러서 열었으면 Dart가 상태를 읽을 때 가져간다
        if (savedInstanceState == null) intent?.getStringExtra(EXTRA_OPEN)?.let { Bridge.keepOpen(this, it) }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val where = intent.getStringExtra(EXTRA_OPEN) ?: return
        Bridge.deliver(this, "open", mapOf("where" to where)) { Bridge.keepOpen(it, where) }
    }

    /// 내보내기: 저장 위치 창을 띄운다. 결과는 [onActivityResult]에서 돌려준다
    /// (true 저장함, false 사용자가 취소, error 못 씀).
    private fun saveDocument(name: String, text: String, result: MethodChannel.Result) {
        if (pendingSave != null) {
            result.error("busy", "save already in progress", null)
            return
        }
        pendingSave = text to result
        try {
            startActivityForResult(Bridge.createDocumentIntent(name), REQ_SAVE_DOCUMENT)
        } catch (e: Exception) {
            pendingSave = null
            result.error("no_picker", e.message, null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQ_SAVE_DOCUMENT) return
        val (text, result) = pendingSave ?: return
        pendingSave = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(false)
            return
        }
        val app = applicationContext
        Thread {
            val failure = runCatching { Bridge.writeDocument(app, uri, text) }.exceptionOrNull()
            runOnUiThread {
                if (failure == null) result.success(true) else result.error("write_failed", failure.message, null)
            }
        }.start()
    }

    /// 알림 권한(Android 13+)은 처음 측정을 시작할 때 한 번 묻는다. 거부해도
    /// 측정은 그대로 된다(알림만 안 보임).
    private fun askNotificationPermissionOnce() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED) return
        val p = Bridge.prefs(this)
        if (p.getBoolean(Bridge.KEY_NOTIF_ASKED, false)) return
        p.edit().putBoolean(Bridge.KEY_NOTIF_ASKED, true).apply()
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQ_NOTIF)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        // 허락하면 이미 떠 있는 측정 알림을 다시 그려 상태 표시줄에 보이게
        if (requestCode == REQ_NOTIF && MeasureService.running) MeasureNotifier.refresh(this)
    }
}
