[공통 규칙]
- CLAUDE.md와 spec/ver.1.0.1/(최신) 문서·목업이 기준이다. 아래에 적지 않은 기능, 패널, 영역, 옵션을 새로 만들지 마라.
- 크기 구분(compact/medium/expanded)은 context_extensions.dart의 정의만 쓴다. 화면별로 숫자를 하드코딩하지 마라.
- 단계마다 flutter analyze, 관련 테스트, flutter build web을 통과시킨 뒤 커밋한다.
- 단계마다 compact, medium, expanded와 폰 가로(heightCompact)에서 overflow·레이아웃 에러가 없는지 확인한다.
- 지시가 모호하면 추측해서 만들지 말고 처리 결과 표에 "확인 필요"로 남겨라.
- 마지막에 spec/issues_1208.md 맨 아래에 항목별 처리 결과 표(처리/보류/확인 필요, 변경 파일, 커밋)를 붙여라.

──────────────── 단계 A. 트래커 (측정) ────────────────

[A-1] 트래커 공통
- 포모도로와 스톱워치는 상단 배치를 통일한다. 맨 위에 목차줄(측정 대상 노드 경로)과 기타 설정 진입을 함께 둔다.
- 시계 크기: compact에서는 가용 영역을 최대한 채운다. medium과 expanded에서는 가용 영역의 60~70%로 제한한다. 태블릿에서 지금처럼 과하게 커지면 안 된다.
- 기존 전체화면 버튼과 이벤트를 코드에서 찾아라. 전체화면 상태에서는 시계를 크게 채운다. 지금은 전체화면에서 오히려 작으니 고친다.
- 취소 버튼 아이콘은 X 대신 뒤로가기 아이콘을 쓴다.

[A-2] 포모도로
- "사이클 무중단" 옵션을 없애고 "휴식" 토글로 바꾼다.
  · 토글이 꺼져 있으면 기존 무중단 동작을 그대로 유지한다. 휴식 없이 집중을 반복하고, 집중 사이클이 끝날 때마다 별이 하나씩 생긴다.
  · 토글이 켜져 있으면 집중 뒤에 휴식이 들어간다.
  · 로직은 새로 만들지 말고 기존 무중단 로직을 토글에 연결한다. 저장된 설정은 마이그레이션한다.
- 이 화면의 "오늘 다계층 시간" 표시는 삭제한다. 대시보드 위젯으로 옮기는 일은 이번 범위가 아니니, 표시만 지우고 데이터·계산 코드는 남겨 둔다.

[A-3] 스톱워치
- 구간 기록 버튼은 실행 버튼 아래에 둔다.
- 구간 목록은 새 구간이 맨 아래에 붙게 한다. 목록은 남는 영역 안에서 스크롤되고, 레이아웃을 밀어내며 늘어나면 안 된다.

[A-4] 시험
- 수능으로 바로 시작하는 동작을 없애고, 시험 선택창을 복구한다.
- 큰 시계는 현재 과목의 남은 시간을 보여 준다. 현재 과목의 시간 체크가 사라졌으니 복구한다.
- 프로그레스 바의 가로 길이를 숫자 시간 표시와 같게 맞춘다.
- 포모도로처럼 바형과 원형을 스와이프로 전환한다. 전환 방식은 포모도로의 PageView 구현을 재사용한다.
- 복합 시험(수능 등)의 표는 삭제한다. 대신 아래를 둔다.
  · 타임라인: 국어 - 휴식 - 수학 - 점심시간 - 영어 … 순서를 선 위의 점으로 표시하고, 각 구간 이름은 선 위에 글자로 적는다. 현재 구간은 색이나 빛으로 강조한다.
  · 전체 진행 바 하나
- 단일 과목 시험에는 타임라인 없이 시계와 바만 둔다.

──────────────── 단계 B. 플래너 · 캘린더 · ∞ 뷰 (계획) ────────────────

[B-1] 하드코딩 제거와 무한 범위
- 플래너 전체에서 2025~2029 같은 연도 범위 하드코딩을 모두 찾아 제거한다(grep 결과를 보고에 첨부).
- 연·월·주·일 모든 단위의 범위는 무한이다. 원점 복귀는 기존 오늘 버튼이 맡는다.
- 연 단위에서 왼쪽 고정 영역과 내용이 어긋나는 문제를 고친다.

