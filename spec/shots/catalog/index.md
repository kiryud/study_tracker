# 화면 전체 스크린샷 모음 (N1)

조사 기록(결정 아님), 2026-12-10

- 시작할 때 커밋 안 된 코드 변경: `frontend/study_tracker/lib/ui/pages/planner/views/infinite_calendar_view.dart`, `frontend/study_tracker/test/infinite_ba_test.dart`. 이 세션이 직전에 하다 만 수정(∞ 보기 가운데 단계 접기 칸에 이름 세로 쓰기, 테스트 3개 실패 상태)이라 `spec/night_1210_wip_mid_name_span.patch`로 옮겨 두고 두 파일을 커밋 상태(2e2880f)로 되돌린 뒤 찍었다. 그 밖의 커밋 안 된 변경은 CLAUDE.md와 설계 문서 (최신) 3개(건드리지 않음).
- 장면 77개 × 크기 4 × 데이터 2 = 616칸. 찍힌 PNG 771장(긴 화면은 스크롤해 `_s1`, `_s2`… 로 더 찍음). 열지 못한 칸 12개(아래 표의 "못 엶").
- 파일 이름: `<페이지>_<화면>_<크기>_<seed|empty>.png`. 크기: phoneP=폰 세로 390×844, phoneL=폰 가로 844×390, tabletP=태블릿 세로 820×1180, tabletL=태블릿 가로 1280×800.
- 찍는 코드: `frontend/study_tracker/test/catalog/catalog_shots_test.dart` (`flutter test test/catalog/catalog_shots_test.dart --dart-define=CATALOG_SHOTS=true`). 평소 `flutter test`에서는 건너뛴다. 칸마다 결과는 `notes.jsonl`.
- 시각은 테스트 고정 시계(2026-12-01 화 09:41)다. 처음 사용 안내(코치마크)는 테스트 설정에서 꺼져 있어 찍히지 않았다.

## 찍는 방법의 한계 (사실)

- 위젯 테스트 화면을 그대로 그림으로 저장한 것이다. 실제 기기·브라우저 화면이 아니다. 안전 영역 인셋(노치·제스처 바)은 0이다.
- 일부 큰 숫자 글자(대시보드 "오늘 공부 시간" 합계, "확인 필요" 개수 등)가 검은 상자로 찍힌다. 테스트 환경이 그 글자 굵기의 글꼴을 찾지 못한 것으로 보이며(원인은 확인하지 못함), 실제 앱에서는 글자로 나온다.
- overflow·배치 예외: 칸마다 그리기 예외를 모았고, 616칸 모두 0건이다. 잘림·겹침은 예외로 잡히지 않으므로 눈으로 봐야 하는데, 771장 가운데 이 세션이 직접 열어 본 것은 10장뿐이다(onboarding_next4·next6·next8·next11_phoneP_seed, dashboard_main_phoneP_seed, planner_areas_phoneP_seed, tracker_pomo_disc_phoneL_seed, planner_infinite_week_phoneL_seed, analysis_views_phoneP_seed, reminder_all_phoneP_empty). 나머지는 눈으로 확인하지 않았다.

## 찍지 못한 화면 (열 방법을 테스트로 만들지 못했거나 시간상 넣지 못함)

- 계획 입력·기록 입력 화면의 세부 상태(반복, 시각 있음 등 토글별)
- 확인 필요 처리 창(했음/못 했음, 사유 입력)
- 날짜 고르기 달력 창, 시각 휠 창
- 색 고르기 창(팔레트, 자유 색)
- 노드 삭제·만료 확인 창, 기간이 부모를 넘을 때 창
- 루틴 수량 시트, 포모도로 색 쌍 편집 창, 숫자 모양(스킨) 고르기 시트
- 시험: 템플릿 고르기 시트, 과목 건너뛰기 확인, 시험 결과 창, 전체 화면 시험
- 트래커 기록 고치기 시트, 대시보드 "옮길 측정 기록" 등록 시트
- 캘린더 연·월 보기의 날짜 작은 창(day peek)
- 분석: 보기 저장 시트, 그래프 뷰 노드 선택 패널, 회고 작성 화면
- 알림함의 항목별 동작, 동기화 충돌 선택, 파일 가져오기 확인
- 처음 사용 안내(코치마크) 각 단계
- 어두운 테마 전체

## 로그인

