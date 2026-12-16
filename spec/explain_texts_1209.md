# 앱 화면의 설명 문구 목록 (2026-12-09)

사용자 지시: "화면별로 그런 거 싹 다 지워야 하니까 너 스스로 점검해 가지고 제거하도록 해."
기준(사용자 말): "내가 명시를 안 했는데 설명 끼워놓는 게 문제라고." / "네가 설명을 해도 되는 거는 … 사용자가 이렇게 확인을 해야만 한다라는 당위성이 있을 때 집어넣고 그 결과가 사용자한테 읽혔을 때 좋은 설명이 되는 건데"

코드에서 문자열을 검색해 뽑았다. 줄 번호는 커밋 c3b55cd 기준. 분류는 Claude가 했다(추측). 틀린 것은 번호로 알려 주면 옮긴다.

## 1. 지울 것 (사용자가 명시하지 않은 설명: 설계 문서 (최신) 3개에서 같은 문장을 찾지 못함)

### 대시보드
1. `pages/dashboard/dashboard_page.dart:515` — 한 번 더 누르면 등록
2. `pages/dashboard/dashboard_page.dart:516` — 눌러서 고르기 (${unreg.length}개)
3. `pages/dashboard/dashboard_page.dart:620` — 누르면 분석으로
4. `pages/dashboard/dashboard_page.dart:700` — 누르면 플래너 · 계획 편집
5. `pages/dashboard/dashboard_page.dart:767` — 미룬 것으로 세요 · 눌러서 처리
6. `pages/dashboard/dashboard_page.dart:902` — 누르면 분석으로 이동

### 트래커
8. `pages/tracker/tracker_page.dart:386` — 모양만 바뀌고 기록에는 영향이 없어요. 측정 중에도 바꿀 수 있어요.
10. `pages/tracker/tracker_page.dart:634` — 눌러서 대상 고르기 · 멈출 때 정해도 돼요
11. `pages/tracker/tracker_page.dart:2144` — 과목 노드에 제한 시간을 붙여 단일 시험 템플릿을 만들어요.
12. `pages/tracker/tracker_page.dart:2515` — 등록하면 플래너의 "한 일"이 돼요
14. `pages/tracker/tracker_page.dart:3022` — 눌러서 바꾸기
15. `pages/tracker/tracker_page.dart:3023` — 영역이나 계획을 고르면 플래너에 "한 일"로 등록돼요
16. `pages/tracker/tracker_page.dart:3512` — 플래너와 공유된 기록이라 고치면 양쪽에 반영돼요
17. `widget/common/node_picker_sheet.dart:357` — 아래 노드가 없어요. 이 노드로 고르거나 + 로 만들어요.
18. `widget/common/node_picker_sheet.dart:473` — 멈출 때 결과 창에서 골라도 돼요

### 플래너·영역 관리·템플릿
19. `pages/planner/planner_page.dart:617` — 그날 계획을 할 수 없었던 이유를 기간으로 남겨요. 지나간 날의 기록이라 계획은 바꾸지 않아요.
21. `pages/planner/planner_page.dart:884` — ${StudyDateUtils.formatMonthDayWeek(_startDay)}에 한 일을 남겨요. 시간을 빼면 무시간 "한 일"로 남아요.
22. `pages/planner/planner_page.dart:968` — 반복되는 한 주의 틀이에요. 미래에만 적용돼요.
24. `pages/planner/area_and_templates_views.dart:991` — 휴식 없이 한 바퀴 시간: N분 (집중 + 휴식 합산) 중 괄호 부분
26. `pages/planner/calendar_marks_editor.dart:684` — 그 날이 없는 달에는 표시하지 않아요.

### 리마인더
27. `pages/reminder/reminder_page.dart:942` — 정한 요일마다 하는 것이에요. 했는지와 수량만 남기고 시간은 남기지 않아요.
31. `widget/common/routine_quantity_sheet.dart:24` — 목표 ${routine.qtyGoal}${routine.qtyUnit}. 목표에 닿으면 했음으로 체크돼요.

### 분석
32. `pages/analysis/analysis_page.dart:623` — 기록 둘러보기 · 누르면 플래너의 그 날로
34. `pages/analysis/analysis_page.dart:1478` — 근거(스냅샷)와 생각을 원하는 만큼 중첩해 남길 수 있어요.

### 설정
35. `pages/settings/settings_pages.dart:203` — 정한 간격에 OS 푸시 알림
38. `pages/settings/settings_pages.dart:370` — 이 시각 전 기록은 전날로 계산
39. `pages/settings/settings_pages.dart:454` — 집중 시간 (기본값) 중 괄호 부분
40. `pages/settings/settings_pages.dart:462` — 휴식 시간 (기본값) 중 괄호 부분
41. `pages/settings/settings_pages.dart:475` — 휴식 없이 한 바퀴 (집중 + 휴식) 중 괄호 부분
42. `pages/settings/settings_pages.dart:959` — 이 기기(guest.db)에만 저장돼요. 로그인하면 지금까지의 기록이 계정에 합쳐져요.
43. `pages/settings/settings_pages.dart:999` — 처음에 했던 설정을 다시 해요
44. `pages/settings/settings_pages.dart:1023` — 이 프로필의 모든 데이터를 지워요
46. `pages/settings/settings_pages.dart:1239` — 자동 동기화는 없어요. 필요할 때 직접 올리거나 내려받아요.
48. `pages/settings/settings_pages.dart:1341` — 내보낸 DB 파일로 되돌리기


