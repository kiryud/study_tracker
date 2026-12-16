# 알림·홈 위젯 작업 보고 (2026-12-16)

지시서: `spec/notify_widget_1216.md`. 근거 말씀: `spec/decisions.md` 2026-12-16 줄들.

## 지금 상태

| 단계 | 상태 | 커밋 |
|---|---|---|
| 0. 시연용 백업 APK | 끝남 | `023353e` |
| 문서(12/16 결정 반영) | 끝남 | `8cc87bd` |
| analyze 대상에서 플랫폼 폴더 제외 | 끝남 | `433f024` |
| A. 상단바 타이머 | 끝남(실기기 확인 포함) | `4f3e61f` |
| B. 복습 푸시 알림 | 끝남(실기기 확인 포함) | `57b79c8` |
| C. 홈 화면 위젯 | 끝남(실기기 확인 포함) | `9576e33` |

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

## B. 복습 푸시 알림

### 고친 것과 근거 줄

| 무엇 | 파일 | 근거 |
|---|---|---|
| 설정 > 리마인더에 "간격 복습 알림 시각"(시각 휠, 일일·주간과 같은 줄 모양, 주간 복습 요일 아래 첫 줄) | `lib/ui/pages/settings/settings_pages.dart` | 뼈대 (최신):66, 연결 (최신):330 |
| 앱 상태에 `intervalReviewMinute`. 저장 형식 39 → 40, 예전 자료는 그때 쓰던 일일 복습 알림 시각과 같게 | `lib/models/app_state.dart`, `app_state_migration.dart` | 지시서 B, CLAUDE.md:68 |
| 예약 목록 계산(상태 → 목록): 간격 복습은 예정일의 간격 복습 알림 시각, 일일 복습은 그날(미뤘으면 미룬 날)의 일일 복습 알림 시각, 주간 복습은 주간 복습 요일의 주간 복습 알림 시각. "복습 알림"을 끄면 빈 목록 | `lib/feature/platform/review_notices.dart`, `lib/models/periodic_review.dart`(`comingWeeklyReview`) | 뼈대 (최신):609 |
| 복습 데이터·설정·날짜가 바뀔 때만 목록을 다시 계산해 네이티브로 통째로 보냄 | `lib/ui/widget/common/platform_bridge_host.dart` | 지시서 B |
| 네이티브: 받은 목록을 저장하고 가장 이른 것 하나만 예약, 그 시각에 알림을 띄우고 다음 것을 예약. 같은 목록이면 아무것도 바꾸지 않음(중복 예약 없음). 목록에서 빠진 복습의 떠 있는 알림은 내림. 기기를 다시 켜면 저장한 목록으로 다시 예약 | `android/…/ReviewNotifier.kt` | 뼈대 (최신):313(마감 시각 하나만 예약), 지시서 B |
| 알림을 누르면 리마인더의 복습 구역(그 종류 칩) | `ReviewNotifier.build`, `AppStateNotifier.openFromOutside` | 연결 (최신):52 |
| 알림·위젯을 눌러 들어올 때 설정·알림함 같은 화면이 메인 페이지 위에 떠 있으면 메인 페이지로 돌아감(로그인·나에게 맞추기 화면은 그대로) | `platform_bridge_host.dart`(`_apply`) | 연결 (최신):51~52. 실기기에서 설정 화면에 있을 때 알림을 눌러도 화면이 안 바뀌는 것을 보고 고침 |

루틴 푸시는 만들지 않았다(연결 (최신):53 "나중에 구현").

### 추가한 패키지와 매니페스트

- 패키지: 없음.
- 매니페스트: `RECEIVE_BOOT_COMPLETED` 권한, `ReviewAlarmReceiver`(`exported="false"`), `BootReceiver`(`BOOT_COMPLETED`, `exported="false"`). 정확한 알람·알림 권한은 A에서 넣은 것을 같이 쓴다.
- 알림 채널: "복습 알림"(중요도 기본). 아이콘 `res/drawable/ic_stat_review.xml`.

### 알림 문구 (데이터에서 만듦)

| 종류 | 제목 | 본문 | 예 |
|---|---|---|---|
| 간격 | "간격 복습 n개"(n = 그 예정일의 복습 수) | 그 복습들의 이름을 " · "로 이음 | 간격 복습 2개 / 국어 문학 2021 갈래별 특징 · 미적분 21~25강 개념(예시 데이터의 복습 이름으로 든 예) |
| 일일 | 앱 안 제목과 같음(`periodicReviewTitle`): "n월 n일(요일) 일일 복습" | 아직 체크하지 않은 노드 이름들 | 12월 16일(수) 일일 복습 / 수학 개념 |
| 주간 | "n월 n일 주 주간 복습" | 아직 체크하지 않은 노드 이름들 | 12월 14일 주 주간 복습 / 수학 개념 |

"간격"·"일일"·"주간"·"복습"은 앱의 종류 라벨이고, 수·이름·날짜는 상태에서 읽는다.