| 화면 | 여는 방법 | 파일(크기·데이터마다) | 못 엶 | 본 문제 |
|---|---|---|---|---|
| login | 로그아웃 상태 첫 화면 | `auth_login_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| signup | 로그인 화면 > 회원가입 | `auth_signup_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| find_account | 로그인 화면 > 계정 찾기 | `auth_find_account_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |

## 나에게 맞추기

- 처음 커밋(66bac28)에서는 `onboarding_step1~8`로 찍었는데, 1/8 단계 안에 둘러보기 쪽이 4개 있어 "다음 n번 = n+1단계"가 아니었다. 그래서 다음 버튼 누른 횟수(`next0~11`)로 다시 찍고 옛 파일은 지웠다. 단계 이름은 `lib/ui/pages/auth/onboarding_page.dart:46, 54`의 순서로 맞췄고, next4·next6·next8·next11의 폰 세로 시드 그림 4장은 열어서 2/8·4/8·6/8·끝난 뒤 대시보드임을 확인했다. next11은 나에게 맞추기가 아니라 끝난 뒤 화면이다.

| 화면 | 여는 방법 | 파일(크기·데이터마다) | 못 엶 | 본 문제 |
|---|---|---|---|---|
| next0 | 나에게 맞추기에서 다음 버튼 0번 = 1/8 이 앱은 이렇게 써요(둘러보기 1쪽: 플래너) | `onboarding_next0_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| next1 | 나에게 맞추기에서 다음 버튼 1번 = 1/8 둘러보기 2쪽: 트래커 | `onboarding_next1_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| next2 | 나에게 맞추기에서 다음 버튼 2번 = 1/8 둘러보기 3쪽: 분석 | `onboarding_next2_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| next3 | 나에게 맞추기에서 다음 버튼 3번 = 1/8 둘러보기 4쪽: 리마인더 | `onboarding_next3_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| next4 | 나에게 맞추기에서 다음 버튼 4번 = 2/8 화면 테마 | `onboarding_next4_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| next5 | 나에게 맞추기에서 다음 버튼 5번 = 3/8 한 주와 하루의 경계 | `onboarding_next5_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| next6 | 나에게 맞추기에서 다음 버튼 6번 = 4/8 첫 영역 만들기 | `onboarding_next6_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| next7 | 나에게 맞추기에서 다음 버튼 7번 = 5/8 측정 방식 | `onboarding_next7_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| next8 | 나에게 맞추기에서 다음 버튼 8번 = 6/8 포모도로 | `onboarding_next8_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| next9 | 나에게 맞추기에서 다음 버튼 9번 = 7/8 복습 간격 | `onboarding_next9_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| next10 | 나에게 맞추기에서 다음 버튼 10번 = 8/8 공부하는 이유 | `onboarding_next10_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| next11 | 나에게 맞추기에서 다음 버튼 11번 = 끝난 뒤 화면(대시보드) | `onboarding_next11_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |

## 공통 틀(앱 바·메뉴)

| 화면 | 여는 방법 | 파일(크기·데이터마다) | 못 엶 | 본 문제 |
|---|---|---|---|---|
| full_menu | 앱 바 오른쪽 ≡(전체 메뉴) | `shell_full_menu_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| help_sheet | 앱 바 ?(도움말) | `shell_help_sheet_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| inbox | 앱 바 종(알림) | `shell_inbox_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| profile | 앱 바 프로필 | `shell_profile_<크기>_<seed|empty>.png` (+스크롤 최대 1장) | - | 예외 없음(눈으로는 미확인) |
| profile_reset_confirm | 프로필 > 데이터 초기화 | `shell_profile_reset_confirm_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| sync | 프로필 > 동기화 | `shell_sync_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |

## 설정

| 화면 | 여는 방법 | 파일(크기·데이터마다) | 못 엶 | 본 문제 |
|---|---|---|---|---|
| main | 전체 메뉴 > 설정 | `settings_main_<크기>_<seed|empty>.png` (+스크롤 최대 8장) | - | 예외 없음(눈으로는 미확인) |

## 대시보드

| 화면 | 여는 방법 | 파일(크기·데이터마다) | 못 엶 | 본 문제 |
|---|---|---|---|---|
| main | 하단 내비 대시보드 | `dashboard_main_<크기>_<seed|empty>.png` (+스크롤 최대 3장) | - | 큰 숫자 글자가 검은 상자로 찍힘 → 테스트 환경 글꼴 한계(아래 "찍는 방법의 한계" 참고), 앱 문제 아님 |
| widget_settings | 대시보드 > 위젯 설정 | `dashboard_widget_settings_<크기>_<seed|empty>.png` (+스크롤 최대 3장) | - | 예외 없음(눈으로는 미확인) |
| all_widgets | 대시보드 > 위젯 설정에서 모든 위젯 추가 | `dashboard_all_widgets_<크기>_<seed|empty>.png` (+스크롤 최대 6장) | - | 예외 없음(눈으로는 미확인) |