[B-2] 좌측 상단 버튼
- 왼쪽 고정 영역에서 수평으로 펼쳐지는 목차의 칸 수를 바꾸는 기존 버튼을 찾아라. 단계는 1·3·7 세 가지로 한다.
- 이 버튼은 연·월·주·일 모든 단위에서 동작해야 한다.
- 주 단위 전용 기능은 좌측 달력 접기/펴기 하나만 남긴다.

[B-3] 목차 기준점 (노란 점)
- 목차 기준점을 지금의 "최상단 제목 아래 줄"에서 노란 점으로 바꾼다.
- 노란 점은 왼쪽 고정 영역의 가장 오른쪽 세로줄 위, 그리드 교차점에 놓인다. 세로로만 움직인다.
- 사용자가 꾹 눌러 끌면 다른 교차점으로 옮길 수 있다.
- 저장값은 목차를 제외한 남은 영역에서 몇 번째 줄인지다. 모든 단위가 하나의 값을 공유하고 SQLite에 저장한다.
- 내용을 스크롤해도 점은 화면에서 같은 줄에 머문다. 주 단위에서 달력을 접거나 펼쳐 왼쪽 영역 폭이 바뀌면, 점도 바뀐 최우측 줄을 따라간다.
- 점이 가리키는 줄을 기준으로 상단 목차를 만든다.
- 스크롤이 그리드 사이 어중간한 위치에서 끝나면, 가장 가까운 교차점으로 반올림해 내용과 함께 맞춰 이동한다(스냅).

[B-4] 큰 화면 우측 영역
- expanded에서 본문 오른쪽에 목업에 없는 영역이 생긴다. 이 영역을 만드는 코드를 찾아 삭제하고, 무엇을 지웠는지만 보고하라.

──────────────── 단계 C. 플래너 · 영역 관리 ────────────────
- 오른쪽에서 화면을 가리고 접히지도 않는 영역을 삭제한다. B-4와 같은 코드면 한 번만 처리하고 보고에 그렇다고 적어라.
- 구조 편집: 지금은 대분류와 말단 두 층으로만 보인다. NodeTree 전체 깊이를 들여쓰기 트리로 표시하고, 중간 노드도 접기/펴기와 이동이 되게 한다.
- 기간 템플릿도 같은 트리와 같은 디자인으로 정리한다.
- 구조 편집과 기간 템플릿은 compact, medium, expanded에서 같은 구조를 유지하는 반응형으로 통일한다. 크기에 따라 다른 화면을 따로 만들지 마라.

──────────────── 단계 D. 대시보드 · 분석 (회고) ────────────────

[D-1] 주간 시간 그래프 (대시보드와 분석 공용)
- 그래프 컴포넌트 하나를 대시보드와 분석이 함께 쓴다. 이후 그래프가 늘어나도 같은 구조를 재사용할 수 있게 만든다.
- 세로 막대 그래프. 요일마다 막대 세트 하나를 둔다. 세트에는 전체 막대 하나와 영역별 막대를 나란히 놓는다(쌓지 않는 묶음형).
- 막대는 얇게, 그래프 높이는 낮게 해서 면적을 줄인다.
- 전체와 각 영역은 색으로 구분한다. 영역 색은 노드의 colorHex를 쓴다.
- 그래프 밖에 범례를 둔다. 항목은 색, 영역 이름, 일일 합계 시간, 비율이다. 요일을 누르면 범례가 그날 값으로 바뀌고, 기본값은 오늘이다.

[D-2] 그래프 뷰
- 옵시디언 그래프 뷰처럼 만든다. 노드는 점, 연결은 선이다.
- 힘 기반 배치로 노드와 글자가 겹치지 않게 한다.
- 노드에 프로그레스 바를 넣지 마라. 정보는 점의 크기나 색으로만 표현한다.
- "그래프 뷰"가 코드에 여러 곳 있으면 손대기 전에 목록을 보고하라.

──────────────── 단계 E. 리마인드 ────────────────
- 상단의 "오늘 할 일 있음" 점 표시를 아이콘 쪽과 글자 쪽 모두 삭제한다.

──────────────── 처리 결과 (2026-12-08) ────────────────

경로는 `frontend/study_tracker/` 아래. 단계마다 `flutter analyze`·전체 테스트·`flutter test --platform chrome test/pure`·`flutter build web` 통과 뒤 커밋. compact(360)·medium(700)·expanded(1280)·폰 가로(844×390) 레이아웃 오류는 단계별 위젯 테스트로 확인.