### 실기기 확인 (2026-12-16 19:46~19:58, Galaxy Tab S7+, Android 13)

| 본 것 | 결과 | 스크린샷·기록 |
|---|---|---|
| 설정 > 리마인더에 시각 휠 세 줄 | 간격·일일·주간 순서, 같은 모양 | `B0_settings_three_review_times.png` |
| 앱을 켜면 예약 | 오늘 일일 복습(오늘 잰 "수학 개념")이 있어 21:00에 `RTC_WAKEUP` 정확한 알람 하나 | `dumpsys alarm` |
| 일일 복습 알림 시각을 2분 뒤(오후 7:49)로 당김 | 휠을 돌릴 때마다 알람이 그 시각 하나로 바뀜(늘 하나) | `dumpsys alarm` |
| 그 시각에 알림 | 19:49:00에 "12월 16일(수) 일일 복습 / 수학 개념". 다음 알람은 주간 복습(12월 20일 21:00)으로 예약됨 | `B1_review_notification.png` |
| 알림을 누르면 리마인더의 복습 | 설정 화면에 있다가 누르니 리마인더 › 복습 › 일일로 감(위 고침 뒤 19:58 알림으로 확인. 고치기 전 19:49·19:54 알림은 설정 화면에 그대로 남았다) | `B2_tap_review_notification_opens_review.png` |

보지 않은 것: 간격·주간 복습 알림이 실제로 뜨는 것(같은 코드 길, 예약 목록은 테스트로 확인), 기기를 다시 켠 뒤 다시 예약되는 것, 화면을 오래 꺼 둔 뒤(Doze)의 알림.

기기에 남긴 것: 일일 복습 알림 시각은 오후 9:00으로 되돌렸다. 오늘 일일 복습을 체크하지 않으면 오늘 21:00에 알림이 한 번 더 뜬다.

### 테스트

- 로직 테스트 1번(승인: 지시서 "승인" 줄): `test/logic/reminder/review_push_schedule_test.dart`. 종류별 날·시각, 두 번 계산해도 같음, 상관없는 변화에는 다시 보내지 않음, 끄면 빈 목록. 문서: `spec/tests/logic_tests.md`의 같은 이름 구역(확인해 주실 것 세 가지 포함).
- 마이그레이션 테스트 둘(`test/pure/migration_test.dart` "v39 → v40"): 승인받은 세 개에 들지 않는다. CLAUDE.md:68("옮기는 함수와 테스트를 둔다")에 따라 넣었다. 필요 없으면 지운다.
- 그리기 테스트(바로 보고): `test/render/time_wheel/settings_review_time_wheels_test.dart`
  - 근거: 뼈대 (최신):66 "…(시각은 시각 휠)", 지시서 B "시각 휠, 일일·주간과 같은 모양", CLAUDE.md "320/600/840/1280 폭에서 overflow가 없는지", "글자 배율 1.3에서도".
  - 범위: 폭 320·600·840·1280 × 글자 배율 1.0·1.3 = 8가지(높이 900, 예시 데이터, 앱 글꼴).
  - 보는 것: 세 줄이 간격 → 일일 → 주간 순서인가, 세 휠의 크기와 왼쪽·오른쪽 자리가 같은가, 라벨이 한 줄인가, overflow가 없는가.
  - 문서: `spec/tests/render_tests.md` "시각 휠" 구역.
- 알림·위젯을 눌렀을 때 메인 페이지로 돌아가는 고침은 테스트가 없다(실기기로만 확인). 로직 테스트가 필요하면 따로 제안한다.

### 검사 결과 (B 커밋 시점)

| 검사 | 결과 |
|---|---|
| `flutter analyze` | 오류·경고 0 (안내 280개는 전부터 있던 것) |
| `flutter test` | 통과 2737, 건너뜀 1, 실패 0 |
| `flutter test --platform chrome test/pure` | 통과 204, 건너뜀 6(시드 파일이 필요한 것), 실패 0 |
| `flutter build web` | 성공 |
| `flutter build apk --release`(arm64) | 성공, 34.3MB, 실기기에 설치 |
| 디스크 여유 | 빌드 전후 26GiB |

## C. 홈 화면 위젯 (Android)

### 만든 것과 근거 줄

