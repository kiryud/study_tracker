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
- 기준: CLAUDE.md, spec/ver.1.0.1의 "(최신)" 문서 3개, 12/3 목업. 이 셋에 없는 기능·그림·문구·버튼을 만들지 마라.
- 항목을 시작하기 전에 관련 설계 문서 문장(파일·행)을 찾아 spec/issues_1208.md에 옮겨 적고, 그 문장대로 만든다.
  문서와 이 지시가 다르면 이 지시가 우선이고, 문서와 코드가 다르면 코드를 고친다.
- 문서에 없는 걸 그려야 할 것 같으면(안내용 그림, 예시 데이터 등) 만들지 말고 보고한다.
- 선택 표시는 한 가지만 쓴다: 프라임 컬러 배경 + 흰 글씨. 체크·굵은 글씨·검정 배경을 겹치거나 따로 쓰지 않는다.
- 시드 데이터(assets/seed)와 사용자가 지금 입력하는 값을 같은 모양으로 섞어 보이지 않는다.
- 항목마다 끝나면 아래 "규칙 자체 점검"을 하고 결과 표에 "점검: 통과 / 위반 n건(내용)"을 적는다.

### 규칙 자체 점검 (항목마다)
1. 목업·설계 문서에 없는 요소를 추가하지 않았는가
2. 라벨·버튼·칸 글자가 한 줄 + 말줄임인가(허용 구역만 AllowWrap)
3. 선택 표시가 프라임 배경 + 흰 글씨 하나뿐인가
4. 하드코딩(데이터 id·이름·수치·날짜·예시 문장, 상수 색·고정 px 빼기)이 없는가
5. 320/600/840/1280 폭·폰 가로·글자 배율 1.3에서 overflow가 없는가
6. 버튼 있는 창·시트는 버튼 고정 + 내용만 스크롤인가

──────────────── AF. 한글 조합 중 밑줄 제거 ────────────────

## AF. 한글 조합 중 밑줄 제거
- 한글을 입력할 때 조합 중인 글자(composing 구간)에 밑줄이 그려진다. 앱의 모든 입력칸에서 이 밑줄을 없앤다.
- TextEditingController를 상속한 공통 컨트롤러(예: AppTextEditingController)를 만들고, buildTextSpan에서 withComposing을 false로 넘긴다.
  조합 자체(IME 입력, 글자 확정)는 건드리지 않는다.
- lib 전체의 TextEditingController(...) 생성을 모두 이 컨트롤러로 바꾸고 바꾼 파일 목록을 보고한다.
  controller 없이 쓰는 TextField·TextFormField에도 이 컨트롤러를 넣는다.
- CLAUDE.md "지켜야 할 것"에 "입력칸은 AppTextEditingController를 쓴다" 한 줄을 추가한다.
- 웹(크롬)과 안드로이드에서 한글 입력 시 밑줄이 없는지, 글자가 깨지거나 두 번 입력되지 않는지, 커서 위치가 맞는지 확인한다.
- 위젯 테스트: composing 범위가 있는 값에서 buildTextSpan 결과에 underline이 없는지.

### AF 근거 문서
- 설계 문서 (최신) 3개·목업에는 입력칸의 조합 밑줄을 다루는 문장이 없다(검색어: 밑줄, 조합, 입력칸). 근거는 이 대기열 지시뿐이다.
- CLAUDE.md "지켜야 할 것": 이 항목에서 "입력칸은 AppTextEditingController를 쓴다"를 추가한다.

### AF 처리 결과

| 항목 | 결과 | 변경 파일 | 커밋 |
|---|---|---|---|
| 공통 컨트롤러 | `AppTextEditingController`(`buildTextSpan`에서 `withComposing: false`). 조합 범위 값·IME 입력·커서는 건드리지 않음 | lib/ui/widget/common/app_text_controller.dart(새 파일) | ff79295 |
| 바꾼 곳 | `TextEditingController(...)` 생성 45곳, 13파일: pomodoro_pair_editor.dart, date_time_range_fields.dart, node_picker_sheet.dart, settings_pages.dart, analysis_page.dart, onboarding_page.dart, auth_pages.dart, area_and_templates_views.dart, planner_page.dart, calendar_marks_editor.dart, todo_plan_sheet.dart, reminder_page.dart, tracker_page.dart | 위 13파일 | ff79295 |
| controller 없던 입력칸 | 3곳(`initialValue`만 쓰던 TextFormField): 회고 생각 칸(analysis_page.dart), 스톱워치 구간 이름(tracker_page.dart), 시험 랩 이름(tracker_page.dart). 컨트롤러를 만들어 쥐고 정리하는 `AppTextControllerHost`로 감쌈 | analysis_page.dart, tracker_page.dart | ff79295 |
| CLAUDE.md | "지켜야 할 것"에 "입력칸은 AppTextEditingController를 쓴다." 추가 | CLAUDE.md | ff79295 |
| 테스트 | test/app_text_controller_af_test.dart: 조합 범위가 있는 값에서 기본 컨트롤러는 밑줄이 있고 새 컨트롤러는 없음(글자·조합 범위는 그대로), 입력칸에 그려진 글자도 밑줄 없음, lib 전체에 기본 컨트롤러 생성·controller 없는 TextField/TextFormField가 없는지 소스 검사(다음에 새로 생겨도 잡힘) | test | ff79295 |
| 크롬 확인 | 투두 이름 칸에 크롬 IME 조합 명령으로 'ㅎ→하→한' 확정, 'ㄱ→그→글' 조합 중 화면 캡처, 영문 입력 뒤 커서를 두 칸 앞으로 옮겨 '마' 조합·확정. 조합 중 밑줄 없음, 결과 '한글 마ab'(두 번 입력 없음), 커서 4(맞음) | — | — |
| 안드로이드 | 확인 못 함(이 환경에 기기·에뮬레이터 없음). 코드는 그리기만 바꾸므로 플랫폼별 차이는 없을 것으로 보나 실제 확인은 남음 | — | — |

점검: 통과(1 새 요소 없음, 2 글자 변화 없음, 3 선택 표시 무관, 4 하드코딩 없음, 5 그리기만 바뀌어 배치 변화 없음·전체 overflow 테스트 통과, 6 무관)
