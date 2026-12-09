# 규칙 위반 훑기 (N3)

조사 기록(결정 아님), 2026-12-10

- 대상 규칙: CLAUDE.md '지켜야 할 것'과 '데이터'. 앱 코드는 커밋 2e2880f 기준, 경로는 `frontend/study_tracker/lib/` 아래. 스크린샷은 `spec/shots/catalog/`.
- 시작할 때 커밋 안 된 코드 변경: `lib/ui/pages/planner/views/infinite_calendar_view.dart`, `test/infinite_ba_test.dart`(이 세션이 하다 만 수정. `spec/night_1210_wip_mid_name_span.patch`로 옮기고 커밋 상태로 되돌린 뒤 조사함).
- 방법: 코드 검색 + N1 스크린샷. 고친 것은 없다.
- 한계: 스크린샷 771장 가운데 이 세션이 직접 열어 본 것은 10장이다(이 조사를 할 때는 6장). 그래서 "눈으로 봐야 아는 규칙"(회색 처리가 어울리는지, 같은 역할 요소의 자리·크기, 버튼 고정)은 대부분 확인하지 못했고 아래에 "확인 못 함"으로 적었다. 위반이 없다는 뜻이 아니다.

## 1. 확인된 것 (코드나 스크린샷으로 사실 확인)

| 규칙 | 어디 | 화면 / 스크린샷 | 무엇이 어긋났나 |
|---|---|---|---|
| 설명은 ?·첫 진입 두 곳에만("그래프 뷰 범례를 상시 설명하고 있을 필요 없어요") | `ui/pages/planner/area_and_templates_views.dart`의 `goal_legend`, `goal_legend_seq`, `goal_legend_border` | 영역 관리 › 목표 그래프 / `planner_areas_phoneP_seed.png` | 그래프 아래에 "시퀀스 (선행 조건)", "점선 테두리: 선행 미충족" 범례 글자가 늘 보임 |
| 상시 설명 금지 / 12/9 "'누르면 분석으로' 삭제" | `ui/pages/dashboard/dashboard_page.dart:888` | 대시보드 통계 위젯 / `dashboard_all_widgets_*` | '누르면 분석으로 이동' 문장이 위젯 안에 늘 보임(일주일 기록에서는 지워졌고 이 위젯에 남음) |
| 상시 설명 금지 | `ui/pages/reminder/reminder_page.dart:124` | 리마인더 › 투두 줄 부제 / `reminder_todo_*_seed.png` | 기한 있는 투두마다 '… · 플래너에도 보여요'가 늘 붙음(기한 날짜는 값, 뒤 문장은 설명) |
| 상시 설명 금지 | `ui/pages/planner/area_and_templates_views.dart:1223` | 영역 관리 › 노드 상세 | 진도가 다 찼을 때 '진도가 끝까지 갔어요. 끝났는지는 직접 정해요.'가 계속 보임(행동으로 뜨는 것이 아니라 상태가 그런 동안 상시) |
| 안내는 이전/스킵/다음 (decisions 안내 줄) | `ui/widget/common/coachmark.dart:258, 272` | 처음 사용 안내 | '건너뛰기', '다음'만 있고 '이전'이 없음 |
| 좁아져도 요소를 다음 줄로 내리지 않는다 / 칩·짧은 항목 묶음은 Wrap 대신 ChipRow | `ui/widget/chart/grouped_bar_chart.dart:220` `Wrap(key: bar_legend)` | 대시보드 일주일 기록, 분석 날짜별 시간 / `analysis_views_phoneP_seed.png`, `dashboard_main_phoneP_seed.png` | 범례가 폭이 모자라면 두 줄로 내려감(스크린샷에서 '수능…' 줄과 '운동… 영역 없음…' 줄 두 줄) |
| 화면·로직 코드에 id를 박지 않는다 / id로 분기 금지 | `ui/pages/dashboard/dashboard_page.dart:700` `id == 'miss'`, 같은 파일 `switch (id)`의 `'rev'`, `'miss'`, `'areas'` 등, 카탈로그 `:47~172` | 대시보드 위젯 | 위젯 종류를 글자 id로 분기. (사용자 데이터 id가 아니라 위젯 종류 id라서 규칙이 겨냥한 것과 같은지는 아래 "판단 필요") |
| 같은 것 | `ui/pages/analysis/analysis_page.dart:1145, 1155` `n.id == 'root'` | 분석 › 그래프 뷰 | 그래프의 가상 뿌리 노드를 글자 'root'로 구분 |
| 사용자 데이터는 상태에 두고 SQLite에 저장(데이터 소유 말씀과 함께) | `feature/local/service/sqlite_service.dart:61` | — | 규칙 글자대로는 지켜짐(`app_store`). 다만 한 칸에 JSON 하나라 "다른 도구로 열어 쓴다"는 말씀과는 다름(N2 2번, N6) |
| 설계 문서에 있는 기능을 빼지 않는다 | `feature/local/provider/app_state_provider.dart`(연결을 만드는 함수 없음) | 영역 관리 | 노드 연결(같은 것·연관·선행)과 목표 그래프 노드·관문을 만드는 입력이 없음. 시드에만 있음(`spec/input_inventory_1209.md` N1·N2, 이번에 코드로 다시 확인) |
| 목업·설계에 없는 것을 넣지 않는다 | `core/extensions/context_extensions.dart:128~162` 스낵바의 `actionLabel`/`onAction`('되돌리기' 등 액션 1개) | 공통 | 쓰는 곳이 없음(검색 0건). 되돌리기 스낵바를 쓰지 않기로 한 뒤 남은 죽은 코드 |