| 무엇 | 파일 | 근거 |
|---|---|---|
| 위젯 네 개: 오늘의 복습 1×1·2×1, 오늘의 루틴 1×1·2×1. 오늘의 계획은 만들지 않음 | `android/…/HomeWidgets.kt`, `res/xml/widget_*.xml`, `res/layout/widget_*.xml` | 뼈대 (최신):184~185 |
| 위젯 내용은 앱 상태에서만 계산: 오늘부터 7일 치, 하루마다 그날의 순간 범위(하루 시작 시각 기준)와 그날 복습·루틴. 복습은 대시보드 "오늘의 복습"과 같은 규칙(그날이 예정일인 진행 중 간격 복습), 루틴은 그날 하는 루틴 | `lib/feature/platform/home_widgets.dart` | 뼈대 (최신):183, 지시서 C |
| 복습·루틴·날짜·하루 시작 시각이 바뀔 때만 위젯 내용을 다시 보냄 | `lib/ui/widget/common/platform_bridge_host.dart` | 지시서 C "앱에서 복습·루틴이 바뀌면 위젯을 갱신" |
| 어느 페이지 위젯인지: 머리에 리마인더 아이콘(프라임 컬러) + 위젯 이름, 2×1은 오른쪽에 "리마인더" 글자도. 틀은 대시보드 위젯 카드와 같음(바탕 + 선, 둥근 모서리 18, 그림자 없음) | `res/layout/widget_home.xml`, `res/drawable/widget_bg.xml` | 연결 (최신):54 |
| 루틴 줄(체크 + 이름)을 누르면 그 자리에서 체크를 바꿔 그리고, 앱의 루틴 체크와 같은 함수(`toggleRoutine`, 누른 순간이 든 날)로 저장. 앱이 꺼져 있으면 네이티브가 받아 두었다가 앱이 상태를 읽을 때 넘김. 앱이 그 체크를 반영하기 전에 보낸 내용이 와도 받아 둔 체크를 다시 얹어 덮어쓰지 않음 | `WidgetCheckReceiver`, `HomeWidgets.set`·`check`, `AppStateNotifier.applyPlatformInbox` | 연결 (최신):54, 203, 지시서 C |
| 줄이 아닌 곳을 누르면 리마인더: 복습 위젯 → 복습 구역, 루틴 위젯 → 루틴 구역 | `HomeWidgets.layout`, `AppStateNotifier.openFromOutside` | 연결 (최신):202~203 |
| 하루 시작 시각이 지나면 다음 날 것으로 다시 그림(그날이 끝나는 순간에 알람 하나, 기기를 깨우지는 않음). 기기를 다시 켜도 다시 그림 | `HomeWidgets.scheduleDayEnd`, `WidgetDayReceiver`, `BootReceiver` | 지시서 C "하루 시작 시각이 지나면 '오늘'이 바뀐다" |
| 글자는 모두 한 줄 + 말줄임. 줄 수는 위젯 높이에 온전히 들어가는 만큼(머리·줄 높이는 글자 배율을 따르는 sp). 2×1은 두 칸으로 나눠 줄을 두 배로 보임 | `HomeWidgets.rowsThatFit`, `res/values/widget.xml` | 지시서 C, CLAUDE.md 한 줄 규칙 |
| 빈 상태: 복습이 없으면 "오늘 복습이 없어요"(대시보드 위젯과 같은 문구), 루틴이 없으면 머리만 | `HomeWidgets.reviewRows`·`routineRows` | 지시서 C "빈 상태도 깨지지 않는다" |

### 추가한 패키지와 매니페스트

- 패키지: 없음(Kotlin `AppWidgetProvider` + `RemoteViews`).
- 매니페스트: 위젯 수신기 넷(`ReviewWidget1`·`ReviewWidget2`·`RoutineWidget1`·`RoutineWidget2`, `APPWIDGET_UPDATE`, `exported="false"`), `WidgetCheckReceiver`, `WidgetDayReceiver`(둘 다 `exported="false"`). 새 권한 없음.
- 리소스: `res/values/widget.xml`·`res/values-night/widget.xml`(색은 앱 테마 값, 치수, 문구), `res/drawable/widget_bg.xml`·`ic_widget_reminder.xml`·`widget_dot.xml`·`widget_check_on.xml`·`widget_check_off.xml`.

### 위젯 문구

위젯 이름 "오늘의 복습"·"오늘의 루틴"(대시보드 위젯 이름과 같음), 페이지 이름 "리마인더", 빈 상태 "오늘 복습이 없어요", 복습 줄 끝 "n회"(대시보드 위젯과 같음). 나머지(복습·루틴 이름, 회차, 색)는 상태에서 온다.

### 실기기 확인 (2026-12-16 20:07~20:11, Galaxy Tab S7+, Android 13, 어두운 테마)