### 사용자가 12/9에 추가로 지우라고 한 종류 (빈 버튼의 "눌러서 …" 글자, 상시 범례)
45. `pages/settings/settings_pages.dart:1232` — 게스트는 서버와 동기화할 수 없어요. 로그인하면 쓸 수 있어요. 내보내기·가져오기는 게스트도 돼요. → 동기화 화면에 늘 떠 있는 상자(행동 없이 상시)
23. `pages/planner/area_and_templates_views.dart:608` — 영역은 드래그한 순서가 곧 우선순위예요. 각 노드마다 포모도로 집중·휴식 시간을 상속하거나 직접 지정할 수 있어요. → 사용자: "난 저런 말 한 적 없는데". 문장 자체가 틀림(드래그한 순서가 아니라 위에 있는 것이 우선).
49. `pages/tracker/tracker_page.dart:1620` — 눌러서 시험 템플릿 만들기
50. `pages/tracker/tracker_page.dart:1620` — 눌러서 시험 고르기
51. `pages/tracker/tracker_page.dart:2514` — 앱이 꺼져서 끝 시간이 비어 있어요 · 눌러서 고치기 → "· 눌러서 고치기" 부분만
52. `pages/analysis/analysis_page.dart:1097` — 실선: 계층 · 파란선: 동일 · 점선: 연관
55. `pages/analysis/analysis_page.dart:1627` — 생각을 적어요

### 설계 문서에 규칙으로 적혀 있는 것 (사용자 12/9: 화면에 두지 않고 안내로 보낸다. 문장은 ?·첫 진입 안내를 만들 때 재료로 쓴다)
7. `pages/tracker/tracker_page.dart:216` — 모양만 바뀌고 기록에는 영향이 없어요. 서식과 꾸미기는 설정에서 더 다뤄요.
13. `pages/tracker/tracker_page.dart:2874` — 시험 시간은 같은 노드에 기록되지만 공부 시간으로 세지 않아요.
20. `pages/planner/planner_page.dart:693` — ∞ 보기에서는 특이사항 열에 그 기간만큼 세로로 이어서 쓰여요. 사유가 있어도 달성률 분모에서는 빠지지 않아요.
25. `pages/planner/area_and_templates_views.dart:1473` — 템플릿은 초깃값이라 미래에만 적용돼요. 그 주만 바꾸기와 직접 세운 계획은 템플릿을 고쳐도 남아요.
28. `pages/reminder/reminder_page.dart:944` — 지금 등록하면 복습 간격마다 다시 알려 드려요. 내가 보고 알아볼 수 있으면 무엇이든 괜찮아요.
29. `pages/reminder/reminder_page.dart:945` — 할 일을 적어요. 기한을 넣으면 플래너의 계획이 돼요.
30. `pages/reminder/todo_plan_sheet.dart:80` — 기한을 정하면 플래너의 계획(투두)이 돼요. 리마인더와 플래너 양쪽에서 보이고, 어느 쪽에서 체크해도 같은 기록이에요.
33. `pages/analysis/analysis_page.dart:1242` — 노드를 누르면 설명이 나와요. 여기서는 보기만 하고, 고치는 곳은 영역 관리예요.
36. `pages/settings/settings_pages.dart:222` — 프로필의 동기화 화면 · 내보내기·가져오기 포함
37. `pages/settings/settings_pages.dart:236` — 기간 템플릿·날짜 항목·D-day
47. `pages/settings/settings_pages.dart:1326` — 내 SQLite DB(…)의 내용을 파일로 저장

## 2. 남기는 것 (사용자 행동으로 나오는 설명)

53. `pages/planner/area_and_templates_views.dart:1090` — ${g.sources.length}개 중 ${g.requiredCount}개가 끝나야 다음으로 갈 수 있어요. 지금 $cnt개 충족. → 목표 그래프에서 관문을 눌렀을 때 나오는 상세 안
54. `pages/planner/views/infinite_calendar_view.dart:747` — 주 단위에서만 접어요 → 막힌 접기 버튼에 마우스를 올리거나 길게 눌렀을 때 나오는 툴팁
56. `widget/common/help_sheet.dart:9` — 현재 보고 있는 화면의 사용 방법을 안내해요.

## 3. 남기는 종류
- 막힌 이유·오류: "측정 중에는 바꿀 수 없어요", "끝이 시작보다 뒤여야 해요" 등
- 삭제·초기화 등 경고 창 본문: 사용자가 명시한 것 (12/9 말씀)
- 스낵바 문구: 사용자가 명시한 것 (12/9 말씀). 예: tracker_page.dart:544 "지금 재고 있는 대상이에요."(처음에 지울 것으로 잘못 넣었다가 뺌)
- 빈 상태: "오늘 복습이 없어요", "알림이 없어요" 등
- 값·상태를 보여 주는 글자: "하루 평균 N분", "N/M 했음", "N일 · 약 N주" 등
- ? 도움말(help_texts.dart), 안내 말풍선, 나에게 맞추기 화면의 문장

이 종류도 지워야 하면 종류 이름으로 알려 주면 된다.
