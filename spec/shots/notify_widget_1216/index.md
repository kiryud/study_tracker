# 알림·홈 위젯 작업 보고 (2026-12-16)

지시서: `spec/notify_widget_1216.md`. 근거 말씀: `spec/decisions.md` 2026-12-16 줄들.

## 지금 상태

| 단계 | 상태 | 커밋 |
|---|---|---|
| 0. 시연용 백업 APK | 끝남 | `023353e` |
| 문서(12/16 결정 반영) | 끝남 | `8cc87bd` |
| analyze 대상에서 플랫폼 폴더 제외 | 끝남 | `433f024` |
| A. 상단바 타이머 | 끝남(실기기 확인 포함) | 이 보고서와 같은 커밋 |
| B. 복습 푸시 알림 | 시작 안 함 | |
| C. 홈 화면 위젯 | 시작 안 함 | |

## A 실기기 확인 (2026-12-16 19:26~19:37)

기기: Galaxy Tab S7+ (SM-T975N), Android 13(API 33), USB 연결. 에뮬레이터 아님.
설치: `flutter install`은 ABI별로 나눠 빌드한 APK(`app-arm64-v8a-release.apk`)를 찾지 못해 실패("app-release.apk does not exist")해서, 같은 APK를 `adb install -r`로 넣었다. `API_HOST`는 넣지 않았다(백업 APK와 같음: 아래 "시연용 백업 APK" 참고).
조작은 `adb shell input`으로 했고, 권한 창의 허용은 사용자가 눌렀다.

| 본 것 | 결과 | 스크린샷·기록 |
|---|---|---|
| 처음 측정을 시작할 때 알림 권한을 묻는다 | 물었고 허용됨(`POST_NOTIFICATIONS: granted=true, USER_SET`) | |
| 측정 시작 → 포그라운드 서비스와 상태 표시줄 아이콘 | 뜸(`MeasureService isForeground=true`, 알림 `category=stopwatch actions=1 vis=PUBLIC`) | `A0_measuring_statusbar_icon.png` |
| 알림 내용(카운트업) | "수학 개념" + 흐르는 시간(01:47) + "종료" 버튼 | `A1_notification_stop_button.png`, `A1b_notification_collapsed.png` |
| 알림을 누르면 타이머 화면 | 리마인더 화면에 있다가 알림을 누르니 트래커 › 스톱워치로 감 | `A2_tap_notification_opens_timer.png` |
| 앱을 백그라운드(홈 화면)에 두고 "종료" | 서비스·알림이 내려가고, 앱을 다시 열면 결과 창 없이 00:00 | `A3_after_stop_no_result_dialog.png` |
| 종료한 기록이 저장됨 | 트래커 › 기록에 12월 16일 19:26~19:29, 3분, 수능 › 28학년도 수능 › 수학 › 개념 학습, 등록 안 됨("등록" 버튼) | `A4_record_saved_in_log.png` |
| 포모도로 알림 | "수학 개념" + "집중" + 남은 시간 카운트다운(04:52) | `A5_pomodoro_focus_countdown.png` |
| 잠금 화면 | 잠긴 상태(`deviceLocked=1`)의 알림 목록에 "수학 개념 04:21 집중". 이 기기는 잠금 화면 알림을 아이콘만 보이게 설정돼 있어 아이콘 줄을 눌러 목록을 폈다 | `A6_lockscreen_notification.png` |
| 정확한 알람 예약 | 집중 끝(시작 + 5분)에 `ELAPSED_WAKEUP` 정확한 알람 하나만 예약됨(Android 13이라 `SCHEDULE_EXACT_ALARM`이 기본 허용 → `setExactAndAllowWhileIdle` 길) | `dumpsys alarm` |
| 화면 끈 상태에서 한 바퀴 끝 진동 | 19:30:42 시작, 화면 끔(19:31:33, `mWakefulness=Dozing`). 19:35:42 집중 끝 알람 → 알림 다시 그림. 19:36:42 한 바퀴 끝 알람 → 진동 0.4초·쉼 0.2초·0.4초, `status: finished`. 사용자가 진동을 느낌("방금 진동 너임?") | `logcat`, `dumpsys vibrator_manager` |

알림 창 스크린샷은 다른 앱의 개인 알림이 같이 찍혀 측정 알림 부분만 잘라 넣었다.

### 지시와 다르게 한 것