| 본 것 | 결과 | 스크린샷·기록 |
|---|---|---|
| 위젯 고르기 화면 | study_tracker 아래에 오늘의 루틴 1×1·2×1, 오늘의 복습 1×1·2×1 넷 | `C0_widget_picker_four.png` |
| 홈 화면에 넷을 올림 | 루틴: 오늘 루틴 넷 가운데 1×1은 셋, 2×1은 넷 모두. 복습: 오늘이 예정일인 간격 복습이 없어 "오늘 복습이 없어요" | `C1_widgets_four_routine_checked.png` |
| 앱이 켜져 있을 때 1×1 루틴 위젯에서 "물 2L" 체크 | 두 루틴 위젯 모두 바로 체크 표시 + 취소선 | `C1_widgets_four_routine_checked.png` |
| 루틴 위젯의 줄이 아닌 곳을 누름 | 리마인더 › 루틴으로 열리고 "물 2L"이 체크돼 있음(오늘 1/4) | `C2_tap_routine_widget_opens_routine.png` |
| 앱에서 "스트레칭 10분" 체크 후 홈으로 | 위젯 둘에 체크가 반영됨 | `C3_checked_while_app_dead.png`의 둘째 줄 |
| 앱 프로세스를 죽인 뒤(`am kill`) 2×1 위젯에서 "등교 준비물 챙기기" 체크 | 위젯에 바로 체크 표시 | `C3_checked_while_app_dead.png` |
| 그 상태에서 복습 위젯을 눌러 앱을 새로 띄움 | 리마인더 › 복습으로 열림 | `C4_tap_review_widget_cold_start_opens_review.png` |
| 앱의 루틴 구역 | 앱이 꺼진 동안 한 체크까지 셋 모두 체크(오늘 3/4) | `C5_app_keeps_widget_checks.png` |
| 다시 홈으로 | 앱이 다시 보낸 내용으로도 위젯 체크 셋이 그대로 | `C6_widgets_after_app_restart.png` |
| 날 바뀜 예약 | `RTC` 알람 하나가 2026-12-17 04:00(하루 시작 시각)에 걸림 | `dumpsys alarm` |

홈 화면 전체 스크린샷에는 쓰시는 배경·다른 위젯이 들어가 위젯 부분만 잘라 넣었다.

보지 않은 것: 하루 시작 시각(04:00)이 실제로 지난 뒤 위젯이 다음 날 것으로 바뀌는 것(알람이 걸린 것까지만 확인), 밝은 테마, 세로 화면, 폰 크기 1×1 칸(태블릿 칸은 폰보다 커서 세 줄이 들어갔다), 글자 배율 1.3, 수량 루틴("영단어") 체크.

기기에 남긴 것: 홈 화면 둘째 페이지에 위젯 넷(첫 페이지 배치는 건드리지 않음). 오늘 루틴 셋("물 2L", "스트레칭 10분", "등교 준비물 챙기기")이 체크된 상태.

### 위젯 모서리와 런처 애니메이션 (2026-12-16 20:37, 고친 뒤)

지시: 앱 → 위젯으로 줄어들 때는 더 둥글다가 끝나면 덜 둥글어짐. 고친 것은 위 "추정"의 모서리 줄.

| 본 것 | 결과 | 스크린샷 |
|---|---|---|
| 위젯을 눌러 앱을 열고 뒤로 가기(화면 녹화에서 프레임을 뽑음) | 앱 화면이 위젯 내용으로 바뀌며 위젯 자리로 줄어든다 | `C7_back_animation_mid.png` |
| 애니메이션이 거의 끝난 프레임 | 줄어드는 위젯(왼쪽)의 모서리가 옆 위젯보다 여전히 더 둥글다 | `C8_back_animation_near_end.png` |
| 끝난 뒤 | 옆 위젯과 같은 모서리로 돌아온다 | `C9_back_animation_done.png` |

즉 시스템 반지름으로 바꾼 뒤에도 끝에서 모서리가 바뀌는 것은 남아 있다. 이 태블릿의 시스템 값은 16dp라 고치기 전(18dp)과 눈에 띄는 차이가 없고, 삼성 런처가 애니메이션에 쓰는 반지름은 그보다 크다. 그 값이 무엇인지는 확인하지 못했다.

### 테스트

- 로직 테스트 3번(명시 승인): `test/logic/reminder/widget_routine_check_test.dart`. 앱이 켜져 있을 때의 위젯 체크와 꺼져 있을 때 받아 둔 체크가 모두 그날 체크로 저장되고, 리마인더 루틴 화면과 위젯 내용에 보이고, 앱을 다시 켜도 남는지. 문서: `spec/tests/logic_tests.md`의 같은 이름 구역(확인해 주실 것 두 가지 포함).
- 위젯 그림은 Flutter가 아니라 안드로이드 `RemoteViews`가 그려서 위젯 테스트(overflow 검사)가 닿지 않는다. 그리기 테스트는 만들지 않았고 실기기 스크린샷으로만 확인했다.

### 검사 결과 (C 커밋 시점)

| 검사 | 결과 |
|---|---|
| `flutter analyze` | 오류·경고 0 (안내 281개: 전부터 있던 280개 + 새 테스트 파일의 `material.dart` 안내 1개, 다른 테스트 파일과 같은 것) |
| `flutter test` | 통과 2738, 건너뜀 1, 실패 0 |
| `flutter test --platform chrome test/pure` | 통과 204, 건너뜀 6(시드 파일이 필요한 것), 실패 0 |
| `flutter build web` | 성공(위젯·알림 다리는 Android에서만 켜짐) |
| `flutter build apk --release`(arm64) | 성공, 34.3MB, 실기기에 설치. 파일: `frontend/study_tracker/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`(A·B·C 모두 든 것, 서버 주소는 기본값) |
| 디스크 여유 | 빌드 전후 26GiB |

## 추정 (설계에 없어 스스로 정한 것)