| 항목 | 결과 | 변경 파일 | 커밋 |
|---|---|---|---|
| A-1 목차줄 맨 위·기타 설정 진입 | 처리 | ui/pages/tracker/tracker_skeleton.dart, tracker_page.dart | 963111e |
| A-1 시계 크기(compact 채움, medium·expanded 65%) | 처리 | tracker_skeleton.dart | 963111e |
| A-1 전체화면에서 시계 크게 | 처리 | tracker_page.dart | 963111e |
| A-1 취소 아이콘 → 뒤로가기 | 처리 | tracker_page.dart | 963111e |
| A-2 사이클 무중단 → 휴식 토글(기존 무중단 로직 연결, v20 마이그레이션) | 처리 | app_state.dart, app_state_migration.dart, timer_service.dart, app_state_provider.dart, settings | 963111e |
| A-2 오늘 다계층 시간 표시 삭제(계산 코드는 남김) | 처리 | tracker_page.dart | 963111e |
| A-3 구간 기록 버튼 실행 버튼 아래·새 구간 맨 아래·남는 영역 안 스크롤 | 처리 | tracker_page.dart | 963111e |
| A-4 시험 선택창 복구 | 처리 | tracker_page.dart | 963111e |
| A-4 큰 시계 = 현재 과목 남은 시간, 시간 체크 복구 | 처리(확인 필요: "시간 체크"를 현재 과목 구간 기록으로 해석) | tracker_page.dart, domain_models.dart | 963111e |
| A-4 진행 바 폭 = 숫자 시간 폭 | 처리 | tracker_page.dart | 963111e |
| A-4 바형·원형 스와이프(포모도로 PageView 재사용) | 처리 | tracker_page.dart, app_enums.dart(ExamView) | 963111e |
| A-4 복합 시험 표 삭제 → 타임라인 + 전체 진행 바, 단일 과목은 시계·바만 | 처리 | tracker_page.dart | 963111e |
| B-1 연도 범위 하드코딩 제거 | 처리 | 아래 grep 참고 | cce604c |
| B-1 모든 단위 무한 범위, 오늘 버튼으로 원점 복귀 | 처리 | views/infinite_calendar_view.dart, app_state_provider.dart(todayJumpSeq) | cce604c |
| B-1 연 단위 왼쪽 고정 영역 어긋남 | 처리(본문 ListView 자동 안쪽 여백을 0으로, 4000줄 창이라 짧은 내용 높이 차이도 없음) | infinite_calendar_view.dart | cce604c |
| B-2 좌측 상단 칸 수 버튼 1·3·7, 모든 단위 | 처리 | infinite_calendar_view.dart, app_state.dart(infiniteLaneCells·laneCells, v21), app_state_provider.dart | cce604c |
| B-2 주 단위 전용은 달력 접기만 | 처리(7칸 넓히기·Ctrl+휠 칸 바꾸기를 모든 단위로) | 같음 | cce604c |
| B-3 노란 점(교차점·꾹 눌러 끌기·SQLite 저장·스크롤해도 같은 줄·접기 폭 따라감·점 줄 기준 목차·스냅) | 처리 | infinite_calendar_view.dart, app_state.dart(infiniteAnchorLine) | cce604c, 0408059 |
| B-4 expanded 본문 오른쪽 영역 | 처리: `_buildSideDetailPanel`(300px '선택한 항목' 상세 패널)과 그 자리 Row 분기 삭제 | infinite_calendar_view.dart | cce604c |
| C 오른쪽 가리고 안 접히는 영역 | 처리: 영역 관리 목표 그래프 옆 노드 상세 영역(본문 40%, 260~330px) 삭제. 노드 상세는 모든 크기에서 본문 자리에 열린다. **B-4와 다른 코드** | ui/pages/planner/area_and_templates_views.dart | 76882ee |
| C 구조 편집 전체 깊이 트리, 중간 노드 접기·이동 | 처리(접기·펴기, 같은 부모 안 끌어 순서 바꾸기, ⋯ → 옮기기 = 재분류) | area_and_templates_views.dart, views/tree_row.dart, models/node_tree.dart(reorderKids·moveUnder), app_state_provider.dart | 76882ee |
| C 기간 템플릿 같은 트리 디자인 | 처리(같은 TreeRow 줄 + 펼치면 기간·한 주·경고). 확인 필요: 템플릿은 계층이 없어 한 단계 목록으로 둠 | area_and_templates_views.dart | 76882ee |
| C 크기마다 같은 구조 | 처리 | 같음 | 76882ee |
| D-1 공용 주간 시간 그래프(묶음형·얇은 막대·낮은 높이·영역 colorHex·밖 범례·요일 누르면 그날·기본 오늘) | 처리 | ui/widget/chart/grouped_bar_chart.dart, study_time_chart.dart, models/app_stats.dart, dashboard_page.dart, analysis_page.dart | 6107233 |
| D-2 그래프 뷰(점·선, 힘 기반 배치로 점·글자 안 겹침, 진도 막대 없음) | 처리(분석 그래프 뷰만) | models/force_layout.dart, analysis_page.dart | 6107233 |
| E 리마인더 '오늘 할 일 있음' 점(아이콘만·아이콘+이름 둘 다) | 처리(NavTabItem.dotColor까지 삭제, 도움말 문장 수정) | reminder_page.dart, nav_tab_bar.dart, help_texts.dart | e749c1b |
| G 전체화면 시계 비율 통일·고정 px 여백 제거 | 처리: `_clockTopPad/_clockBottomPad/_clockSidePad` 삭제. 원판·LED 숫자·시험 모두 짧은 변 × `FullscreenTimerOverlay.clockRatio`(0.85) 정사각 칸, 화면 가운데(안전 영역 무관). 위 바·아래 버튼은 SafeArea 안 오버레이(반투명 배경, 기존 자동 숨김). 회전해도 같은 비율. CLAUDE.md 규칙 추가. 같은 패턴 2곳도 고침(아래) | CLAUDE.md, tracker_page.dart, analysis_page.dart, dashboard_page.dart | e1ebea3 |

