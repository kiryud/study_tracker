Used tool: invoke_subagent
Used tool: invoke_subagent

작업 규칙([CLAUDE.md](file:///Users/jeongjinseok/uni_DL/study_tracker/CLAUDE.md)) 위반 전수 스캔(3번)과 상태 관리·마이그레이션·타이머·참조 무결성 엣지 케이스 정밀 감사(5번)를 두 개의 리서치 에이전트로 병렬 투입해 분석 중입니다. 결과가 취합되는 대로 파일·라인 근거와 함께 정리해 드리겠습니다.

5번(상태 관리·영속성·마이그레이션·타이머·통계 로직 엣지 케이스) 정밀 감사가 먼저 완료되어 심각한 P0 버그들(유휴 시 시계 1/120 감속, 플래너 등록 기록의 분석 통계 증발, 로그인 세션 증발·로그아웃 시 DB 덮어쓰기, 포모도로 휴식 시간 공부 기록 포함, 시험 과목 시작 시각 중복 등)이 다수 포착되었습니다. 현재 3번([CLAUDE.md](file:///Users/jeongjinseok/uni_DL/study_tracker/CLAUDE.md) 작업 규칙 위반 스캔) 에이전트가 마무리되는 즉시 두 결과를 통합해 한 번에 보고드리겠습니다.

`lib/` 전체 60개 Dart 파일과 [app_state_seed.json](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/assets/seed/app_state_seed.json)을 대상으로 **3번([CLAUDE.md](file:///Users/jeongjinseok/uni_DL/study_tracker/CLAUDE.md) 규칙 위반 전수 감사)**과 **5번(영속성·마이그레이션·타이머·참조 무결성·통계 로직 감사)**을 마쳤습니다.

기존 위젯 테스트는 기본 시드 상태로 첫 화면 위주로만 렌더하고 종료되기 때문에 놓치고 있던 **치명적 런타임/데이터 버그(P0) 9건**과 **작업 규칙 위반 항목들**이 확인되었습니다. 바로 다음 단계(`B`: 미구현·차이점 재작업)에 태울 수 있도록 중요도와 영역별 계층 구조로 정리해 드립니다.

---

# 파트 1 — 코어 로직·상태·영속성·타이머 감사 (5번 점검)

## [P0 / Critical] 즉시 수정이 필요한 치명적 데이터·시간 버그 (9건)

### 1. 유휴·일시정지 상태에서 앱 내부 시계(`nowEpochMs`)가 **1/120 속도**로만 흐름
- **위치**: [app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L56-L79), [app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L724-L741)
- **원인**: 250ms 주기 `_tick()`에서 `_lastRealMs = realNow`는 **매 틱 무조건 갱신**하는데, 측정 중이 아니거나 일시정지(`run.paused == true`) 상태에서는 30초(`120틱`)에 한 번만 `if`문 안으로 들어가 `nextNow = state.nowEpochMs + delta`(마지막 1틱분인 `250ms`만 더함!)를 반영합니다. 중간 119틱(`29.75초`)이 영구 증발합니다.
- **영향**:
  - 앱을 켜고 12분 뒤 타이머를 시작하면 시작 시각이 **약 11분 54초 과거**로 찍힙니다.
  - 타이머를 **10분 일시정지했다가 재개**하면 일시정지 시간(`now - pausedAtMs`)이 **5초**로만 잡혀 공부 시간이 수 분씩 부풀거나 꼬입니다.
  - 앱을 켜 둔 상태에서는 `dayStartTime`이 지나도 `todayIndex`가 제때 오늘로 넘어가지 않습니다.

### 2. 트래커 기록을 '플래너에 등록'하면 분석·대시보드 통계에서 **0분으로 증발**
- **위치**: [app_stats.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/models/app_stats.dart#L28-L45) vs [app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L973-L985)
- **원인**: 측정 완료 후 '플래너에 등록'을 누르면 `PlannerRecord`를 복제 생성하지 않고 `TrackerLogEntry.registered = true`만 켭니다. 그런데 통계 엔진 `minutesByDayAndNode`는 `if (!log.registered ...)`만 합산합니다(반면 대시보드 '오늘 공부'와 캘린더는 `registered` 무관 전체 합산).
- **영향**: 성실하게 영역/계획을 골라 **플래너에 등록할수록 분석 페이지·대시보드 지난 기간 통계·회고 스냅샷에서 해당 공부 시간이 0분으로 사라지며**, 분석 하단 '기록 둘러보기'([analysis_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/analysis/analysis_page.dart#L676-L680))에는 트래커 기록이 단 한 건도 나오지 않습니다.

### 3. 포모도로 사이클 모드에서 **휴식 시간까지 공부 구간에 통째로 포함해 기록** (명세 위반)
- **위치**: [timer_service.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/timer/service/timer_service.dart#L96-L110), [domain_models.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/models/domain_models.dart#L756-L818)
- **원인**: `inBreak`가 누적 경과 시간을 `(집중+휴식)`으로 나눈 화면 표시용 계산일 뿐, 집중이 끝날 때 `TimerSegment`를 닫고 휴식이 끝날 때 새 구간을 여는 로직이 없습니다.
- **영향**: 25분 집중 + 5분 휴식 1사이클 후 정지하면 **30분 연속 공부 구간**으로 저장되어 *"휴식은 기록하지 않는다. 빈 구간으로 드러난다"* 명세를 정면 위반합니다.

### 4. 시험 타이머 종료 시 **전 과목의 시작 시각(`startMs`)을 시험 첫 시작 시각 하나로 중복 저장**
- **위치**: [app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L916-L940)
- **원인**: 과목별 실제 시작 시각을 기록하지 않고 모든 과목 로그에 `startMs: res.startMs`(예: `09:00`)를 그대로 넣습니다.
- **영향**: 주·일 타임라인 달력에서 국어·수학·영어·탐구 블록이 모두 `09:00` 자리에 겹쳐 그려지고, 트래커 기록 헤더([tracker_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/tracker/tracker_page.dart#L2258))는 5시간짜리 수능 세션을 마지막 탐구 과목 기준인 `09:00~09:30`으로 잘못 표시합니다.

### 5. 결과 창(`pendingStopResult`) 미저장 — 결과 창이 뜬 채 앱이 닫히면 **시험 전체 기록 영구 증발**
- **위치**: [app_state.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/models/app_state.dart#L603-L661), [app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L1148-L1160), [app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L1230-L1254)
- **원인**: 시험이 끝나면 `activeExamRun`을 즉시 `null`로 비우고 `pendingStopResult`에만 결과를 담은 채 `_persist()`를 호출하는데, `toPersistJson()`에 `pendingStopResult`가 빠져 있습니다. 결과 창에서 '저장'을 누르기 전에 앱이 종료/새로고침되면 수 시간 치른 시험 기록이 디스크 어디에도 남지 않고 증발합니다.

### 6. 앱 재시작 시 로그인 세션이 증발해 무조건 `guest.db`로 되돌아감
- **위치**: [app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L81-L106), [app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L124-L180)
- **원인**: 로그인 시 `user_{uuid}.db`에만 로그인 유저 정보를 저장하고 `guest.db`에는 게스트 상태가 그대로 남는데, 앱 재실행 시 `_loadInitialFromDb()`는 무조건 `guest.db`부터 열어 `if (!state.user.isGuest)`를 검사하므로 절대 `user_{uuid}.db`로 전환되지 않습니다.

### 7. 로그아웃 시 게스트 DB 덮어쓰기(데이터 유출) & 기존 계정 로그인 시 계정 DB 파괴
- **위치**: [app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L130-L139), [app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L182-L194), [auth_api_service.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/remote/service/auth_api_service.dart#L107-L116)
- **원인**:
  - `logout()`이 `guest.db`를 연 뒤 메모리에 남아 있는 로그인 유저의 노드·기록을 비우거나 `guest.db`를 다시 읽지 않고 곧바로 `_persist()`를 호출해 `guest.db`에 개인 데이터를 덮어씁니다.
  - `login()`도 기존 `user_{uuid}.db` 데이터를 `loadCollection`으로 읽어오지 않고 현재 메모리의 게스트 상태로 `_persist()`를 호출해 기존 계정 DB를 덮어써 파괴합니다. (오프라인 폴백 로그인은 매번 새 `UUIDv7`을 발급해 빈 DB 파일을 계속 쪼개 만듭니다.)

### 8. 웹 / `SharedPreferences` 환경에서 새로고침 후 스냅샷 내보내기·병합 시 빈 데이터(`{}`) 반환
- **위치**: [sqlite_service.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/service/sqlite_service.dart#L186-L243)
- **원인**: `loadCollection()`이 `SharedPreferences`에서 읽은 값을 `_memoryStore`에 채우지 않는데, `exportFullSnapshot()`은 `_db == null`일 때 `_memoryStore`만 읽어 새로고침 직후 게스트→계정 병합이나 백업 시 데이터가 빈 `{}`로 날아갑니다.

### 9. '데이터 초기화' 또는 새 영역 추가 후 **영역 관리 > 구조 편집 화면이 영구 빈 화면(`0개`)**이 됨
- **위치**: [area_and_templates_views.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/planner/area_and_templates_views.dart#L418-L425), [app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L110-L120), [app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L481-L502)
- **원인**: 구조 편집 목록이 `st.tree.roots`가 아니라 `curPeriod?.areaOrder`(`periodPriorities`)만 그리는데, 데이터 초기화 후 노드를 새로 만들거나 새 영역 루트를 추가해도 `periodPriorities`를 갱신하지 않아 구조 편집에 영역이 아예 나타나지 않습니다.

---

## [P1 / High] 주요 엣지 케이스·마이그레이션·도메인 정합성 결함

### 타이머·시계·날짜 경계
- **단조 시계·부팅 식별값·강제 종료 복구 부재** ([app_clock.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/core/utils/app_clock.dart), [domain_models.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/models/domain_models.dart#L813)): 기기 시계가 뒤로 가면 열린 공부 구간이 통째로 버려지거나 `addedPause`가 음수가 되며, 앱 강제 종료 후 며칠 뒤 열면 복구 질문 없이 최대 240시간 연속 측정으로 이어집니다.
- **자정(`00:00`) 넘긴 공부 기록이 캘린더에서 15분으로 축소됨** ([standard_calendar_views.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/planner/views/standard_calendar_views.dart#L79-L80), [tracker_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/tracker/tracker_page.dart#L2073)): `dayStartTime = '04:00'`일 때 `23:00~01:00`(2시간)을 공부하면 `eMin(60) < sMin(1380)`이라 `sMin + 15`로 클램프되어 15분 블록으로 줄어들고, 트래커 '기록 고치기'에서는 저장이 거부됩니다.
- **`weekStartDay` 무시 및 온보딩 자유 입력 후 설정 진입 시 즉시 크래시** ([auth_pages.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/auth/auth_pages.dart#L683-L702) → [settings_pages.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/settings/settings_pages.dart#L344-L403)): '나에게 맞추기'에서 자유 `TextField`로 `'월요일'`이나 `'02:00'`을 입력하면 설정 페이지의 `DropdownButton` 고정 옵션과 불일치해 즉시 Assertion 크래시가 납니다.
- **`UTC+9` 하드코딩 및 `dayStartTime` 변경 시 과거 기록 날짜 소급 변동** ([study_date_utils.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/core/utils/study_date_utils.dart#L54-L84)): 로컬 시간대 대신 `+9h`가 고정되어 있고, `dayStartTime`을 바꾸면 과거 기록의 날짜까지 전부 다시 계산되어 밀립니다.
- **다중 구간 세션에서 계획 제목(`title`) 덮어쓰기 및 무대상 종료 시 등록 잠김** ([app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L944-L985), [tracker_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/tracker/tracker_page.dart#L2925)): 측정 중 노드를 옮기면 앞 구간의 `barId` 계획 제목이 증발하고, 마지막 구간만 무대상이면 앞 구간에 대상이 있어도 '플래너에 등록' 버튼이 막힙니다.
- **시험 템플릿 유실 시 영구 측정 잠금 및 전체화면 `StateError` 크래시** ([app_state.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/models/app_state.dart#L104-L133), [tracker_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/tracker/tracker_page.dart#L1601), [tracker_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/tracker/tracker_page.dart#L3032)).

### 마이그레이션·시드 데이터·참조 무결성·리마인더
- **마이그레이션 엣지 케이스**: `_v3ToV4`([app_state_migration.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/models/app_state_migration.dart#L106-L127))에서 누적 일시정지 시간(`pauseAccMs`)이 공부 구간에 합산됨; `_v1ToV2`(173~208행)에서 `parts` 누락 JSON 시 `TypeError` 크래시; `_mergePersisted`([app_state.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/models/app_state.dart#L808-L810))에서 `trackerTarget: null` 클리어 누락.
- **시드 JSON 불일치 4종** ([app_state_seed.json](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/assets/seed/app_state_seed.json)): `nodes`에는 있으나 `lanes`에 누락된 노드(`"cardio"`, `"A:일상관리"`/`"chores"`), `goalNodes`와 `nodes` 간 ID 불일치(`"bio"` vs `"bio27"` 등), 기한 있는 투두 `"d3"`의 플래너 막대 누락.
- **노드 트리 & 고르기 창**: `NodeTree.descendants()`/`levelTimes()` 순환 참조 방어(`seen`) 누락([node_tree.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/models/node_tree.dart#L220-L230)); 부모 기간 축소 시 자식 기간 이탈 경고 누락; 중간 노드 포모도로 시간 상속 데이터/UI 부재; `NodePickerSheet` 새 노드 폼이 3단 고정이라 4단 깊이에서 `+` 생성 시 부모 경로가 루트로 유실됨([node_picker_sheet.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/widget/common/node_picker_sheet.dart#L295-L300)).
- **루틴·복습·투두 롤오버 누락**: 날짜가 바뀌어도 루틴 `done`/`history6Days`가 롤오버되지 않음; 어제 놓친 복습을 수동 미루기하면 미룸 횟수가 한 번에 `+2` 차감됨([app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L1729)); 투두 완료 토글이 플래너 막대(`todo_bar_*`)와 동기화되지 않고 `PlanBar.done` 증가 및 미기록 계획의 `PlanCheckItem` 자동 생성이 없음.

---

# 파트 2 — `CLAUDE.md` 작업 규칙 위반 전수 감사 (3번 점검)

## 1. 하드코딩 금지 & `AppClock` 규칙 위반 ([CLAUDE.md](file:///Users/jeongjinseok/uni_DL/study_tracker/CLAUDE.md#L30-L39))
- **가짜 고정 점유 시간 하드코딩**: 주·일 캘린더 타임라인([standard_calendar_views.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/planner/views/standard_calendar_views.dart#L497-L506))이 빈 상태에서도 모든 날짜에 `'잠'(0~7시)`, `'통학'(8:00~8:40)`, `'점심'`, `'저녁'`을 강제로 그림 (기간 템플릿에서 파싱해야 함).
- **과거 루틴 달성률 `70%` 가짜 계산**: 주·일 캘린더([standard_calendar_views.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/planner/views/standard_calendar_views.dart#L776-L779))에서 과거 날짜 루틴 완료 수를 `(activeR.length * 0.7).round()`로 꾸며냄.
- **주·일 캘린더 현재 시각 빨간 선 `09:41` 고정**: [standard_calendar_views.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/planner/views/standard_calendar_views.dart#L930-L933)에서 `AppClock` 대신 `9 * 60 + 41` 상수로 그림.
- **회고 `'지금 기준으로 다시 보기'` `+ 70`분 하드코딩**: [analysis_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/analysis/analysis_page.dart#L1403-L1409)에서 실제 재계산 대신 `(u.totalMinutes ?? 0) + 70` 출력.
- **대시보드 `'plan'` 위젯 `'취미'` 영역 하드코딩**: [dashboard_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/dashboard/dashboard_page.dart#L761-L768)에 `'다음 주 취미 영역에 계획이 없어요.'` 고정 문자열 잔존.
- **고정 날짜 리터럴 잔존**:
  - 동기화 라벨 `'12월 1일 ...'`([app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L262)), 오프라인 로그인 `'11월 30일 23:10'`([auth_api_service.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/remote/service/auth_api_service.dart#L114)).
  - 기간 템플릿 입력 초기값 `'2026-12-20'`~`'2027-02-28'`([planner_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/planner/planner_page.dart#L544-L546)).
  - 가로 간트 보기 날짜 범위 `'2026-10-26'`~`'2027-06-27'` 고정([standard_calendar_views.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/planner/views/standard_calendar_views.dart#L1466-L1467)).
- **`AppClock` 대신 `DateTime.now()` 직접 호출 24곳**: [app_state_provider.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/provider/app_state_provider.dart#L212) (14곳), [analysis_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/analysis/analysis_page.dart#L157) (3곳), [sqlite_service.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/local/service/sqlite_service.dart#L138) (3곳), [node_tree.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/models/node_tree.dart#L348), [standard_calendar_views.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/planner/views/standard_calendar_views.dart#L568), [auth_api_service.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/feature/remote/service/auth_api_service.dart#L113), [dashboard_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/dashboard/dashboard_page.dart#L126).

## 2. 반응형 구간 · 줄바꿈(`maxLines: 1`) · `AllowWrap` · `Flexible` 규칙 위반 ([CLAUDE.md](file:///Users/jeongjinseok/uni_DL/study_tracker/CLAUDE.md#L11-L23))
- **임의 분기값 `360` 하드코딩 및 오버플로우 사각지대**: [settings_pages.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/settings/settings_pages.dart#L151-L168)에서 `ChipRow` 대신 `cons.maxWidth >= 360`을 직접 분기해 `1.3배율 × 360~395px` 구간에서 가로 오버플로우 발생.
- **전체화면 타이머 90도 회전 시 축 뒤집힘**: [tracker_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/tracker/tracker_page.dart#L3152-L3185)에서 `RotatedBox` 안쪽이 `LayoutBuilder` 대신 `MediaQuery`의 회전 전 `screenSize`를 읽어 가로·세로 배치가 반대로 판정됨.
- **기존 테스트가 열지 않은 시트·서브탭·다이얼로그의 줄바꿈 및 `Row` 오버플로우**:
  - 공통 스낵바 `showAppSnackBar`([context_extensions.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/core/extensions/context_extensions.dart#L149-L154)): `maxLines: 1, overflow: TextOverflow.ellipsis` 누락.
  - 가로 간트 왼쪽 영역 헤더 `Row`([standard_calendar_views.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/planner/views/standard_calendar_views.dart#L1592-L1610)): 112px 고정 폭 안에 `Expanded` + 말줄임 누락.
  - 분석 카드 상세 시트 `Row`([analysis_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/analysis/analysis_page.dart#L231-L244)), 보기 헤더([analysis_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/analysis/analysis_page.dart#L405-L429)), 그래프 선택 카드(1035, 1044행), 회고 스냅샷 카드(1374~1404행): `Flexible` 및 한 줄 말줄임 누락.
  - 영역 관리 `구조 편집` 탭 및 상세 패널([area_and_templates_views.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/planner/area_and_templates_views.dart#L320-L503)): `Row` 안 `Flexible` 및 카드 내 말줄임 다수 누락.
  - 확인 처리 다이얼로그([check_resolve_dialog.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/widget/common/check_resolve_dialog.dart#L24-L27)), ∞ 보기 접기 초기화 다이얼로그([infinite_calendar_view.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/planner/views/infinite_calendar_view.dart#L144)), 동기화 충돌 다이얼로그([settings_pages.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/settings/settings_pages.dart#L1096)): 다줄 본문에 `AllowWrap` 누락.
  - 트래커 결과 창 무대상 안내 문구([tracker_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/tracker/tracker_page.dart#L2871)), `NodePickerSheet` 2단계 계획 카드 및 안내문([node_picker_sheet.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/widget/common/node_picker_sheet.dart#L369-L483)), 리마인더 루틴 제목([reminder_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/reminder/reminder_page.dart#L261)): 한 줄 말줄임 누락.

## 3. 시트 버튼 고정 · `SafeArea` · 내비 선택 표시 · 가짜(Stub) 동작 ([CLAUDE.md](file:///Users/jeongjinseok/uni_DL/study_tracker/CLAUDE.md#L24-L28))
- **시트 액션 버튼이 스크롤 본문 안에 들어감**:
  - 도움말 시트([help_sheet.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/widget/common/help_sheet.dart#L24-L71))의 `'닫기'` 버튼.
  - `NodePickerSheet`([node_picker_sheet.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/widget/common/node_picker_sheet.dart#L123-L139))의 `'이 노드로 재기'` 및 새 노드 `'취소'/'만들기'` 버튼.
  - 입력 시트 3곳([analysis_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/analysis/analysis_page.dart#L98-L181), [analysis_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/analysis/analysis_page.dart#L210-L306), [tracker_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/tracker/tracker_page.dart#L2001-L2114))은 본문 `SingleChildScrollView` 자체가 없어 키보드 노출·가로 폰에서 세로 오버플로우 발생.
- **`SafeArea` 규칙 위반**:
  - `CustomInputScaffold`([custom_input_scaffold.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/widget/common/custom_input_scaffold.dart#L30-L79))와 인증/온보딩 4개 화면([auth_pages.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/auth/auth_pages.dart#L68))이 `body` 전체를 4면 `SafeArea`로 감싸 본문이 화면 끝까지 그려지지 않음.
  - 반대로 트래커 결과 팝업 하단 고정 버튼([tracker_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/tracker/tracker_page.dart#L2885-L2890))은 태블릿/가로 창에서 하단 `SafeArea` 인셋을 피하지 않음.
- **내비게이션 선택 표시 누락**: 오른쪽 끝 서랍 하위 메뉴([app_shell_scaffold.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/widget/common/app_shell_scaffold.dart#L1018-L1029))에 현재 선택된 탭의 프라임 배경(`c.pri`) + 흰 글자 표시가 빠져 있음.
- **무동작 가짜 UI**: 분석 그래프 뷰의 `'이 기간 활동'` 필터 칩([analysis_page.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/analysis/analysis_page.dart#L895-L952))이 아무 계산과도 연결되지 않은 더미 버튼이며, 동기화 페이지의 `'내려받기'`/`'가져오기'`([settings_pages.dart](file:///Users/jeongjinseok/uni_DL/study_tracker/frontend/study_tracker/lib/ui/pages/settings/settings_pages.dart#L1085-L1121))도 스낵바만 띄우는 더미입니다.

---

# 다음 진행 제안 (`B` 작업과의 연계)

말씀하신 **B(최신 설계 문서 3종 & 12/03 목업 대비 미구현·차이점 Gap 정리)**까지 마저 뽑아서 전체 작업 백로그를 한판에 완성할까요, 아니면 위에서 드러난 **P0 코어 버그 + `CLAUDE.md` 위반 사항부터 먼저 수정**에 들어갈까요? 원하시는 방향을 알려주시면 바로 진행하겠습니다!