- 알림의 종료로 남는 기록은 앱 안 "등록 없이 넘기기"와 같다(플래너에 등록하지 않음). 근거: 지시서 "기록만 저장".
- 결과 창을 건너뛰므로 대상 없이 잰 측정은 노드 없는 기록으로 남는다.
- 일시정지 중에도 알림은 남고 "일시정지 · (그때 시계)"를 보인다. 알림에 일시정지 버튼은 없다(지시서).
- 시험 측정도 같은 알림을 쓴다(지금 단계 이름과 남은 시간, 단계 끝에 다시 그림). 시험에서는 진동하지 않는다(진동은 포모도로 한 바퀴만, 뼈대 (최신):190).
- 알림 글자 "집중"·"휴식"·"일시정지"·"종료"와 알림 채널 이름 "측정 중"은 코드에 있다(데이터가 아니라 화면 라벨). 노드 이름·시험 이름은 상태에서 읽는다.
- 진동 모양: 0.4초, 0.2초 쉼, 0.4초.
- 정확한 알람 권한은 `SCHEDULE_EXACT_ALARM`(위 문서 확인 참고).
- (B) 간격 복습 알림 시각의 기본값은 일일 복습 알림 시각과 같다(새 설치는 21:00, 예전 자료는 그때 쓰던 일일 복습 알림 시각). 지시서 B가 "추정"으로 적으라고 한 것.
- (B) 일일·주간 복습 알림은 그날·그 주에 측정·기록한 노드가 있어 복습이 생겼을 때만 예약한다. 앱 안 알림함(`alarmedDailyReviews`)과 같은 규칙이다. 지시서의 "매일 일일 복습 알림 시각"을 글자 그대로 하면 공부한 것이 없는 날에도 알려야 하는데, 그날은 복습할 것이 없어 알리지 않게 했다.
- (B) 간격 복습은 같은 예정일 것을 알림 한 장으로 묶는다.
- (B) 놓친(예정일이 지난) 복습과 알림 시각이 이미 지난 복습은 알리지 않는다. 기기가 꺼져 있던 동안 지난 알림도 건너뛴다.
- (B) 끝낸 복습(목록에서 빠진 것)의 알림이 아직 떠 있으면 내린다.
- (B) 알림 권한은 A대로 처음 측정을 시작할 때만 묻는다. 측정을 한 번도 시작하지 않은 기기(Android 13+)에서는 복습 알림이 예약돼도 보이지 않는다. 복습 알림을 위해 언제 권한을 물을지는 지시서에 없어 더하지 않았다.
- (B) 정확한 알람 권한이 없으면(Android 14+ 기본) `setAndAllowWhileIdle`로 예약해 몇 분 늦을 수 있다.
- (B) 알림 문구의 꼴(위 표).
- (C) 위젯에 며칠 치(7일)를 미리 보내 둔다. 앱을 7일 넘게 열지 않으면 위젯은 머리만 보인다(앱을 열면 다시 채움). 7이라는 수는 스스로 정했다.
- (C) "오늘의 복습" 위젯은 대시보드 위젯과 같이 오늘이 예정일인 간격 복습만 보인다. 놓친(미룬) 복습과 일일·주간 복습은 보이지 않는다. 지금 기기에는 진행 중 복습 셋이 모두 예정일이 지난 것이라 위젯은 "오늘 복습이 없어요"로 보인다.
- (C) 1×1과 2×1을 위젯 고르기 화면에 따로 넷으로 냈고, 올린 뒤 크기 바꾸기는 막았다(`resizeMode="none"`).
- (C) 줄이 넘치면 앱 순서대로 앞에서부터 들어가는 만큼만 보인다(스크롤 없음). 안 한 루틴을 앞으로 올리지 않았다.
- (C) 위젯의 밝은·어두운 색은 앱의 테마 설정이 아니라 기기의 어두운 모드를 따른다.
- (C) 위젯 모서리는 시스템 반지름(대시보드 카드와 다름): Android 12+에서 바깥 모서리는 `@android:dimen/system_app_widget_background_radius`(이 태블릿에서 16dp), 맨 바깥 요소 id는 `@android:id/background`. Android 12 미만은 대시보드 카드와 같은 18dp 그대로. 안쪽 카드·칩은 위젯에 없어 `system_app_widget_inner_radius`(이 태블릿에서 8dp)를 쓴 곳은 없다. 근거: https://developer.android.com/about/versions/12/features/widgets (2026-12-16 사용자 지시)
- (C) 페이지 표시의 꼴: 1×1은 리마인더 아이콘만, 2×1은 아이콘 + "리마인더" 글자.
- (C) 복습 위젯을 누르면 복습 구역으로만 가고 종류 칩(간격·일일·주간)은 바꾸지 않는다.
- (C) 수량 루틴을 위젯에서 체크하면 앱의 체크박스와 같이 그날 수량이 목표로 찬다.
- (C) 위젯 글꼴은 기기 글꼴이다(RemoteViews는 앱 글꼴을 쓸 수 없다).
- 알림 색은 프라임 컬러 값(`0xFF50BCDF`)을 Kotlin에 한 번 더 적었다. 테마와 한 곳에서 읽게 하려면 Dart가 넘기는 값에 색을 넣어야 한다.

