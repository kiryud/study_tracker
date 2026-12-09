# 코드 품질 전체 점검

조사 기록(결정 아님), 2026-12-10

- 대상: `frontend/study_tracker`의 `lib/`(커밋 2e2880f)와 `test/`. 고친 코드는 없다.
- 방법: 파일·함수 크기 세기, 정규식 검색으로 지표 세기, 저장·상태·시계 쪽 코드 읽기. 전체 43,577줄을 다 읽은 것이 아니다. 화면 파일은 대부분 검색으로만 봤다.
- 기준: CLAUDE.md의 규칙과, 12/7에 주신 기준(판단은 한 곳, 불변식은 assert·타입, 차단은 이유가 담긴 결과 값, 매직 값·글자 분기·임시 해킹 금지).
- 줄 번호는 `frontend/study_tracker/` 아래 경로 기준이다.
- 아래 "무거운 것 / 가벼운 것" 나눔은 제 판단이고, 고칠 순서를 정한 것이 아니다.

## 1. 규모

| 항목 | 값 |
|---|---|
| `lib/` 파일 / 줄 | 121개 / 43,577줄 (화면 `ui/` 29,826, 모델 `models/` 8,623, 상태·저장 `feature/` 3,516) |
| `test/` 파일 / 줄 | 114개 / 21,016줄. 실행되는 테스트 2,650개 |
| 1,000줄 넘는 파일 | 13개 |
| 가장 큰 파일 | `ui/pages/tracker/tracker_page.dart` 3,518줄(클래스 31개), `ui/pages/planner/views/infinite_calendar_view.dart` 3,024줄, `feature/local/provider/app_state_provider.dart` 2,762줄(함수 161개), `models/domain_models.dart` 2,110줄, `models/app_state.dart` 1,450줄(필드 약 200개인 클래스 하나) |

## 2. 잘 되어 있는 것 (검색·실행으로 확인)

- `flutter analyze` 문제 0건, `// ignore` 0건, `TODO`·`FIXME` 0건, `print` 0건.
- 전체 테스트 2,650개 통과, 크롬 순수 테스트 199개 통과, 웹 빌드 통과(N5).
- 시계: `DateTime.now()`는 `core/utils/app_clock.dart` 한 곳에만 있다. 화면·로직은 모두 `AppClock`을 쓴다.
- 입력칸: 맨 `TextEditingController(` 생성 0건(모두 `AppTextEditingController`).
- 스낵바: `ScaffoldMessenger`는 `context_extensions.dart` 한 곳에서만 쓴다.
- 그림자: `BoxShadow`·`elevation` 검색 1건(그 1건이 무엇인지는 열어 보지 않음).
- 차단 결과: 내비·트래커 쪽은 `LeaveBlock?`, `TrackerBlock?`, `SyncOutcome`, `Result<T>`처럼 이유가 담긴 값으로 돌려준다(`app_state_provider.dart:503, 564, 1386, 1744`).
- `assert` 71곳. 저장 형식 변경은 `app_state_migration.dart`(1,091줄)와 테스트가 있다.
- 값 비우기: `copyWith`에 `clearXxx` 플래그 18개로 null로 되돌리는 길이 명시돼 있다.

## 3. 무거운 것

### 3-1. 저장 실패를 삼킨다
- `feature/local/service/sqlite_service.dart`에 `catch (_)`가 13곳이고 대부분 `{}`로 비어 있다(`:53, 113, 123, 181, 187, 206, 215, 243, 256, 287`).
- `saveCollection`(`:166`)은 SQLite 쓰기가 실패하면 아무 표시 없이 SharedPreferences에 쓰고, 그것도 실패하면 아무 일도 일어나지 않는다. `openForUser`(`:31`)는 DB 열기가 실패하면 `_db = null`로 두고 조용히 넘어간다(주석은 "테스트 환경"이라고 하지만 실제 기기에서 실패해도 같은 길이다).
- 결과: 실제 기기에서 DB가 안 열리거나 쓰기가 실패해도 사용자와 앱 모두 모른다. 기록이 SQLite가 아닌 곳에 쌓이거나 사라질 수 있다. "기록은 사용자의 것"이라는 말씀과 가장 크게 부딪히는 곳이다.
- 테스트용 대체 저장(메모리·SharedPreferences)과 실제 저장 실패가 같은 코드 길을 쓴다는 것이 원인이다.

