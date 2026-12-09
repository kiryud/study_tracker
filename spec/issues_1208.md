[공통 규칙]
- CLAUDE.md와 spec/ver.1.0.1/(최신) 문서·목업이 기준이다. 아래에 적지 않은 기능, 패널, 영역, 옵션을 새로 만들지 마라.
- 크기 구분(compact/medium/expanded)은 context_extensions.dart의 정의만 쓴다. 화면별로 숫자를 하드코딩하지 마라.
- 단계마다 flutter analyze, 관련 테스트, flutter build web을 통과시킨 뒤 커밋한다.
- 단계마다 compact, medium, expanded와 폰 가로(heightCompact)에서 overflow·레이아웃 에러가 없는지 확인한다.
- 지시가 모호하면 추측해서 만들지 말고 처리 결과 표에 "확인 필요"로 남겨라.
- 마지막에 spec/issues_1208.md 맨 아래에 항목별 처리 결과 표(처리/보류/확인 필요, 변경 파일, 커밋)를 붙여라.

──────────────── issues_queue_1208b (12/8 저녁 점검 대기열) ────────────────

## 먼저 읽어라 (이번 대기열에서 반복된 위반)
이번 항목들은 대부분 "규칙과 설계 문서가 이미 정해 둔 것을 코드가 안 따른 것"이다. 새 기능 요청이 아니다.
- 기준의 우선순위(이번 대기열, 사용자 확정): 이 대기열의 지시 > CLAUDE.md > spec/ver.1.0.1 "(최신)" 문서 3개 > 12/3 목업.
  12/3 목업은 사용자 지시로 이미 여러 곳이 바뀌어 낡았다. 목업을 근거로 지시를 되돌리거나, 지시에 없는 것을 목업대로 바꾸지 마라.
  지시와 목업이 다르면 지시대로 하고, 결과 표의 "목업과 다른 점" 줄에 적는다(이번 작업 뒤 사용자가 목업을 최신화한다).
  지시·CLAUDE.md·문서 어디에도 없는 기능·그림·문구·버튼은 만들지 말고 보고한다.
- 항목을 시작하기 전에 관련 설계 문서 문장(파일·행)을 찾아 spec/issues_1208.md에 옮겨 적고, 그 문장대로 만든다.
  문서와 이 지시가 다르면 이 지시가 우선이고, 문서와 코드가 다르면 코드를 고친다.
- 문서에 없는 걸 그려야 할 것 같으면(안내용 그림, 예시 데이터 등) 만들지 말고 보고한다.
- 선택 표시는 한 가지만 쓴다: 프라임 컬러 배경 + 흰 글씨. 체크·굵은 글씨·검정 배경을 겹치거나 따로 쓰지 않는다.
- 시드 데이터(assets/seed)와 사용자가 지금 입력하는 값을 같은 모양으로 섞어 보이지 않는다.
- 항목마다 끝나면 아래 "규칙 자체 점검"을 하고 결과 표에 "점검: 통과 / 위반 n건(내용)"을 적는다.

### 화면 확인 증거 (항목마다, 필수)
- 화면이 바뀌는 항목은 끝날 때 크롬(DEVICE_PREVIEW)에서 해당 화면을 폰 세로·태블릿 가로로 띄워 스크린샷을 spec/shots/<항목>_<설명>.png로 저장하고 커밋한다.
  지적된 상황을 그대로 재현한 화면이어야 한다(예: BA는 영역을 접은 상태, 노란 점을 첫 줄로 끈 상태, 1·3·7 누른 뒤).
- 결과 표에 스크린샷 파일 이름을 적는다. 스크린샷이 없으면 그 항목은 끝난 것이 아니다.

### 규칙 자체 점검 (항목마다)
1. 지시·설계 문서에 없는 요소를 추가하지 않았는가, 지시를 목업대로 되돌리지 않았는가
2. 라벨·버튼·칸 글자가 한 줄 + 말줄임인가(허용 구역만 AllowWrap)
3. 선택 표시가 프라임 배경 + 흰 글씨 하나뿐인가
4. 하드코딩(데이터 id·이름·수치·날짜·예시 문장, 상수 색·고정 px 빼기)이 없는가
5. 320/600/840/1280 폭·폰 가로·글자 배율 1.3에서 overflow가 없는가
6. 버튼 있는 창·시트는 버튼 고정 + 내용만 스크롤인가

──────────────── AV. AL 점검에서 나온 바로 고칠 것 ────────────────

## AV. AL 점검에서 나온 바로 고칠 것

- 대시보드 설정: 배치된 위젯 줄의 기본 끌기 손잡이(ReorderableListView 기본)를 끄고(buildDefaultDragHandles: false) 왼쪽 손잡이만으로 끈다. ×와 겹치지 않게.
- 대시보드 설정: "아래로 끌어내려 빼기"(뼈대 설계 (최신) 186행)를 만든다. 배치된 위젯을 배치되지 않은 구역으로 끌어 놓으면 빠진다.
- 캘린더·간트의 계획/기록 보기 칸: 켜진 칸의 굵은 글씨(w600)를 지우고 공통 SelectionStyle을 쓴다.
- 상수 색을 테마로: today_study_levels.dart MeasuringDot 빨강(0xFFE53935), infinite_calendar_view.dart anchorDotColor 노랑(0xFFF7C600) → AppColors(다크 테마 값 포함).
- 나에게 맞추기 4/8 하위 입력칸: Enter로 하위를 넣은 뒤에도 입력칸 포커스를 유지해 바로 다음 하위를 칠 수 있게.
- 위젯 테스트: 각 항목 1개 이상.