## 2. 검색에서 위반이 나오지 않은 규칙 (이 방법으로는 0건)

| 규칙 | 확인한 방법 | 결과 |
|---|---|---|
| 그림자 금지 | `BoxShadow`, `elevation`, `Shadow(`, `MaskFilter` 검색 | 남은 것은 사용자가 남기라고 한 예외뿐: 시험 지금 과목 점(`ui/pages/tracker/tracker_page.dart:2075`), 포모도로 원판 아우라·별(`ui/pages/tracker/widgets/tracker_visuals.dart:269, 388, 418`). 테마는 그림자 색 투명 |
| 토스트 금지, 되돌리기 스낵바 금지 | `Toast`, `SnackBarAction` 사용처 검색 | 사용 0건(정의만 남음, 위 표 마지막 줄) |
| 창 크기 구간은 context_extensions 한 곳 | 600/840/1280 등과 폭 비교 검색 | 다른 파일 0건 |
| '오늘'·지금은 AppClock | `DateTime.now()` 검색 | `lib` 0건 |
| 입력칸은 AppTextEditingController | `TextEditingController(` 검색 | 다른 사용 0건 |
| 한 줄 + 말줄임 | `maxLines: 2` 이상 검색 | 2곳(`ui/pages/analysis/analysis_page.dart:1642`, `ui/pages/planner/planner_page.dart:650`). 둘 다 사용자가 쓴 긴 글·여러 줄 입력칸인지는 확인 못 함. 테스트(`test/layout_overflow_test.dart`)가 허용 구역 밖 두 줄 글자를 잡으며 통과 중 |
| overflow | N1에서 584칸 그리기 예외 수집 | 0건(390×844, 844×390, 820×1180, 1280×800, 글자 배율 1.0만. 320 폭과 배율 1.3은 기존 테스트가 따로 봄) |
| 선택 표시 = 프라임 채움 + 흰 글자 | 칩 테마 `app/theme/selection_style.dart:41~42`(채움, 체크 표시 끔), 스크린샷 4장 | 본 화면(하단 내비, 레일, 미니 탭, ∞ 단위, 복습 종류 칩)은 일치. 메뉴·고르기 목록·시트 안 선택은 못 봄 |
| 시계·차트 크기에서 고정 px 빼기 금지 | 트래커·차트 폴더에서 `maxWidth - 숫자` 꼴 검색 | 0건(다른 꼴의 계산은 못 봄) |

## 3. 판단 필요 (갈리는 것. 하나를 고르지 않음)