### B-1 연도 하드코딩 grep (`grep -rnE "totalWeeks|baseOffsetDay|20(2[4-9]|3[0-9])|firstDate|lastDate" lib`, 처리 전)

```
lib/ui/widget/common/app_shell_scaffold.dart:180:  text: '  2025 ~ 2029',                 → 삭제(제목 옆 기간 글자)
lib/ui/pages/analysis/analysis_page.dart:96-98:  firstDate 0 / lastDate totalWeeks*7-1 → StudyDateUtils.pickerBounds
lib/ui/pages/analysis/analysis_page.dart:1463-1464: DateTime(2025,1,1) ~ DateTime(2029,12,31) → pickerBounds
lib/ui/pages/planner/views/node_period_card.dart:267-274: 2024-12-30 ~ DateTime(2029,12,31) → pickerBounds
lib/ui/pages/planner/planner_page.dart:663-664: DateTime(2025,1,1) ~ DateTime(2029,12,31) → pickerBounds
lib/ui/pages/reminder/todo_plan_sheet.dart:53-55: firstDate 0 / lastDate totalWeeks*7-1 → pickerBounds
lib/core/utils/study_date_utils.dart:6-9: '2024-12-30 ~ 2029-12-31 (총 262주)', totalWeeks=262, baseOffsetDay=679 → 상수 삭제
```

남은 것: `epochMondayUtc = 2024-12-30`은 날짜 번호를 세는 원점이라 남김(앞은 음수 번호로 이어짐). 날짜 고르기 창은 끝이 있어야 해서 고르던 날 앞뒤 100년(`pickerSpanYears`). 나머지 grep 결과(주석의 목업 날짜 2026-12-03 등)는 연도 범위가 아님.

### D-2 "그래프 뷰" 코드 목록 (손대기 전)

1. 분석 › 그래프 뷰: `lib/ui/pages/analysis/analysis_page.dart` `_AnalysisGraphScreen`, `_MindmapEdgesPainter` → 고친 곳
2. 플래너 › 영역 관리 › 목표 그래프: `lib/ui/pages/planner/area_and_templates_views.dart` `_buildGoalGraphCanvas`, `_GoalGraphEdgesPainter` → 건드리지 않음
3. 이름만: `core/enum/app_enums.dart` `AnalysisSubTab.graph`('그래프 뷰'), `app_shell_scaffold.dart` 제목, `help_texts.dart` 도움말

### 확인 필요