### AV 근거 문서
- 대기열 AV(이 지시가 우선): 대시보드 설정 기본 손잡이 끄고 왼쪽 손잡이만, "아래로 끌어내려 빼기", 캘린더·간트 계획/기록 칸 w600 제거 + SelectionStyle, MeasuringDot 빨강·anchorDotColor 노랑 → AppColors(다크 포함), 4/8 하위 입력칸 Enter 뒤 포커스 유지.
- 뼈대 설계 (최신) 189행(대기열 표기 186행) "위쪽: 배치된 위젯 목록. 드래그 핸들로 순서를 바꾸고, 아래로 끌어내리거나 X를 눌러 뺀다."
- 뼈대 설계 (최신) 190행 "아래쪽: 배치되지 않은 위젯."
- 대기열 "먼저 읽어라": "선택 표시는 한 가지만 쓴다: 프라임 컬러 배경 + 흰 글씨. 체크·굵은 글씨·검정 배경을 겹치거나 따로 쓰지 않는다."
- 점검 4: "하드코딩(…상수 색…)이 없는가".
- spec/audit_rules_1208.md 1·2·3·8·9행(AL 점검 결과)의 위치: dashboard_page.dart ReorderableListView, calendar_view_bar.dart segment, today_study_levels.dart MeasuringDot.color, infinite_calendar_view.dart anchorDotColor.
- CLAUDE.md "입력칸은 AppTextEditingController를 쓴다"(그대로 유지).

### AV 처리 결과
| 무엇 | 결과 |
|---|---|
| 대시보드 설정 손잡이 | ReorderableListView `buildDefaultDragHandles: false`. 왼쪽 gripVertical을 `ReorderableDragStartListener`로 감싸 손잡이 하나(26×40 누름 영역). 오른쪽 × 와 겹치지 않음 |
| 아래로 끌어내려 빼기 | 손잡이로 끌어 배치된 위젯 목록 아래(배치되지 않은 구역)에 놓으면 그 위젯이 빠진다. 놓은 위치는 페이지 Listener로 잰 포인터가 목록 아래 끝보다 아래인지로 판정. 목록 안에서 놓으면 순서만 바뀜 |
| 계획/기록 칸 | calendar_view_bar `segment`: w600 삭제, 바탕·글자는 `SelectionStyle.background/foreground`(캘린더·간트 공통 위젯) |
| 상수 색 | `AppColors.measuring`(라이트 #E53935, 다크 #FF6E6A), `AppColors.anchorDot`(라이트 #F7C600, 다크 #FFD54F) 추가, copyWith·lerp 포함. MeasuringDot·오늘 공부 시간 줄·∞ 노란 점이 테마 색을 씀 |
| 4/8 하위 입력칸 | FocusNode + `onEditingComplete: () {}` + 제출 뒤 requestFocus. Enter로 넣은 뒤 칸은 비고 포커스는 그대로 |
| 테스트 | test/av_fixes_test.dart 9개(손잡이 하나·순서 바꾸기, 끌어내려 빼기, 목록 안 놓기, 계획/기록 칸 굵기·색, 테마 색 라이트·다크, 노란 점 색, 4/8 포커스) |
| 검증 | flutter analyze 통과, flutter test 2408 통과, flutter build web 통과, chrome test/pure 191 통과 |
| 스크린샷 | spec/shots/AV_phone_portrait_dash_settings_grip.png, AV_tablet_landscape_dash_settings_grip.png, AV_phone_portrait_drag_down_dragging.png(끄는 중), AV_phone_portrait_drag_down_removed.png(놓은 뒤 '지난 기간 통계' 빠짐), AV_phone_portrait_calendar_show_cells.png, AV_phone_portrait_gantt_records_off.png, AV_tablet_landscape_calendar_records_off.png, AV_phone_portrait_onb4_focus_after_enter.png(근력·유산소를 Enter로 넣은 뒤 입력칸 포커스), AV_phone_portrait_dark_anchor_dot.png |
| 커밋 | cb180a5 |
| 순서 | 근거 문장을 구현 뒤, 테스트 전에 옮겨 적었다(순서 어김) |
| 확인 필요 | 끌어내려 놓을 자리에 따로 강조 표시(구역 테두리 등)는 지시·문서에 없어 만들지 않았다. 배치된 위젯이 많아 '배치되지 않은 위젯' 구역이 화면 아래에 있으면 화면 끝까지 끌어도 목록 안으로 판정될 수 있다(목록 자체 자동 스크롤 없음, × 는 그대로 있음) |
| 목업과 다른 점 | 목업 대시보드 설정의 끌기 표시 모양은 그대로(왼쪽 grip). 목업에 없는 것 추가 없음 |
| 문서와 다른 점 | 없음(뼈대 189행대로 됨. 대기열은 186행으로 적었으나 지금 문서에서는 189행) |
| 점검 | 통과(1 새 요소 없음 / 2 글자 변경 없음 / 3 계획/기록 칸 프라임+흰 글자 하나 / 4 상수 색 → AppColors, 다크 값 포함 / 5 layout_overflow 전 폭·1.3 통과 / 6 해당 창 변경 없음) |