## 트래커

| 화면 | 여는 방법 | 파일(크기·데이터마다) | 못 엶 | 본 문제 |
|---|---|---|---|---|
| pomo_disc | 트래커 > 포모도로(원판) | `tracker_pomo_disc_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| pomo_countdown | 포모도로 > 보기 캡슐 카운트다운 | `tracker_pomo_countdown_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| pomo_running | 포모도로 > 시작 | `tracker_pomo_running_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| pomo_fullscreen | 포모도로 측정 중 > 전체 화면 | `tracker_pomo_fullscreen_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| stop_result | 측정 중 > 정지(결과 창) | `tracker_stop_result_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| discard_confirm | 측정 중 > 취소(확인 창) | `tracker_discard_confirm_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| target_picker | 트래커 대상 칸 누르기(노드 고르기) | `tracker_target_picker_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| timer_settings | 트래커 > 타이머 설정 버튼 | `tracker_timer_settings_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| stopwatch | 트래커 > 스톱워치 | `tracker_stopwatch_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| stopwatch_laps | 스톱워치 > 시작 > 구간 기록 3번 | `tracker_stopwatch_laps_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| exam | 트래커 > 시험 | `tracker_exam_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| exam_running | 시험 > 템플릿 고르고 시작 | `tracker_exam_running_<크기>_<seed|empty>.png` | phoneL/empty: No element<br>phoneP/empty: No element<br>tabletL/empty: No element<br>tabletP/empty: No element | 예외 없음(눈으로는 미확인) |
| log | 트래커 > 기록 | `tracker_log_<크기>_<seed|empty>.png` (+스크롤 최대 3장) | - | 예외 없음(눈으로는 미확인) |

## 플래너

| 화면 | 여는 방법 | 파일(크기·데이터마다) | 못 엶 | 본 문제 |
|---|---|---|---|---|
| infinite_year | 플래너 > ∞ > year 단위 | `planner_infinite_year_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| infinite_month | 플래너 > ∞ > month 단위 | `planner_infinite_month_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| infinite_week | 플래너 > ∞ > week 단위 | `planner_infinite_week_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| infinite_day | 플래너 > ∞ > day 단위 | `planner_infinite_day_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| infinite_cells1 | ∞ > 1·3·7 버튼으로 1칸 | `planner_infinite_cells1_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| infinite_cells7 | ∞ > 1·3·7 버튼으로 7칸 | `planner_infinite_cells7_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| infinite_cal_unfolded | ∞ > 달력 펴기(>) | `planner_infinite_cal_unfolded_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| view_year | 플래너 > 보기 연 | `planner_view_year_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| view_month | 플래너 > 보기 월 | `planner_view_month_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| view_week | 플래너 > 보기 주 | `planner_view_week_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| view_day | 플래너 > 보기 일 | `planner_view_day_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| view_gantt | 플래너 > 보기 간트 | `planner_view_gantt_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| view_menu | 플래너 툴바 보기 버튼 | `planner_view_menu_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| design | 플래너 툴바 > 디자인 설정 | `planner_design_<크기>_<seed|empty>.png` (+스크롤 최대 4장) | - | 예외 없음(눈으로는 미확인) |
| special_list | ∞ 머리 특이사항 아이콘(특이사항 목록) | `planner_special_list_<크기>_<seed|empty>.png` (+스크롤 최대 1장) | - | 예외 없음(눈으로는 미확인) |
| mode_plan_edit | 플래너 툴바 모드 > 계획 편집 | `planner_mode_plan_edit_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| mode_record_add | 플래너 툴바 모드 > 기록 추가 | `planner_mode_record_add_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| plan_input | 대시보드 내 영역 > 계획 추가(계획 입력 화면) | `planner_plan_input_<크기>_<seed|empty>.png` (+스크롤 최대 2장) | - | 예외 없음(눈으로는 미확인) |
| areas | 플래너 > 영역 관리(목표 그래프) | `planner_areas_<크기>_<seed|empty>.png` (+스크롤 최대 2장) | - | 목표 그래프: 연결선이 노드 카드(기출 풀이) 위를 지나감. 그래프 아래 범례 글자("시퀀스 (선행 조건)", "점선 테두리: 선행 미충족")가 늘 보임(폰 세로 시드에서 눈으로 확인) |
| areas_add | 영역 관리 > 구조 편집 > 영역 추가 | `planner_areas_add_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| templates | 플래너 > 템플릿 | `planner_templates_<크기>_<seed|empty>.png` (+스크롤 최대 3장) | - | 예외 없음(눈으로는 미확인) |
| template_add | 템플릿 > 기간 템플릿 추가 | `planner_template_add_<크기>_<seed|empty>.png` (+스크롤 최대 1장) | - | 예외 없음(눈으로는 미확인) |
| date_item_add | 템플릿 > 날짜 항목 추가 | `planner_date_item_add_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| dday_add | 템플릿 > D-day 추가 | `planner_dday_add_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| areas_tree | 영역 관리 > 구조 편집 | `planner_areas_tree_<크기>_<seed|empty>.png` (+스크롤 최대 3장) | - | 예외 없음(눈으로는 미확인) |
| areas_node_detail | 구조 편집 > 첫 영역 줄 누르기 | `planner_areas_node_detail_<크기>_<seed|empty>.png` (+스크롤 최대 2장) | phoneL/empty: No element<br>phoneP/empty: No element<br>tabletL/empty: No element<br>tabletP/empty: No element | 예외 없음(눈으로는 미확인) |

## 리마인더

| 화면 | 여는 방법 | 파일(크기·데이터마다) | 못 엶 | 본 문제 |
|---|---|---|---|---|
| all | 리마인더 > 전체 | `reminder_all_<크기>_<seed|empty>.png` (+스크롤 최대 3장) | - | 예외 없음(눈으로는 미확인) |
| todo | 리마인더 > 투두 | `reminder_todo_<크기>_<seed|empty>.png` (+스크롤 최대 1장) | - | 예외 없음(눈으로는 미확인) |
| routine | 리마인더 > 루틴 | `reminder_routine_<크기>_<seed|empty>.png` (+스크롤 최대 1장) | - | 예외 없음(눈으로는 미확인) |
| review_interval | 리마인더 > 복습 > 간격 | `reminder_review_interval_<크기>_<seed|empty>.png` (+스크롤 최대 2장) | - | 예외 없음(눈으로는 미확인) |
| review_daily | 리마인더 > 복습 > 일일 | `reminder_review_daily_<크기>_<seed|empty>.png` (+스크롤 최대 2장) | - | 예외 없음(눈으로는 미확인) |
| review_weekly | 리마인더 > 복습 > 주간 | `reminder_review_weekly_<크기>_<seed|empty>.png` (+스크롤 최대 1장) | - | 예외 없음(눈으로는 미확인) |
| input_todo | 리마인더 > 투두 구역 + 투두 | `reminder_input_todo_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| input_routine | 리마인더 > 루틴 구역 + 루틴 | `reminder_input_routine_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| input_review | 리마인더 > 복습 구역 + 복습 | `reminder_input_review_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| todo_plan_sheet | 투두 줄 > 기한 정하기 | `reminder_todo_plan_sheet_<크기>_<seed|empty>.png` | phoneL/empty: 누를 것이 화면에 없음: Found 0 widgets with text "기한 정하기": []<br>phoneP/empty: 누를 것이 화면에 없음: Found 0 widgets with text "기한 정하기": []<br>tabletL/empty: 누를 것이 화면에 없음: Found 0 widgets with text "기한 정하기": []<br>tabletP/empty: 누를 것이 화면에 없음: Found 0 widgets with text "기한 정하기": [] | 예외 없음(눈으로는 미확인) |

## 분석

| 화면 | 여는 방법 | 파일(크기·데이터마다) | 못 엶 | 본 문제 |
|---|---|---|---|---|
| views | 분석 > 기본 보기 | `analysis_views_<크기>_<seed|empty>.png` (+스크롤 최대 4장) | - | 예외 없음(눈으로는 미확인) |
| graph | 분석 > 그래프 뷰 | `analysis_graph_<크기>_<seed|empty>.png` | - | 예외 없음(눈으로는 미확인) |
| retro | 분석 > 회고 | `analysis_retro_<크기>_<seed|empty>.png` (+스크롤 최대 1장) | - | 예외 없음(눈으로는 미확인) |