## 시연 빌드 (2026-12-16 밤, `build/demo_1217`)

### 서버를 밖으로 열기
- 맥미니(`jeong-macmini`)에 Tailscale Standalone판 1.106.6. 서버는 `caffeinate -i ./bin/study-tracker-server-darwin-arm64`(127.0.0.1:8080), 로그 `backend/logs/server.log`(git 무시, 커밋 `be9f131`).
- `tailscale funnel --bg 8080` → `https://jeong-macmini.tail267c36.ts.net` (Funnel on, `/` → `http://127.0.0.1:8080`). 밖에서 열리는 것은 사용자가 폰 LTE로 health를 확인했다.
- 맥미니에서 그 주소로: signup 201, 같은 아이디 409, 틀린 비번 login 401, login 200, 올리기 전 download 404, upload 200(`revision 1`), 토큰 없는 upload 401, download 200. 테스트 계정 `curltest_1216204655`이 서버에 남아 있다.
- 8080을 잡고 있던 다른 프로젝트의 발표용 스크립트(`~/project_repo/mix_idea-demo/demo.sh`)는 사용자 말("걔 꺼야하는데")에 따라 `bash demo.sh stop`으로 껐다.

### APK
- `frontend/study_tracker/build/demo_1217/app-arm64-v8a-release.apk` (34.3MB, 커밋 `82d338a` 상태: A·B·C + 아래 두 고침). `--dart-define=API_HOST=https://jeong-macmini.tail267c36.ts.net`로 빌드했고, APK 안 문자열에 그 주소의 login·signup·sync 네 경로가 들어 있다.
- 태블릿에는 `adb install -r`로 덮어 설치했다(처음 설치 시각 19:26 그대로, 데이터·홈 화면 위젯 유지). 가입은 하지 않았다.

### 가입·로그인 실패 처리 (커밋 `1db2bc4`)
근거: `spec/decisions.md:156`(2026-12-16 [말씀] 로그인), 설계 근거 (최신):502.
- 예전: 가입·로그인 요청이 2초 안에 답이 없거나 오류가 나거나 200·201·401·409가 아닌 응답이면, 비밀번호가 틀려도 기기에서 토큰 없는 계정을 만들어 들여보내고 게스트 데이터를 그 계정 DB로 복사했다(첫 커밋 `8eee0e2`부터 있던 동작, 정한 설계 줄 없음).
- 지금: 그런 때는 실패로 돌려주고 스낵바 "서버에 연결하지 못했어요. 잠시 후 다시 시도해 주세요." 프로필은 게스트 그대로, 게스트 데이터도 그대로. 기다리는 시간은 10초.
- 그대로 둔 것: 이미 기기에 있는 토큰 없는 계정으로 앱이 열리는 것, 그 계정의 동기화가 "로그인이 필요해요. 다시 로그인해 주세요."로 실패하는 것(`spec/server_link_1214.md:14`, `:19`), 소셜 로그인 아이콘(지금도 서버 없이 기기에서 계정을 만든다. 지시 범위가 가입·로그인이라 건드리지 않았다).
- 테스트: `test/logic/account_sync/auth_server_unreachable_test.dart`(승인: 위 말씀의 테스트 "그래"). 로그인·가입 × 시간 초과·500 = 4번. 문서 `spec/tests/logic_tests.md`의 같은 이름 구역(확인해 주실 것 세 가지, 테스트 도우미의 가짜 서버를 바꾼 이유 포함).
- 검사: `flutter analyze` 오류·경고 0(안내 282개: 전부터 있던 것 + 새 테스트 파일의 `material.dart` 안내), `flutter test` 통과 2742·건너뜀 1·실패 0, 크롬 `test/pure` 통과 204·건너뜀 6, `flutter build web` 성공. 디스크 여유 빌드 전후 27GiB.

### 실기기에서 찾은 것: release 빌드에 인터넷 권한이 없었다 (커밋 `82d338a`)
- 위 고침을 넣은 APK로 틀린 비밀번호 로그인을 해 보니, 스낵바 "서버에 연결하지 못했어요…"가 바로 뜨고 `server.log`에는 login 요청이 찍히지 않았다(`D2_no_internet_permission_fails_at_once.png`).
- 원인: `android.permission.INTERNET`이 debug·profile 매니페스트에만 있고 main에는 없었다. 설치된 앱의 권한 목록에도 없었다. 즉 그때까지의 release APK(백업 APK, 처음 만든 demo_1217 포함)는 서버에 닿을 수 없었고, 예전 코드에서는 그것이 조용히 오프라인 계정으로 넘어가 드러나지 않았다.
- 고침: main 매니페스트에 그 권한 한 줄(근거: 뼈대 설계 (최신):697, `spec/server_link_1214.md`). 이 줄은 지시에 없던 것으로, 7번 확인이 막혀서 넣었다.