- **집중·휴식 1분씩이 아니라 집중 5분 + 휴식 1분으로 봤다.** 설정에서 집중 시간에 1을 넣으면 5로 바뀐다(`AppState.focusMinRange`의 최솟값). 앱 규칙을 바꾸지 않고 5분+1분 한 바퀴(6분)를 기다렸다. 휴식은 1분이 된다.
- 무중단(휴식 끔) 한 바퀴 끝 진동은 실기기에서 따로 보지 않았다(같은 코드 길: 한 바퀴 끝 시각 하나만 예약).
- 앱 엔진이 없는 상태(최근 앱에서 밀어 닫은 뒤)의 종료는 보지 않았다. 본 것은 앱이 백그라운드에 살아 있을 때다.

### 기기에 남긴 것

시험 기록 둘이 게스트 프로필에 남아 있다: 스톱워치 19:26~19:29(3분, 알림의 종료), 포모도로 19:30~19:37(6분, 등록 없이 넘기기). 설정의 집중·휴식 시간은 25분·5분으로 되돌렸다. 처음 안내(플래너)는 건너뛰기를 눌렀다.

## A. 상단바 타이머

### 고친 것과 근거 줄

| 무엇 | 파일 | 근거 |
|---|---|---|
| 측정이 시작되면 포그라운드 서비스와 상태 표시줄 알림을 띄우고 끝나면 내림. 잠금 화면에도 보임(`VISIBILITY_PUBLIC`) | `android/…/MeasureService.kt`, `MeasureNotifier.kt` | 뼈대 (최신):188, 318 |
| 알림 내용은 측정 상태(시작 시각·쌓인 시간·집중/휴식 길이)에서만 계산. 흐르는 시간은 OS 크로노미터가 그림(알림용 타이머 없음) | `lib/feature/platform/measure_notice.dart`, `MeasureNotifier.kt` | 뼈대 (최신):312~315 |
| 알림을 누르면 트래커의 타이머 화면 | `MeasureNotifier.openIntent`, `MainActivity.kt`, `AppStateNotifier.openFromOutside` | 연결 (최신):51 |
| 알림 버튼은 "종료" 하나. 앱 안 모두 멈추기와 같은 함수(`stopActiveTimer`·`stopEntireExam`)를 누른 순간의 시계로 부르고, 결과 창 없이 기록만 저장(`finalizeStopResult(registerToPlanner: false)`) | `MeasureStopReceiver`, `AppStateNotifier.stopFromStatusBar` | 뼈대 (최신):189, 299 · 지시서 A |
| 포모도로 한 바퀴(집중+휴식) 끝마다 진동. 사이클(휴식 켬)·무중단(휴식 끔) 둘 다. 다음 마감 시각 하나만 예약하고 이벤트가 오거나 앱이 값을 다시 보내면 다시 계산 | `MeasureNotifier.schedule`·`onEvent`·`vibrate` | 뼈대 (최신):190, 313 |
| 앱 엔진이 없을 때 생긴 일(종료·눌러서 연 곳)은 받아 두었다가 앱이 상태를 읽을 때 넘김. 측정 알림이 살아 있었으면 '앱이 죽은 측정'으로 처리하지 않고 이어서 잼 | `Bridge.kt`, `platform_bridge.dart`, `platform_bridge_host.dart`, `AppStateNotifier._init` | 뼈대 (최신):318 |
| 알림 권한은 처음 측정을 시작할 때 한 번 묻고, 거부해도 측정은 그대로 | `MainActivity.askNotificationPermissionOnce` | 지시서 A |

### 추가한 패키지

없음(`pubspec.yaml` 그대로). 알림·서비스·알람·진동은 Kotlin으로 직접 짰다. 이유: 측정 시계가 Android `elapsedRealtime`(단조 시계)과 부팅 식별값을 쓰는데, 알림의 크로노미터 기준과 "종료를 누른 순간"을 같은 시계로 읽어야 앱 안 모두 멈추기와 같은 기록이 나온다. 패키지(flutter_local_notifications, flutter_foreground_task 등)는 그 값을 주고받는 길이 없어 어차피 네이티브 코드가 따로 필요했다.

`pubspec.lock`은 Flutter 3.50으로 올리면서 버전만 바뀌었다.

### AndroidManifest에 더한 것

| 항목 | 값 | 왜 |
|---|---|---|
| `uses-permission` | `POST_NOTIFICATIONS` | Android 13+ 알림(실행 중 권한) |
| `uses-permission` | `FOREGROUND_SERVICE` | 포그라운드 서비스 |
| `uses-permission` | `FOREGROUND_SERVICE_SPECIAL_USE` | Android 14+ 타입별 권한 |
| `uses-permission` | `VIBRATE` | 포모도로 한 바퀴 끝 진동 |
| `uses-permission` | `SCHEDULE_EXACT_ALARM` | 마감 시각에 정확히 깨우기 |
| `<service .MeasureService>` | `foregroundServiceType="specialUse"`, `exported="false"` | 측정 알림 서비스 |
| `<property>`(서비스 안) | `android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE` = "User-started study timer (stopwatch/pomodoro) shown in the status bar until the user stops it" | specialUse 설명 |
| `<receiver>` 둘 | `MeasureAlarmReceiver`, `MeasureStopReceiver` (`exported="false"`) | 예약한 시간 이벤트, 알림의 종료 |