### 3-2. 웹에서는 SQLite를 쓰지 않는다
- `sqlite_service.dart:50` `if (kIsWeb) return;` 웹에서는 DB를 열지 않고, 앱 상태 전체를 SharedPreferences(브라우저 localStorage)에 글자 하나로 저장한다.
- CLAUDE.md는 "SQLite에 저장"이고 웹 빌드도 통과시키는 대상이다. localStorage는 보통 5MB 안팎이 한도다(시드가 48KB이므로 당장은 아니지만, 기록이 쌓이면 닿는다. 닿는 시점은 재 보지 않았다). 한도를 넘으면 3-1 때문에 조용히 저장이 안 된다.

### 3-3. 바꿀 때마다 상태 전체를 다시 쓴다
- `_persist()`(`app_state_provider.dart:271`)는 상태 전체를 JSON으로 만들어 한 칸에 덮어쓴다. 이 함수를 부르는 곳이 110곳이고, 대부분 기다리지 않고(`await` 없이) 부른다. 모아서 쓰기(debounce)나 줄 세우기가 없다.
- 저장할지 말지를 함수마다 손으로 정한다. 상태를 바꾸면서 `_persist()`를 부르지 않는 함수가 29개다(탭 이동, 고른 날·막대, 회고 초안 등. 대부분 일부러 안 하는 것으로 보이지만, 무엇이 저장 대상인지가 한 곳에 정해져 있지 않고 `toPersistJson`과 각 함수에 흩어져 있다).
- 결과: 루틴 체크 하나에도 전체 직렬화 + 전체 쓰기. 기록이 늘수록 느려진다(재 보지 않음). 새 함수를 만들 때 `_persist()`를 빠뜨리면 다음 변경 때까지 저장되지 않는다.
- N6의 "저장 원본" 갈림길(1번)과 같은 뿌리다.

### 3-4. 화면이 상태 전체를 본다 + 측정 중 1초에 4번 상태가 바뀐다
- `ref.watch(appStateProvider)`(상태 전체) 49곳, `select`로 필요한 것만 보는 곳 3곳.
- 시계 틱은 250ms(`app_state_provider.dart:54`)이고, 측정 중이거나 시험 중이면 매 틱 `nowEpochMs`를 바꾼다(`:95`). 쉬는 중에는 30초마다·날짜가 바뀔 때만 바꾼다.
- 결과: 측정 중에는 상태 전체를 보는 49곳이 1초에 4번 다시 그려진다. 모델 대부분에 `==`가 없어(모델 파일 26개 중 5개에만 있음) 값이 같아도 다시 그린다. 실제로 느린지는 재 보지 않았다. 느려진다면 여기가 첫 번째로 볼 곳이다.

### 3-5. 뜻 있는 값이 글자다
- 계획 종류 `PlanBar.kind`가 한글 글자('해야 하는 것', '일정식', '투두', '시간식')이고 화면·로직에서 글자로 비교한다(검색 13건: `planner_page.dart:504` 등).
- 입력 화면 종류 `spec.type`이 'plan' / 'record' / 'reason' / 'template' 글자다(`planner_page.dart:508, 536` 등 14건).
- 대시보드 위젯 종류가 글자 id('miss', 'rev', 'areas', 'a_time' …)이고 `switch (id)`로 나눈다(`dashboard_page.dart` 16건).
- 그 밖: `pinnedPlannerMain == 'areas'`(`app_state_provider.dart:506`), 측정 기록 `kind`('일반'/'시험')와 `isExam`이 같이 있음, 연결 `kind`('same'/'seq'), 확인 필요 `kindLabel`.
- 글자 비교 `kind/type == '…'` 34곳 + `case '…'` 22곳. 오타가 나도 컴파일러가 못 잡고, 화면에 보이는 한글 문구를 바꾸면 저장된 데이터와 로직이 같이 깨진다. 12/7 기준("흩어진 문자열 비교")에 그대로 해당한다.

### 3-6. 한 파일·한 클래스가 너무 많은 일을 한다
- `AppState` 한 클래스에 필드 약 200개: 사용자 기록, 설정, 화면 상태(어느 탭, 접힘, 고른 날), 측정 중 상태, 임시 요청(`plannerRequest`, `pendingReasonCheckId`)이 섞여 있다. 저장되는 것과 안 되는 것의 구분은 `toPersistJson`을 읽어야 안다.
- `AppStateNotifier` 하나에 함수 161개(로그인, 동기화, 백업, 내비, 설정, 트리, 트래커, 시험, 플래너, 리마인더, 회고). `deleteNode` 128줄, `_recoverDeadMeasurement` 93줄, `finalizeStopResult` 85줄, `addPlanFromInput` 82줄.
- `tracker_page.dart` 3,518줄에 클래스 31개(창, 시트, 색 고르기, 시험 화면, 결과 창이 한 파일).
- 결과: 한 곳을 고칠 때 읽어야 하는 범위가 크고, 같은 파일을 여러 작업이 동시에 건드린다.