### 태블릿 확인 (21:04~21:06, 인터넷 권한을 넣은 APK)

| 본 것 | 결과 | 스크린샷·기록 |
|---|---|---|
| 태블릿 브라우저로 health(데우기) | `{"status":"ok"}`, `server.log`에 `GET /api/v1/health → 200` | `D0_tablet_browser_health.png` |
| 앱 프로필(로그인 전) | 게스트 | `D1_profile_guest_before.png` |
| 로그인 화면에서 테스트 아이디 + 틀린 비밀번호 1번 | 스낵바 "아이디 또는 비밀번호가 일치하지 않아요." | `D3_wrong_password_snackbar.png` |
| 서버 로그 | `2026/12/16 21:06:26 POST /api/v1/auth/login → 401 (79ms)` | `backend/logs/server.log` |
| 뒤로 가기 → 프로필 | 게스트 그대로 | `D4_profile_still_guest.png` |
| 뒤로 가기 → 대시보드 | 오늘 공부 시간·옮길 측정 기록·루틴 체크 등 그대로 | `D5_dashboard_data_unchanged.png` |

보지 않은 것: 태블릿에서 서버가 실제로 답하지 않을 때(10초 기다린 뒤 실패)의 화면(테스트로만 확인), 가입, 올바른 비밀번호 로그인, 동기화.

기기에 남긴 것: 크롬에 health 탭 하나(두 번 열었지만 같은 주소), 앱은 대시보드(게스트). 브라우저 스크린샷은 다른 탭 제목이 보여 주소 줄과 본문만 잘라 넣었다.

## I/O 중 버튼 잠금 (2026-12-16 밤)

근거: `spec/decisions.md:157` (2026-12-16 [말씀] 버튼), `CLAUDE.md` "I/O…를 기다리는 동작을 시작한 버튼과 그 화면의 다른 실행 버튼은 끝날 때까지 잠근다."

### 목록: I/O를 기다리는 버튼

찾은 방법: `lib/ui`에서 `await`(창 띄우기·애니메이션 제외)·`.then(`·플랫폼 채널 호출을 모두 훑고, 앱 상태 관리자의 `Future` 함수(가입·로그인·소셜·게스트·로그아웃·맞추기 저장·초기화·올리기·내려받기·내보내기·가져오기)를 부르는 곳을 모두 찾았다. 줄 번호는 고친 뒤 기준이다.

| 화면 | 버튼 | 기다리는 I/O | 처리 함수 | 고치기 전 | 지금 |
|---|---|---|---|---|---|
| 로그인 | 로그인 | 서버 login + 프로필 DB 교체 | `auth_pages.dart:33` | 이 버튼만 잠김 | 잠김 |
| 로그인 | G·A·K(소셜) | 프로필 DB 교체 | `auth_pages.dart:47` | 안 잠김 | 잠김 |
| 로그인 | 게스트로 시작하기 | 프로필 DB 저장·교체 | `auth_pages.dart:54` | 안 잠김 | 잠김 |
| 회원가입 | 가입하고 시작하기 | 서버 signup + 프로필 DB 교체 | `auth_pages.dart:261` | 안 잠김 | 잠김 |
| 나에게 맞추기 | 대시보드로(마지막 단계) | 프로필 DB 저장 | `onboarding_page.dart:246` | 안 잠김 | 잠김 |
| 프로필 | 데이터 초기화(확인 창 "지우기" 뒤) | 프로필 DB 지우기·저장 | `settings_pages.dart:1027` | 안 잠김 | 잠김 |
| 프로필 | 로그아웃 | 프로필 DB 저장·교체 | `settings_pages.dart:1074` | 안 잠김 | 잠김 |
| 동기화 | 올리기 | 서버 upload + DB 저장 | `settings_pages.dart:1104` | 잠김(올리기·내려받기·가져오기만) | 잠김 |
| 동기화 | 내려받기 | 서버 download + DB 교체 | `settings_pages.dart:1112` | 잠김(올리기·내려받기·가져오기만) | 잠김 |
| 동기화 | 충돌 창의 "서버 것 쓰기"·"이 기기 것 쓰기" | 서버 강제 upload·download | `settings_pages.dart` `_show` (올리기·내려받기의 잠금 안에서 돈다) | 잠김(위와 같음) | 잠김 |
| 동기화 | 내보내기 | DB 읽기 + 파일 쓰기 | `settings_pages.dart:1120` | 안 잠김 | 잠김 |
| 동기화 | 가져오기 | 파일 고르기·읽기 + DB 교체 | `settings_pages.dart:1170` | 올리기·내려받기 중에만 비활성, 자기 I/O 중엔 안 잠김 | 잠김 |

"프로필 전환"이라는 버튼은 따로 없다. 프로필이 바뀌는 길은 위의 로그인·소셜·게스트·가입·로그아웃이다.