### Android 공식 문서 확인 (2026-12-16에 읽음)

**specialUse 포그라운드 서비스(Android 14+)**: 필요한 것이 다 들어 있다.

- 문서: <https://developer.android.com/develop/background-work/services/fgs/service-types> ("Special use"), <https://developer.android.com/about/versions/14/changes/fgs-types-required>
- 문서가 요구하는 것과 지금 코드:
  - 매니페스트 권한 `FOREGROUND_SERVICE` + `FOREGROUND_SERVICE_SPECIAL_USE` → 있음.
  - `<service>`에 `android:foregroundServiceType="specialUse"` → 있음.
  - `<service>` 안에 `<property android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE" android:value="…"/>` → 있음.
  - `startForeground()`에 `FOREGROUND_SERVICE_TYPE_SPECIAL_USE` → `MeasureService.kt:41`(Android 14+에서).
  - 실행 중 전제 조건: 문서에 "None".
- 타입 목록에 타이머용 타입은 없다(camera, connectedDevice, dataSync, health, location, mediaPlayback, mediaProcessing, mediaProjection, microphone, phoneCall, remoteMessaging, shortService, specialUse, systemExempted). `shortService`는 약 3분까지만이라 맞지 않는다. 그래서 specialUse("다른 타입에 들지 않는 정당한 쓰임")를 골랐다.
- Google Play에 올릴 때는 이 값과 쓰임을 Play Console에서 심사한다("These values and corresponding use cases are reviewed when you submit your app in the Google Play Console."). 지금은 스토어에 올리지 않으므로 해당 없음.

**정확한 알람: `SCHEDULE_EXACT_ALARM`을 쓴다(`USE_EXACT_ALARM`은 쓰지 않음)**

- 문서: <https://developer.android.com/develop/background-work/services/alarms/schedule>, <https://developer.android.com/about/versions/14/changes/schedule-exact-alarms>
- `USE_EXACT_ALARM`은 설치 때 자동으로 주어지지만 문서가 드는 대상은 달력·알람 시계 앱이다("Calendar or alarm clock apps need to send calendar reminders, wake-up alarms, or alerts when the app is no longer running."). 공부 타이머가 여기에 드는지 문서에 없어 쓰지 않았다.
- `SCHEDULE_EXACT_ALARM`은 Android 14부터 새로 설치한 앱(타깃 33+)에서 기본이 거부다("will be set to denied by default"). 사용자가 설정 > 앱 > 특별한 앱 액세스 > 알람 및 리마인더에서 켜야 한다.
- 권한이 없을 때: 문서의 "If the exact alarm is set using an OnAlarmListener object, such as with the setExact API, the SCHEDULE_EXACT_ALARM permission isn't required."에 따라 `OnAlarmListener`로 예약한다(`MeasureNotifier.schedule`). 포그라운드 서비스가 프로세스를 살려 두는 동안 동작한다.
- **한계**: 권한이 없는 길(`setExact`)은 기기가 Doze에 들어가면 미뤄질 수 있다(문서: "Alarms don't fire when the device is in Doze mode"). 권한이 있는 길은 `setExactAndAllowWhileIdle`이라 Doze에서도 울린다. 실기기(Android 13)에서는 권한이 기본 허용이라 권한이 있는 길만 봤다. Android 14 이상 기기에서는 설정 > 앱 > 특별한 앱 액세스 > 알람 및 리마인더를 켜야 그 길을 탄다. 앱 안에서 그 설정 화면으로 보내는 안내는 설계에 없어 만들지 않았다. 권한이 없는 길은 실기기에서 보지 못했다.

### 테스트

- 로직 테스트 2번(승인: 지시서 "승인" 줄): `test/logic/tracker/status_bar_stop_test.dart`
  - 위치: 트래커(카운트업 측정 중), `study_tracker/platform` 채널의 'stop' → `PlatformBridgeHost` → `applyPlatformInbox`.
  - 전제: 측정 중, 측정 알림을 띄우라는 호출이 나갔음, 그 측정의 기록 없음, 결과 창 없음.
  - 동작: 네이티브가 보내는 것과 같은 종료 메시지를 채널에 넣음.
  - 안쪽: 측정 상태 비움, 결과 대기 없음, 저장된 기록이 앱 안 모두 멈추기 → 등록 없이 넘기기와 같음.
  - 바깥쪽: 결과 창이 화면에 없음, 측정 알림을 내리라는 호출이 네이티브로 한 번 감.
  - 문서: `spec/tests/logic_tests.md`의 같은 이름 구역(확인해 주실 것 두 가지 포함).
