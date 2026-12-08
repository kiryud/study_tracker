

──────────────── X. 앱 전용 일시 고르기 창 (대기열) ────────────────

X. 앱 전용 일시 고르기 창 (T와 붙여서)

- 앱에 한국어 지역화를 켠다(flutter_localizations, localizationsDelegates, supportedLocales: ko). 남는 기본 위젯 문구도 한국어가 되게 한다.
- showDatePicker / showTimePicker를 쓰는 곳(현재 7곳)을 모두 앱 전용 '일시 고르기' 창 하나로 바꾸고, 바꾼 목록을 보고하라.
  · 달력은 설정의 주 시작 요일(weekStartDay)부터 시작하고, 빨간 날 규칙(AppState.isRedDay: 토·일·공휴일·대체공휴일 설정)을 따른다.
  · 날짜와 시각을 한 창에서 고른다(T 규칙: 일시 하나로 반환). 날짜만 필요한 곳(종일 계획, 노드 기간)은 시각 부분을 숨기는 옵션으로 쓴다.
  · 시각은 하루 시작 시간(dayStartTime) 기준 하루 안에서 고르되, 다음 날로 넘어가는 시각도 고를 수 있다.
  · 문구는 한국어. 버튼은 [취소][확인]이고 CLAUDE.md 창 규칙(버튼 고정)을 따른다.
  · 오늘 표시, 고른 날 표시 색은 앱 테마를 따른다.
- compact·폰 가로에서 창이 잘리지 않게 한다(폰 가로는 달력과 시각을 좌우로 둔다).
- T-3의 입력 화면들은 이 창을 쓴다.
- 위젯 테스트: 주 시작 월요일 반영, 빨간 날 표시, 다음 날로 넘어가는 시각 선택.

### X 바꾼 곳 (showDatePicker 7곳, showTimePicker 0곳)
1. 분석 '보기 만들기' 시작·끝 날(`analysis_page.dart` pickDay) → `pickAppDate`
2. 분석 회고 날짜(`analysis_page.dart` 회고 작성) → `pickAppDate`
3. D-day 기준일(`calendar_marks_editor.dart`) → `pickAppDate`(제목 '기준일')
4. 플래너 입력의 기간 시작·끝 날·기간 템플릿 날(`planner_page.dart` _pickDay) → `pickAppDate`(제목 '시작 날짜'·'끝 날짜')
5. 노드 기간(`node_period_card.dart`) → `pickAppDate`(제목 = 칸 이름)
6. 시작·끝 일시 칸(`date_time_range_fields.dart`, T-3: 기록 고치기·플래너 기록·일정식·시각 정한 계획) → `pickAppDateTime`(날짜 + 시각)
7. 투두 기한 정하기(`todo_plan_sheet.dart`) → `pickAppDate`

──────────────── X 처리 결과 ────────────────

| 항목 | 결과 | 변경 파일 | 커밋 |
|---|---|---|---|
| X 지역화 | 처리: `flutter_localizations` 추가, `MaterialApp`에 `GlobalMaterialLocalizations.delegates`, 지원 언어 한국어 하나(DevicePreview 언어가 없으면 ko_KR). 기본 위젯 문구(뒤로 가기·메뉴 등 툴팁)가 한국어 | pubspec.yaml, main.dart | 25bb8f4 |
| X 창 | 처리: `app_date_time_picker.dart`의 `pickAppDate`(날짜만 → 날짜 번호)·`pickAppDateTime`(날짜 + 시각 → 일시 하나). 달력은 설정의 주 시작 요일부터, 요일 머리·날짜 숫자는 `isRedDay`(토·일·공휴일·대체공휴일 설정)로 빨강, 오늘은 프라임 색 고리, 고른 날은 프라임 색 채움. 시각은 고른 하루의 하루 시작 시각부터 24시간: 시 바퀴는 하루 시작 시부터 돌고, 하루 시작보다 이른 시에는 '(다음 날)'을 붙임. 위 줄에 고른 실제 일시(자정을 넘기면 다음 날짜). 1분 단위(분 바퀴). 버튼 [취소][확인]은 고정, 내용만 밀림. 가로가 더 긴 창에서 시각까지 고르면 달력 왼쪽·시각 오른쪽, 달력 칸 높이는 남는 높이를 6주로 나눔. 판단: 시작·끝 일시 칸은 날짜 버튼이 이 창(날짜 + 시각)을 열고, 옆의 'HH:MM' 칸은 직접 적기용으로 남김(1분 단위 빠른 입력). 날짜 범위 제한(예전 ±100년)은 두지 않음(앞뒤 달로 끝없이 넘김) | app_date_time_picker.dart, date_time_range_fields.dart, analysis_page.dart, calendar_marks_editor.dart, planner_page.dart, node_period_card.dart, todo_plan_sheet.dart, study_date_utils.dart(쓰지 않게 된 pickerBounds 삭제) | 25bb8f4 |
| X 확인 | 처리: test/date_time_picker_x_test.dart(주 시작 월요일 → 일요일로 바꾸면 머리 순서 바뀜, 일요일·공휴일 빨강·평일 아님, 하루 시작 04:00에서 01:30(다음 날) 고르면 끝 날짜가 다음 날, 320×700·844×390·1280×800 배율 1·1.3에서 예외 없고 버튼·바퀴가 화면 안, 가로 창은 시각이 달력 오른쪽). T 테스트의 날짜 고르기 도우미를 새 창으로. 크롬 1200에서 기록 입력의 끝 일시 창 확인 | test | 25bb8f4 |