| 무엇 | 어디 | 갈래 |
|---|---|---|
| 경고 문장 '다른 기록과 겹쳐요. 저장은 돼요.' | `ui/pages/planner/planner_page.dart:521`, `ui/pages/tracker/tracker_page.dart:3513` | 가: 사용자가 겹치는 시간을 넣은 행동에 따라 뜨는 것이라 허용. 나: 명시하지 않은 설명이라 삭제 또는 저장 때 스낵바로 |
| '하위 …의 기간이 이 기간 밖에 있어요.' | `ui/pages/planner/views/node_period_card.dart:95` | 가: 기간을 넣는 중에 뜨는 경고라 허용. 나: 상태가 그런 동안 늘 보이면 상시 설명 |
| '앱이 꺼져서 끝 시간이 비어 있어요' | `ui/pages/tracker/tracker_page.dart:2381` | 12/9 목록 51번은 "· 눌러서 고치기 부분만" 지우기로 했고 그 부분은 없어짐. 남은 문장이 값(상태)인지 설명인지 |
| 분석 그래프 뷰 선택 패널의 '완성도 … · 최근 n일 …', '영역 관리로 왔어요. 노드 상세에서 고칠 수 있어요.' | `ui/pages/analysis/analysis_page.dart:1225, 1250` | 가: 노드를 누른 행동 뒤에 나오는 것(1250은 스낵바일 가능성, 확인 못 함). 나: 설명 문구 |
| 대시보드 계획 위젯 문장 '다음 주 모든 영역에 계획이 있어요.' 등 | `ui/pages/dashboard/dashboard_page.dart:684, 1252` | 가: 위젯이 보여 주는 값. 나: 삭제하기로 한 "습관 권유"와 같은 종류. 위젯은 다시 만들 대상이라 지금 판단할 필요가 없을 수도 있음 |
| 시각 휠이 화면에 펼쳐진 채 놓인 곳 | `ui/pages/settings/settings_pages.dart:356, 764`, `ui/pages/auth/onboarding_page.dart:497`, `ui/pages/planner/planner_design_page.dart:114` | 가: "기본적으로 휠이 펼쳐져 있는 경우는 존재하지 않는다"에 어긋남. 나: 같은 날 "시간 휠을 사용하는 공간에는 위아래를 살짝 비워둔 상태에서 시작"이라 했으므로 시각 휠은 놓여 있어도 됨 |
| 위젯 종류·가상 노드를 글자 id로 분기 | `dashboard_page.dart:700` 등, `analysis_page.dart:1145` | 가: 규칙은 사용자 데이터 id를 박지 말라는 것이라 해당 없음. 나: 글자 대신 enum·타입으로 바꿔야(코드 품질 쪽) |
| 옅은 회색 채움(`c.surf2`) 약 26곳 | 많은 순: `ui/pages/tracker/tracker_page.dart` 7, `ui/pages/planner/area_and_templates_views.dart` 3, `ui/pages/analysis/analysis_page.dart` 3, `pomodoro_cycle_bars.dart` 2, `settings_pages.dart` 2, `reminder_page.dart` 2, `onboarding_page.dart` 2, 그 밖 1씩 | "카드 구역 안쪽이 회색인 건 상관이 없어"와 "옅은 채움도 포함이야" 사이에서, 곳마다 밑에 무엇이 깔렸는지 눈으로 봐야 함. 이 세션은 곳마다 보지 못함. 12/9 목록 `spec/gray_fills_1209.md`와 견줘 줄어든 수도 세지 못함 |
| ∞ 보기 가운데 단계 접기 칸 아래 빈 칸 | `ui/pages/planner/views/infinite_calendar_view.dart`(2e2880f) | "빈 칸을 만들지 말고 병합"(12/8)에 어긋나 보임. 가: 그 칸에 그 단계의 기간을 이름 세로로 그린다(엑셀 레퍼런스 모양, 하다 만 패치가 이것). 나: 가운데 단계의 접기 칸 자체를 없애고 머리 두 번 누르기로만 접는다(설계 문서 '가로 접기'). 다: 주차 줄을 되살린다(12/10에 사용자가 "수능이 두 줄"이라 한 모양) |

## 4. 확인 못 함 (방법이 없었거나 시간상 안 함)

- 같은 페이지의 칸·모드끼리 같은 자리·같은 크기(트래커 골격 등): 기존 테스트(`test/tracker_skeleton_test.dart`)가 통과한다는 것만 안다.
- 버튼이 있는 창·시트에서 버튼 고정, 내용만 스크롤: 창·시트 대부분을 찍지 못함(N1 "찍지 못한 화면").
- 안전 영역 인셋: 스크린샷은 인셋 0.
- 말줄임 글자 길게 누르기로 전체 보기: 테스트 통과만 확인.
- Row 안 글자가 Flexible/Expanded인지 전수 검사: 안 함(overflow 예외 0건으로 간접 확인).
- 어두운 테마에서의 회색·대비: 안 찍음.
- "목업과 설계 문서에 없는 기능·버튼·문구" 전수 대조: 안 함. 화면 글자 전체를 설계 문서 3개와 한 줄씩 견주는 일은 이번에 하지 못했다.

## 숫자
- 확인된 것 11곳(1번 표), 판단 필요 9묶음(3번 표), 검색 0건 규칙 9개(2번 표).