- 그리기 테스트: A에서는 새 화면이 없어 만들지 않았다.

### 검사 결과 (2026-12-16)

| 검사 | 결과 |
|---|---|
| `flutter analyze` | error 0, warning 0, info 279(전부 Flutter 3.50의 deprecated 안내: `material.dart` 276, `GlobalMaterialLocalizations` 1, `onReorder` 2) |
| `flutter test` | 2726 통과, 1 건너뜀(`catalog_shots_test`, CATALOG_SHOTS=1일 때만), 실패 0 |
| `flutter test --platform chrome test/pure` | 202 통과, 6 건너뜀(시드 파일이 필요한 것), 실패 0 |
| `flutter build web` | 통과. 웹에서는 `PlatformBridge.enabled`가 꺼져(`kIsWeb`) 채널을 부르지 않는다 |
| `flutter build apk --release --split-per-abi --target-platform android-arm64` | 통과(34.3MB). Kotlin 컴파일 확인. `API_HOST` 없이 빌드. 기기에 설치하지는 못함 |
| 디스크 | 빌드 앞 26GiB, 뒤 27GiB 남음 |

### 따로 알릴 것: 흐름 기록 F3·F10 (이번 작업 탓 아님)

`flutter test`가 다시 쓰는 `spec/flow_test_1210.jsonl`에서 F3(계획 세우기)이 13단계 "계획이 생기고 ∞ 보기에 보임", F10(실시간이 아닌 기록 추가)이 14단계 "저장"에서 막힌 것으로 적힌다(테스트 자체는 통과로 끝남: 막힌 곳을 적기만 하는 테스트). 커밋된 파일에는 둘 다 막힘 없음으로 적혀 있다. A 변경이 없는 HEAD(`433f024`)를 임시 작업 트리에 꺼내 돌려도 똑같이 막혀서 이번 작업 때문이 아니다. 앱에서 계획·기록 저장이 실제로 안 되는 것인지, Flutter 3.50에서 테스트의 누르기가 빗나가는 것인지는 가르지 않았다. 파일은 커밋된 내용으로 되돌려 두었다.

## 추정 (설계에 없어 스스로 정한 것)

- 알림의 종료로 남는 기록은 앱 안 "등록 없이 넘기기"와 같다(플래너에 등록하지 않음). 근거: 지시서 "기록만 저장".
- 결과 창을 건너뛰므로 대상 없이 잰 측정은 노드 없는 기록으로 남는다.
- 일시정지 중에도 알림은 남고 "일시정지 · (그때 시계)"를 보인다. 알림에 일시정지 버튼은 없다(지시서).
- 시험 측정도 같은 알림을 쓴다(지금 단계 이름과 남은 시간, 단계 끝에 다시 그림). 시험에서는 진동하지 않는다(진동은 포모도로 한 바퀴만, 뼈대 (최신):190).
- 알림 글자 "집중"·"휴식"·"일시정지"·"종료"와 알림 채널 이름 "측정 중"은 코드에 있다(데이터가 아니라 화면 라벨). 노드 이름·시험 이름은 상태에서 읽는다.
- 진동 모양: 0.4초, 0.2초 쉼, 0.4초.
- 정확한 알람 권한은 `SCHEDULE_EXACT_ALARM`(위 문서 확인 참고).
- 알림 색은 프라임 컬러 값(`0xFF50BCDF`)을 Kotlin에 한 번 더 적었다. 테마와 한 곳에서 읽게 하려면 Dart가 넘기는 값에 색을 넣어야 한다.

## 시연용 백업 APK

`frontend/study_tracker/build/demo_backup_1216/app-arm64-v8a-release.apk` (34MB, 커밋 `023353e` 상태, 알림·위젯 없음, 서버 주소는 기본값 `http://localhost:8080`)

이 APK의 `libapp.so`에서 주소 문자열을 꺼내 보면 서버 주소는 `http://localhost:8080`뿐이고 `ts.net` 주소는 없다. `--dart-define=API_HOST=…` 없이 빌드된 것으로 보이며, 이 APK로는 기기에서 서버에 닿지 않는다(로컬 기능은 된다). 서버 연결까지 시연하려면 주소를 넣어 다시 빌드해야 한다.