I/O를 기다리지 않아 목록에 넣지 않은 것: 아이디·비밀번호 찾기의 "보내기"(서버 요청 없이 스낵바만 띄우고 닫는다), 그 밖의 모든 저장 버튼(상태를 바꾸고 DB 저장은 뒤에서 돌며 버튼이 기다리지 않는다), 알림 탭·위젯 체크 처리(버튼이 아니라 앱이 켜질 때 도는 수신 처리).

### 고친 것
- 공통 패턴 하나: `lib/ui/widget/common/io_lock.dart`의 `IoLock`(State에 섞는다). I/O 처리 함수는 `runLocked`로 감싸고, 그 화면의 버튼은 `unlessBusy(동작)`으로 단다. 잠긴 동안 버튼은 비활성이고 다시 불려도 아무 일도 하지 않으며, 예외로 끝나도 풀린다.
- 잠긴 동안 같이 잠기는 것(화면별 전부):
  - 로그인: 로그인, 회원가입, 아이디·비밀번호 찾기, G·A·K, 게스트로 시작하기
  - 회원가입: 뒤로, 가입하고 시작하기
  - 나에게 맞추기: 이전, 대시보드로 + 본문(칩·입력)은 통째로 누르지 못하게(`AbsorbPointer`)
  - 프로필: 뒤로, 로그인/동기화, 나에게 맞추기, 동기부여 문구, 설정, 데이터 초기화, 로그아웃
  - 동기화: 뒤로, 올리기, 내려받기, 내보내기, 가져오기
- 로직은 바꾸지 않았다. 처리 함수의 본문·순서·문구는 그대로이고 잠금으로 감싸기만 했다. 프로필 화면은 잠금 상태를 가지려고 `ConsumerWidget`에서 `ConsumerStatefulWidget`으로 바꿨다.

### 하지 않은 것 (판단 필요)
- 기기의 뒤로 가기(안드로이드 시스템 뒤로, 제스처)는 I/O 중에도 듣는다. 막으려면 화면에 뒤로 가기 차단을 넣어야 하는데 화면을 떠나는 동작이 바뀌는 것이라 넣지 않았다.
- 입력칸(아이디·비밀번호 등)은 I/O 중에도 고칠 수 있다. 버튼이 아니라 두었다.
- 셸의 내비게이션(레일·하단 내비)은 위 화면들이 셸 밖 전체 화면이라 보이지 않는다.

### 그리기 테스트
`test/render/io_lock/io_lock_buttons_test.dart`. 문서: `spec/tests/render_tests.md` "I/O 중 버튼 잠금". 화면 × 누르는 버튼 14가지 × 폭 320·600·840·1280 × 글자 배율 1.0·1.3 = 112번 + 경우 수 확인 1번, 모두 통과. 잠금을 끈 채로 돌리면 실패하는 것도 확인했다.

## 시연용 백업 APK

`frontend/study_tracker/build/demo_backup_1216/app-arm64-v8a-release.apk` (34MB, 커밋 `023353e` 상태, 알림·위젯 없음, 서버 주소는 기본값 `http://localhost:8080`)

이 APK의 `libapp.so`에서 주소 문자열을 꺼내 보면 서버 주소는 `http://localhost:8080`뿐이고 `ts.net` 주소는 없다. `--dart-define=API_HOST=…` 없이 빌드된 것으로 보이며, 이 APK로는 기기에서 서버에 닿지 않는다(로컬 기능은 된다). 서버 연결까지 시연하려면 주소를 넣어 다시 빌드해야 한다.

## 소셜 아이콘 (2026-12-16)
로그인 화면의 G·A·K를 회색으로 두고, 누르면 계정을 만들지 않고 스낵바 "지금은 지원하지 않아요."만 띄운다(커밋 `bf7ce52`, 근거: `spec/decisions.md` 끝 줄 2026-12-16 로그인). 태블릿에서 G를 한 번 눌러 확인: `social_unsupported_tablet.png`(스낵바가 뜨고, 뒤로 가면 프로필은 게스트 그대로).

## 안드로이드 내보내기 (2026-12-16)

- 원인: `file_selector_android`에 저장 위치 창(`getSaveLocation`)이 없어 안드로이드에서는 항상 "파일을 저장하지 못했어요."였다.
- 고친 것: 안드로이드만 플랫폼 채널 `saveDocument`(MainActivity → `Bridge.createDocumentIntent`·`Bridge.writeDocument`, `ACTION_CREATE_DOCUMENT` · application/json)로 저장한다. 다른 플랫폼은 그대로다. 저장 위치 창을 취소하면 안드로이드에서는 스낵바가 없다.
- 태블릿 확인: 내보내기 → Download에 `guest_2026-12-16.json` 저장(`export_android_saved_tablet.png`) → 그 파일을 가져오기 → 다시 내보낸 파일과 비교해 `collections`가 같음(다른 것은 `exportedAt`뿐). 취소했을 때 스낵바 없음.
- 시연 데이터: 동기부여 문구 띠가 대시보드 맨 위에 보임(`motivation_band_tablet.png`).