- A-4 "현재 과목의 시간 체크"를 현재 과목 구간 기록(랩)으로 해석함.
- A-1 폰 가로(heightCompact)에서는 시계가 가용 영역을 채움(compact처럼). 시계 비율은 본문 폭이 아니라 창 크기 구간으로 판정.
- B-2 열 칸 수 기본은 모든 단위 3칸(예전 연 단위 4칸 → 3칸). 열마다 따로 정한 값은 좌측 상단 버튼을 누르면 지워지고 모두 같은 단계로.
- B-3 기준점 처음 값은 본문 맨 윗줄(0). 처음 열 때·오늘 버튼·단위 바꾸기는 그 날을 기준점 줄에 둔다. 점만 옮기면 내용은 그대로.
- C 구조 편집 옮기기: 기록은 노드 id를 가리켜 "재분류"(지난 기록도 새 경로)만 가능. 목업의 "지금부터 바꾸기"(지난 기록은 옛 경로)는 기록에 경로를 따로 남겨야 해서 보류. 영역(루트)은 옮기지 않고 끌어서 순서만. 새 부모 기간 밖이면 막고 스낵바 '옮길 곳의 기간 밖이라 옮길 수 없어요.'(새 문구).
- C 구조 편집에서 노드 이름 누르기 → 노드 상세는 목업에 있지만 노드 상세가 목표 그래프 노드(GoalNode)용만 있어 연결하지 않음.
- C 기간 템플릿 줄의 '적용 중/시작 전/끝남'은 목업 Templates의 상태 글자를 옮긴 것.
- D-1 분석에서 기간이 1주보다 길면 같은 그래프를 날마다 그리고, 묶음이 좁아 영역 막대를 다 놓을 수 없으면 전체 막대만 그림. 15일 이상이면 요일 글자를 숨김. '전체' 막대 색은 글자색(ink).
- D-2 영역 관리 '목표 그래프'(시퀀스 편집용)도 같은 방식으로 바꿀지.
- E "글자 쪽"을 아이콘 옆 이름이 보이는 넓은 미니 탭으로 해석함. 위 날짜 줄의 '오늘 남은 것 N'은 점이 아니라 남겨 둠.

### G 고정 px를 빼서 크기를 정하던 곳 (lib 전체 grep)

고친 곳
- `tracker_page.dart` 전체화면 시계: 화면 − 위 64 − 아래 132 − 옆 24×2 → 짧은 변 × 0.85.
- `analysis_page.dart` 그래프 뷰 캔버스 폭: `bodyWidth − 28`(목록 좌우 여백) → 여백을 밖에 두고 LayoutBuilder로 잰 폭. 처음 자리 반지름 `min(235, w/2 − 14)` → `w × 0.45`.
- `dashboard_page.dart` 위젯 칸 크기: `maxWidth − 28`(스크롤 좌우 여백) → 여백 안쪽에서 LayoutBuilder로 잰 폭 ÷ 열 수.

고치지 않은 곳
- `tracker_skeleton.dart` 일반 트래커 시계 칸(세로 `h − 여백 − 대상·옵션·조작 칸 높이 − 아래 최소 높이`, 가로 `w − 오른쪽 최소 폭`): 빼는 값은 여백이 아니라 TrackerSkeleton의 고정 높이 칸(모드끼리 같은 자리·같은 크기 규칙)이다. Flex로 바꾸면 남는 높이가 시계와 아래 영역 중 어디로 가는지가 바뀌어 배치 구조가 달라진다. 지시(일반 화면 배치는 바꾸지 마라)에 따라 둠. 시계 자체는 칸의 비율(compact 1.0, 그 밖 0.65)로 정한다. 확인 필요.
- `tracker_visuals.dart` PomodoroDiscWidget 원판 반지름 = 칸/2 − 26(또는 14): 빼는 값은 바깥 여백이 아니라 원판이 그리는 눈금·별 띠의 굵기(px)라 시계의 일부. 칸 크기는 비율로 정해짐.
- `nav_tab_bar.dart:109` 캡슐 폭(`maxWidth − 24`), `truncated_text_reveal.dart:150` 말풍선 폭, `standard_calendar_views.dart` 칸 페인터의 글자 자리, `grouped_bar_chart.dart`의 바닥선(`h − 0.5`·`h − 1`): 시계·원판·차트 크기가 아니라 내비·말풍선·그리기 위치라서 둠.
- `tracker_page.dart` 일반 화면 시계·시험 원형(`min(cons.maxWidth, cons.maxHeight)`): 이미 칸 비율이라 해당 없음.