## 4. 가벼운 것

| 항목 | 사실 | 어디 |
|---|---|---|
| 테마 밖 색 값 | `Color(0x…)` 103곳 중 테마·색 쌍 모델 밖이 41곳 | `tracker_page.dart` 13(전체 화면 시험의 어두운 배경·회색 글자 `:3094~3225`), `pomodoro_pair_editor.dart` 16, `tracker_visuals.dart` 10 |
| 창 크기를 직접 읽는 곳 | `MediaQuery` 12곳. 그중 `tracker_page.dart` 6곳은 시트 높이를 화면 높이 × 0.9로, 2곳은 `높이 × 0.9 − 150/170`처럼 고정 px를 빼서 정함 | `tracker_page.dart:95, 115, 338, 456, 1406, 2763` (규칙 "고정 px 여백을 빼서 크기를 정하지 않는다"와 견줘 볼 곳) |
| 사용자 문구를 notifier가 만듦 | 내보내기·가져오기·동기화가 화면에 보일 문장을 돌려줌 | `app_state_provider.dart:441~496` |
| 서버 주소 고정 | `http://localhost:8080` 상수 하나. 빌드별 설정 없음, https 아님 | `app/config/api_host_url.dart:4` |
| 손으로 쓴 JSON | `dynamic` 308곳, `as` 변환 332곳(대부분 `fromJson`). 코드 생성 없음. 필드를 더할 때 생성자·copyWith·toJson·fromJson 네 곳을 손으로 맞춰야 함 | `models/` |
| 린트 | `flutter_lints` 기본 + 2개. `strict-casts`·`strict-inference` 등 엄격 옵션 없음 | `analysis_options.yaml` |
| 죽은 코드 | 스낵바의 `actionLabel`/`onAction`을 쓰는 곳 없음(N3에도 적음) | `context_extensions.dart:128~162` |
| `late` 73곳, `firstWhere` 23곳 | 실패하면 실행 중 예외. 하나하나 안전한지는 보지 않음 | — |
| 네트워크 예외 삼킴 | `catch (_)` 5곳. 여기는 결과 값으로 바꿔 돌려주는지 확인하지 않음 | `feature/remote/service/auth_api_service.dart` |

## 5. 테스트

- 많다(2,650개). 폭 320/600/840/1280 × 글자 배율 overflow 행렬, 빈 데이터, 마이그레이션, 순수 로직의 웹 실행이 갖춰져 있다.
- 모자란 곳:
  - 그림 비교(golden) 테스트 0개. 모양이 바뀌어도 테스트는 통과한다. 이번 N1 스크린샷이 그 자리를 손으로 메운 것이다.
  - 실제 기기에서 도는 통합 테스트가 돌려진 적이 없다(이번에 만든 것도 위젯 테스트 환경에서만 돌림). 그래서 진짜 SQLite에 쓰고 읽는 길은 자동 테스트가 지나가지 않는다. 3-1의 조용한 실패가 안 잡히는 까닭이기도 하다.
  - 테스트 환경의 저장은 메모리 대체물이다. 저장 실패 상황을 다루는 테스트는 찾지 못했다.
  - 성능(측정 중 다시 그리기, 큰 데이터에서 저장 시간) 테스트 없음.

## 6. 같은 뿌리로 묶이는 것

- 3-1 · 3-2 · 3-3과 N6의 "저장 원본" 갈림길은 한 묶음이다. 저장 구조를 정하면 셋이 함께 풀리거나 함께 남는다.
- 3-5(글자 종류)와 N6의 "메타데이터가 본문에 섞이지 않게"는 한 묶음이다.
- 3-4와 3-6은 `AppState`를 기록 / 설정 / 화면 상태로 나누는지와 한 묶음이다(N6 갈림길 12번).

## 7. 보지 않은 것

- 화면 파일의 위젯 구성 하나하나(중복 코드, build 함수 길이).
- 백엔드(`http://localhost:8080` 뒤쪽) 코드.
- 실제 기기 성능, 메모리, 앱 크기.
- 접근성(화면 읽기, 대비), 다국어.
- 의존 패키지 버전의 보안 공지.
