# 테스트 파일 분리 표 (2026-12-13)

`spec/tests/queue_1213b.md`의 1단계. 테스트 선언마다 옛 위치와 새 파일을 적었다. 이 표대로 옮긴다.

## 나눈 기준

- 로직(`test/logic/<기능>/`): 분류가 "로직", "둘 다"인 선언. "둘 다"는 쪼개지 않고 로직 쪽에 둔다(쪼갤지 사용자 판단 필요).
- 그리기(`test/render/<구성 요소>/`): 분류가 "그리기"인 선언. 구성 요소는 `render_tests.md`의 구성 요소 가운데 그 테스트가 맞는 첫 번째(좁은 구성 요소 먼저, overflow·글자 배율·한 줄은 맨 뒤)다. 어디에도 맞지 않던 10개 파일(`other`)은 2026-12-13 밤에 하나씩 보고 구성 요소 폴더나 기능 폴더로 옮겼다(`queue_1213c.md` 1번). 이름이 겹치던 파일도 그때 고쳤다(2번).
- 순수(`test/pure/`): 경로는 그대로. 작업 묶음 글자가 붙은 파일 이름만 고치고, 두 기능이 섞인 파일 하나만 나눈다.
- 이 표의 분류 칸은 나누던 때(글자 규칙)의 값이다. 지금 판정은 `spec/tests/tools/judgments.json`(본문을 읽어 다시 판정)이다.
- 2026-12-13 밤 `queue_1213d.md` 1번: 그 판정에 맞춰 `test/logic/`의 "그리기" 44개를 `test/render/<구성 요소>/`로, `test/render/`의 "둘 다" 1개를 `test/logic/`으로 옮겼다. 그리기와 로직이 섞인 파일은 나눴다. 새 파일 열은 옮긴 뒤 자리다.
- 새 파일 하나는 옛 파일 하나에서만 나온다(보조 함수를 그대로 가져가 테스트 내용이 바뀌지 않게 하려고). 그래서 같은 기능 폴더 안에서 파일을 잘게 나눴다.
- `integration_test/`는 옮기지 않는다(기기에서 도는 자리). `test/flutter_test_config.dart`, `test/helpers/`도 그대로다.

## 기능 폴더

| 폴더 | 기능 | `페이지와 연결 (최신)`에 없는 묶음이면 이유 |
|---|---|---|
| `test/logic/dashboard/` | 대시보드 |  |
| `test/logic/tracker/` | 트래커 |  |
| `test/logic/planner/` | 플래너 공통 |  |
| `test/logic/planner_infinite/` | 플래너 ∞ 보기 |  |
| `test/logic/planner_calendar/` | 플래너 캘린더 보기 |  |
| `test/logic/planner_gantt/` | 플래너 간트 |  |
| `test/logic/planner_area/` | 플래너 영역 관리 |  |
| `test/logic/planner_template/` | 플래너 템플릿 |  |
| `test/logic/reminder/` | 리마인더 |  |
| `test/logic/analysis/` | 분석 |  |
| `test/logic/settings/` | 설정 |  |
| `test/logic/onboarding/` | 나에게 맞추기·첫 실행 |  |
| `test/logic/account_sync/` | 계정·동기화 |  |
| `test/logic/common/` | 공통 |  |
| `test/logic/data/` | 데이터(시드·초기화·저장 형식) | 페이지가 아니라 저장 규칙(CLAUDE.md "데이터")을 보는 테스트라 따로 묶었다. |
| `test/logic/flows/` | 사용 흐름 | 여러 페이지를 이어 가는 흐름이라 한 페이지에 넣을 수 없다. |

그리기 폴더(`test/render/<구성 요소>/`):

| 폴더 | `render_tests.md` 구성 요소 |
|---|---|
| `test/render/catalog/` | 스크린샷 모음 |
| `test/render/chip_row/` | ChipRow |
| `test/render/coachmark_help/` | 처음 사용 안내 |
| `test/render/common_skeleton/` | 공통 골격 |
| `test/render/dday/` | D-day |
| `test/render/fixed_buttons/` | 버튼 고정 |
| `test/render/fixed_form/` | 형태는 창 크기 |
| `test/render/infinite_anchor_dot/` | ∞ 보기 노란 점 |
| `test/render/infinite_head/` | ∞ 보기 머리 |
| `test/render/infinite_selected_day/` | ∞ 보기 고른 날 |
| `test/render/nav_selection/` | 내비게이션 선택 |
| `test/render/no_shadow/` | 그림자 없음 |
| `test/render/onboarding/` | 나에게 맞추기 화면 |
| `test/render/one_line_ellipsis/` | 한 줄 + 말줄임 |
| `test/render/overflow/` | 창 크기 구간별 overflow |
| `test/render/ratio_size/` | 비율로 크기 |
| `test/render/safe_area/` | 안전 영역 |
| `test/render/selection_style/` | 고르기 표시 |
| `test/render/snackbar/` | 스낵바 |
| `test/render/template_calendar_marks/` | 기간 템플릿의 캘린더 |
| `test/render/time_wheel/` | 시각 휠 |
| `test/render/today_study_graphs/` | 대시보드 '오늘 |
| `test/render/week_record_baseline/` | 대시보드 일주일 |

## 새 파일 목록

| 새 파일 | 기능 | 선언 수 | 분류 | 옛 파일 |
|---|---|---|---|---|
| `test/logic/account_sync/backup_file_test.dart` | 백업: 파일 내보내기·가져오기 | 2 | 로직 | `test/sync_backup_test.dart` |
| `test/logic/account_sync/login_persistence_test.dart` | 로그인 유지: 다시 켜도 그 계정과 데이터 | 1 | 로직 | `test/audit_stage2_test.dart` |
| `test/logic/account_sync/profile_db_isolation_test.dart` | 로그인·로그아웃: 프로필 DB를 서로 덮어쓰지 않음 | 2 | 로직 | `test/audit_stage2_test.dart` |
| `test/logic/account_sync/storage_fallback_test.dart` | 저장소: SharedPreferences 폴백(웹) | 2 | 로직 | `test/unit/storage_test.dart` |
| `test/logic/account_sync/sync_requests_test.dart` | 동기화: 요청, 실패, 충돌 | 7 | 로직 | `test/sync_backup_test.dart` |
| `test/logic/analysis/graph_recent_30_days_test.dart` | 분석 그래프: '최근 30일 활동' | 2 | 로직 | `test/audit_stage6_test.dart` |
| `test/logic/common/app_bar_actions_test.dart` | 앱 바 오른쪽 버튼 | 1 | 둘 다 | `test/notification_inbox_test.dart` |
| `test/logic/common/coachmark_first_visit_test.dart` | 처음 사용 안내와 ? 도움말 | 4 | 로직 | `test/coachmark_o_test.dart` |
| `test/logic/common/date_time_picker_test.dart` | 일시 고르기 창 | 3 | 로직 | `test/date_time_picker_x_test.dart` |
| `test/logic/common/dropdown_and_picker_sheet_selection_test.dart` | 고르기 표시: 드롭다운 펼친 목록, 고르기 시트 | 2 | 둘 다 | `test/selection_style_aj_test.dart` |
| `test/logic/common/full_menu_rows_fold_test.dart` | 전체 메뉴: 줄 모양, 접고 펴기 | 1 | 둘 다 | `test/drawer_q_test.dart` |
| `test/logic/common/inbox_badge_test.dart` | 알림 배지 숫자 | 2 | 로직 | `test/notification_inbox_test.dart` |
| `test/logic/common/inbox_review_time_test.dart` | 알림함: 복습 알림은 정한 시각부터 | 1 | 로직 | `test/am2_reviews_test.dart` |
| `test/logic/common/inbox_sections_actions_test.dart` | 알림함: 구역·순서, 처리 | 5 | 둘 다 · 로직 | `test/notification_inbox_test.dart` |
| `test/logic/common/input_frame_word_wrap_test.dart` | 입력 화면 공통 틀: 어절 단위 줄바꿈 | 1 | 로직 | `test/reminder_input_u_test.dart` |
| `test/logic/common/input_screen_host_test.dart` | 입력 화면: 연 곳으로 돌아감, 나가기 확인 | 8 | 로직 | `test/input_host_y_test.dart` |
| `test/logic/common/main_pages_switch_test.dart` | 앱 띄우기와 메인 페이지 전환 | 1 | 그리기 | `test/widget_test.dart` |
| `test/logic/common/number_field_test.dart` | 숫자 입력칸 | 3 | 로직 | `test/number_field_be_test.dart` |
| `test/logic/common/prime_color_single_source_test.dart` | 프라임 컬러: 한 곳에서 정의 | 1 | 로직 | `test/nav_and_wrap_test.dart` |
| `test/logic/common/side_nav_sub_selection_test.dart` | 좌측 내비: 하위 메뉴 선택 칠하기와 누르는 범위 | 1 | 둘 다 | `test/side_nav_fit_test.dart` |
| `test/logic/common/text_input_composing_test.dart` | 입력칸: 한글 조합 중 밑줄 없음, 모든 입력칸은 AppTextEditingController | 3 | 로직 | `test/app_text_controller_af_test.dart` |
| `test/logic/common/theme_has_dot_colors_test.dart` | 측정 중 점·∞ 노란 점 색: 테마 색 | 1 | 로직 | `test/av_fixes_test.dart` |
| `test/logic/common/theme_shadow_zero_test.dart` | 테마: 떠 있는 버튼·대화상자·메뉴·시트·스낵바·카드 그림자 0 | 1 | 둘 다 | `test/bh_no_shadow_test.dart` |
| `test/logic/common/time_range_input_test.dart` | 시간 범위 입력: 시작·끝 일시 | 3 | 로직 | `test/datetime_unify_t_test.dart` |
| `test/logic/common/time_wheel_look_test.dart` | 시각 휠: 모양과 만질 때 동작 | 3 | 둘 다 · 로직 | `test/bi_time_wheel_test.dart` |
| `test/logic/common/truncated_text_reveal_test.dart` | 잘린 글자 전체 보기 | 5 | 둘 다 · 로직 | `test/nav_and_wrap_test.dart` |
| `test/logic/dashboard/reminder_card_remaining_test.dart` | '오늘 남은 것'은 대시보드 리마인더 카드에 | 1 | 로직 | `test/cleanup_j_test.dart` |
| `test/logic/dashboard/today_study_graphs_test.dart` | '오늘 공부 시간' 그래프 세 가지 | 4 | 로직 | `test/today_study_graphs_an_test.dart` |
| `test/logic/dashboard/today_study_levels_test.dart` | '오늘 공부 시간' 위젯: 계층별 목록 | 4 | 둘 다 · 로직 | `test/dashboard_study_levels_r_test.dart` |
| `test/logic/dashboard/today_study_overlap_test.dart` | '오늘 공부 시간': 겹치는 기록, 일주일 기록 범례 | 2 | 둘 다 · 로직 | `test/study_time_union_aa_test.dart` |
| `test/logic/dashboard/week_time_graph_legend_and_analysis_test.dart` | 주간 시간 그래프: 범례 항목, 분석 날짜별 시간도 같은 그래프 | 2 | 그리기 | `test/stage_d_charts_test.dart` |
| `test/logic/dashboard/week_time_graph_test.dart` | 주간 시간 그래프(대시보드·분석 공용) | 1 | 로직 | `test/stage_d_charts_test.dart` |
| `test/logic/dashboard/widget_catalog_test.dart` | 대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태 | 12 | 로직 | `test/dashboard_widgets_s_test.dart` |
| `test/logic/dashboard/widget_settings_drag_test.dart` | 대시보드 설정: 손잡이로 순서 바꾸기, 끌어내려 빼기 | 3 | 둘 다 · 로직 | `test/av_fixes_test.dart` |
| `test/logic/dashboard/widget_tap_targets_test.dart` | '오늘 공부 시간'·'확인 필요'를 누르면 가는 곳 | 3 | 둘 다 · 로직 | `test/dashboard_tap_au_test.dart` |
| `test/logic/data/migration_v18_v19_account_test.dart` | 저장 형식 v18 → v19: 계정의 서버 판·지문 | 1 | 로직 | `test/sync_backup_test.dart` |
| `test/logic/data/migration_v3_v4_measure_test.dart` | 저장 형식 v3 → v4: 기록·대상·측정 중 | 5 | 로직 | `test/hierarchy_timer_test.dart` |
| `test/logic/data/new_ids_unique_test.dart` | 새 id: 연달아 만들어도 겹치지 않음 | 1 | 로직 | `test/audit_stage5_test.dart` |
| `test/logic/data/seed_integrity_test.dart` | 예시 데이터가 앱 데이터 규칙과 맞는지 | 3 | 로직 | `test/unit/seed_integrity_test.dart` |
| `test/logic/data/seed_once_and_reset_test.dart` | 예시 데이터는 한 번만, 데이터 초기화 | 8 | 로직 | `test/seed_and_reset_test.dart` |
| `test/logic/data/texts_from_data_test.dart` | 글자·숫자는 데이터에서 계산(지어낸 값 없음) | 4 | 로직 | `test/audit_stage6_test.dart` |
| `test/logic/onboarding/entry_and_back_test.dart` | 나에게 맞추기: 첫 실행과 설정에서 들어올 때 | 2 | 로직 | `test/settings_behavior_test.dart` |
| `test/logic/onboarding/exam_preview_test.dart` | 나에게 맞추기 5/8 시험 미리보기 | 3 | 둘 다 · 로직 | `test/onboarding_exam_preview_bb_test.dart` |
| `test/logic/onboarding/first_area_step_test.dart` | 나에게 맞추기 4/8 첫 영역 만들기 | 7 | 둘 다 · 로직 | `test/onboarding_area_ag_test.dart` |
| `test/logic/onboarding/first_run_flow_test.dart` | 첫 실행: 로그인 → 나에게 맞추기 → 대시보드 | 4 | 로직 | `test/first_run_test.dart` |
| `test/logic/onboarding/measure_step_box_test.dart` | 나에게 맞추기 측정 방식: '지금 정하는 것' 상자 | 1 | 둘 다 | `test/az_decisions_test.dart` |
| `test/logic/onboarding/pomodoro_cycle_bar_test.dart` | 나에게 맞추기 포모도로 단계: 한 사이클 막대 | 1 | 로직 | `test/pomodoro_cycle_ah_test.dart` |
| `test/logic/onboarding/steps_and_previews_test.dart` | 나에게 맞추기: 단계, 기본값, 미리보기, 둘러보기 | 8 | 둘 다 · 로직 | `test/onboarding_o_test.dart` |
| `test/logic/onboarding/sub_input_focus_test.dart` | 나에게 맞추기 4/8: 하위 입력칸 포커스 유지 | 1 | 로직 | `test/av_fixes_test.dart` |
| `test/logic/onboarding/sub_node_limit_test.dart` | 나에게 맞추기 4/8 하위 노드 3개까지 | 1 | 둘 다 | `test/onboarding_kids_ay_test.dart` |
| `test/logic/planner/design_settings_test.dart` | 플래너 디자인 설정 | 4 | 둘 다 · 로직 | `test/planner_design_l2_test.dart` |
| `test/logic/planner/needs_check_auto_test.dart` | 확인 필요: 기한 지난 계획에 자동 생성 | 1 | 로직 | `test/audit_stage5_test.dart` |
| `test/logic/planner/new_plan_amount_test.dart` | 새 계획의 분량: 사용자가 넣은 값 | 1 | 로직 | `test/audit_stage6_test.dart` |
| `test/logic/planner/no_reason_add_button_test.dart` | 플래너 도구 줄: 사유 추가 버튼 없음 | 1 | 그리기 | `test/notification_inbox_test.dart` |
| `test/logic/planner/notes_list_handling_test.dart` | 특이사항 목록: 확인 항목 처리 창 | 1 | 로직 | `test/notification_inbox_test.dart` |
| `test/logic/planner/period_arrows_change_period_test.dart` | 플래너 툴바: 기간 줄 | 1 | 로직 | `test/planner_toolbar_h3_test.dart` |
| `test/logic/planner/plan_hours_amount_saved_test.dart` | 시간식 계획: 시간 양 저장 | 1 | 로직 | `test/plan_lane_tree_test.dart` |
| `test/logic/planner/plan_progress_from_records_test.dart` | 계획 진행: 이은 기록의 양으로 계산 | 1 | 로직 | `test/audit_stage5_test.dart` |
| `test/logic/planner/reason_cover_test.dart` | 사유가 든 날 덮기 | 1 | 로직 | `test/reason_cover_test.dart` |
| `test/logic/planner/red_day_settings_test.dart` | 빨간 날 설정 | 3 | 로직 | `test/red_day_marks_at_test.dart` |
| `test/logic/planner/sub_tab_named_planner_test.dart` | 플래너: 하위 탭 이름과 화면 제목 | 1 | 그리기 | `test/planner_view_p_test.dart` |
| `test/logic/planner/view_and_unit_switch_test.dart` | 플래너: 보기 전환, 단위 전환 | 4 | 둘 다 · 로직 | `test/planner_view_p_test.dart` |
| `test/logic/planner/view_button_selection_test.dart` | 플래너 툴바: 보기 버튼과 보기 메뉴의 고르기 표시 | 1 | 둘 다 | `test/selection_style_ak_test.dart` |
| `test/logic/planner_area/area_detail_placement_test.dart` | 영역 관리: 노드를 누르면 본문 자리에 상세 | 1 | 로직 | `test/area_management_stage_c_test.dart` |
| `test/logic/planner_area/empty_area_and_node_detail_test.dart` | 영역 관리: 그래프 없는 영역, 노드 상세 | 1 | 둘 다 | `test/area_node_detail_test.dart` |
| `test/logic/planner_area/goal_graph_area_pick_test.dart` | 목표 그래프: 영역 고르기 | 3 | 로직 | `test/goal_graph_area_o_test.dart` |
| `test/logic/planner_area/goal_graph_no_hint_test.dart` | 목표 그래프: 안내 문장 없음, 2층 경로 | 1 | 로직 | `test/cleanup_j_test.dart` |
| `test/logic/planner_area/node_create_expire_delete_test.dart` | 노드 생성·만료·삭제 | 7 | 로직 | `test/node_lifecycle_n_test.dart` |
| `test/logic/planner_area/node_hide_test.dart` | 노드 숨기기·숨김 풀기 | 1 | 둘 다 | `test/node_hide_test.dart` |
| `test/logic/planner_area/structure_add_inline_test.dart` | 구조 편집: 그 자리에서 영역·하위 추가 | 2 | 로직 | `test/structure_add_o_test.dart` |
| `test/logic/planner_area/structure_reorder_drag_test.dart` | 구조 편집: 끌어서 순서 바꾸기 | 1 | 로직 | `test/area_management_stage_c_test.dart` |
| `test/logic/planner_area/structure_roots_and_order_test.dart` | 구조 편집: 영역(루트) 표시와 순서 | 3 | 로직 | `test/audit_stage3_test.dart` |
| `test/logic/planner_area/structure_tree_fold_test.dart` | 구조 편집: 전체 깊이 트리, 접고 펴기 | 1 | 둘 다 | `test/area_management_stage_c_test.dart` |
| `test/logic/planner_calendar/date_popup_test.dart` | 연·월 보기: 날짜를 누르면 작은 창 | 2 | 둘 다 | `test/az_decisions_test.dart` |
| `test/logic/planner_calendar/day_start_axis_test.dart` | 주·일 보기: 세로축은 하루 시작 시각부터 | 2 | 둘 다 · 로직 | `test/calendar_day_start_test.dart` |
| `test/logic/planner_calendar/holiday_marks_test.dart` | 월 보기: 공휴일·대체공휴일 표시 | 1 | 로직 | `test/holidays_l3_test.dart` |
| `test/logic/planner_calendar/midnight_crossing_records_test.dart` | 자정을 넘긴 기록: 일 보기와 기록 고치기 | 3 | 로직 | `test/audit_stage4_test.dart` |
| `test/logic/planner_calendar/month_view_chips_test.dart` | 월 보기: 칩, +N | 2 | 로직 | `test/calendar_redesign_f_test.dart` |
| `test/logic/planner_calendar/now_line_real_clock_test.dart` | 주·일 보기: 지금 시각 선 | 1 | 둘 다 | `test/audit_stage6_test.dart` |
| `test/logic/planner_calendar/occupied_blocks_from_template_test.dart` | 점유 시간: 기간 템플릿에서 읽음 | 3 | 로직 | `test/audit_stage6_test.dart` |
| `test/logic/planner_calendar/plan_record_show_toggle_test.dart` | 주·일 보기: 계획만·기록만, 카드 제목 | 3 | 둘 다 · 로직 | `test/calendar_show_z_test.dart` |
| `test/logic/planner_calendar/week_view_cards_test.dart` | 주 보기: 계획·기록 카드, 보기 토글 | 3 | 둘 다 · 로직 | `test/calendar_redesign_f_test.dart` |
| `test/logic/planner_gantt/gantt_rows_and_toggle_test.dart` | 간트: 영역 줄 펼치기, 보기 토글 | 2 | 로직 | `test/calendar_redesign_f_test.dart` |
| `test/logic/planner_infinite/anchor_dot_drag_test.dart` | ∞ 보기: 노란 점 끌기·자리 | 1 | 로직 | `test/infinite_ba_test.dart` |
| `test/logic/planner_infinite/anchor_dot_scroll_test.dart` | ∞ 보기: 노란 점과 스크롤 | 3 | 둘 다 · 로직 | `test/infinite_view_stage_b_test.dart` |
| `test/logic/planner_infinite/body_month_year_labels_numbers_only_test.dart` | ∞ 보기: 연·월·특이사항 머리 병합, 본문 라벨 | 2 | 로직 | `test/infinite_head_aw_test.dart` |
| `test/logic/planner_infinite/calendar_fold_button_and_unit_heads_test.dart` | ∞ 보기: 왼쪽 위 머리 배치 | 2 | 둘 다 · 로직 | `test/infinite_head_aq_test.dart` |
| `test/logic/planner_infinite/cell_count_units_test.dart` | ∞ 보기: 단위별 칸 수 버튼 | 2 | 로직 | `test/infinite_view_stage_b_test.dart` |
| `test/logic/planner_infinite/column_heads_test.dart` | ∞ 보기: 1칸 폭 열 머리, 기간 줄 | 2 | 둘 다 · 로직 | `test/infinite_ba_test.dart` |
| `test/logic/planner_infinite/column_width_buttons_test.dart` | ∞ 보기: 1·3·7 버튼 | 2 | 로직 | `test/infinite_ba_test.dart` |
| `test/logic/planner_infinite/endless_range_test.dart` | ∞ 보기: 범위 무한, 오늘 버튼 | 1 | 둘 다 | `test/infinite_view_stage_b_test.dart` |
| `test/logic/planner_infinite/folded_node_head_test.dart` | ∞ 보기: 접힌 노드 머리 | 2 | 둘 다 · 로직 | `test/infinite_ba_test.dart` |
| `test/logic/planner_infinite/head_min_three_rows_test.dart` | ∞ 보기: 머리는 최소 3줄 | 5 | 로직 | `test/infinite_head_min3_bc_test.dart` |
| `test/logic/planner_infinite/head_rows_and_fold_button_test.dart` | ∞ 보기: 머리줄은 트리에서 | 2 | 둘 다 · 로직 | `test/infinite_header_l1_test.dart` |
| `test/logic/planner_infinite/lone_area_merge_test.dart` | ∞ 보기: 하위 없는 영역 칸 병합 | 1 | 둘 다 | `test/infinite_lone_area_ar_test.dart` |
| `test/logic/planner_infinite/no_side_detail_test.dart` | ∞ 보기: 오른쪽 상세 영역 없음 | 1 | 로직 | `test/infinite_view_stage_b_test.dart` |
| `test/logic/planner_infinite/notes_head_count_test.dart` | ∞ 보기 특이사항 머리: 처리할 것 개수 | 1 | 둘 다 | `test/notification_inbox_test.dart` |
| `test/logic/planner_infinite/selected_day_fill_test.dart` | ∞ 보기: 고른 날 표시 | 1 | 둘 다 | `test/az_decisions_test.dart` |
| `test/logic/planner_infinite/selection_ring_test.dart` | ∞ 보기: 선택 테두리 | 9 | 둘 다 · 로직 | `test/selection_ring_test.dart` |
| `test/logic/planner_infinite/week_start_row_test.dart` | ∞ 보기: 주 시작 요일 | 1 | 로직 | `test/audit_stage4_test.dart` |
| `test/logic/planner_infinite/year_month_labels_test.dart` | ∞ 보기: 왼쪽 달력 연·월 라벨 | 5 | 둘 다 · 로직 | `test/infinite_labels_ai_test.dart` |
| `test/logic/planner_infinite/year_row_matches_today_line_test.dart` | ∞ 보기: 연 단위 배치 | 1 | 둘 다 | `test/infinite_view_stage_b_test.dart` |
| `test/logic/planner_template/date_item_dots_test.dart` | 날짜 항목: 달력 날짜 칸의 점 | 4 | 둘 다 · 로직 | `test/date_item_dots_at_test.dart` |
| `test/logic/planner_template/date_item_no_time_test.dart` | 날짜 항목: 시각 종류 없음 | 1 | 로직 | `test/az_decisions_test.dart` |
| `test/logic/planner_template/date_items_and_dday_test.dart` | 템플릿 탭: 날짜 항목·D-day 넣기·고치기·지우기 | 4 | 로직 | `test/calendar_marks_l4_test.dart` |
| `test/logic/planner_template/template_calendar_marks_test.dart` | 기간 템플릿의 캘린더 표시 | 3 | 둘 다 | `test/period_template_calendar_test.dart` |
| `test/logic/planner_template/template_manage_test.dart` | 기간 템플릿 관리: 캘린더에서 보기·편집·끝내기 | 5 | 둘 다 · 로직 | `test/period_template_manage_test.dart` |
| `test/logic/planner_template/template_row_fold_test.dart` | 기간 템플릿 목록: 트리와 같은 줄, 접기 | 1 | 로직 | `test/area_management_stage_c_test.dart` |
| `test/logic/reminder/no_header_row_test.dart` | 리마인더: 본문 위 날짜·설정 줄 없음 | 1 | 로직 | `test/reminder_header_v_test.dart` |
| `test/logic/reminder/no_remaining_today_on_reminder_test.dart` | 리마인더 화면에는 '오늘 남은 것'이 없다 | 1 | 그리기 | `test/cleanup_j_test.dart` |
| `test/logic/reminder/review_add_test.dart` | 리마인더 추가: 복습 | 1 | 로직 | `test/reminder_input_u_test.dart` |
| `test/logic/reminder/review_daily_test.dart` | 일일 복습: 오늘 기록한 노드 목록, 체크, 미루기 | 3 | 둘 다 · 로직 | `test/am2_reviews_test.dart` |
| `test/logic/reminder/review_interval_list_test.dart` | 간격 복습 목록: 성공·진행 중·만료 | 1 | 로직 | `test/am2_reviews_test.dart` |
| `test/logic/reminder/review_postpone_count_test.dart` | 복습 미루기: 미룬 횟수 | 1 | 로직 | `test/audit_stage5_test.dart` |
| `test/logic/reminder/review_weekly_test.dart` | 주간 복습: 정한 요일, 놓치면 안 함 | 2 | 둘 다 · 로직 | `test/am2_reviews_test.dart` |
| `test/logic/reminder/routine_add_test.dart` | 리마인더 추가: 루틴 | 4 | 둘 다 · 로직 | `test/reminder_input_u_test.dart` |
| `test/logic/reminder/routine_day_rollover_test.dart` | 루틴: 날짜가 넘어가면 체크가 풀림 | 1 | 로직 | `test/audit_stage5_test.dart` |
| `test/logic/reminder/todo_add_test.dart` | 리마인더 추가: 투두 | 2 | 로직 | `test/reminder_input_u_test.dart` |
| `test/logic/reminder/todo_done_stays_test.dart` | 끝낸 투두는 목록에 남는다 | 1 | 로직 | `test/am2_reviews_test.dart` |
| `test/logic/reminder/todo_to_plan_test.dart` | 투두 기한 → 플래너 계획 | 1 | 로직 | `test/audit_stage5_test.dart` |
| `test/logic/settings/color_pairs_test.dart` | 설정·트래커: 포모도로 색 쌍 | 3 | 로직 | `test/settings_behavior_test.dart` |
| `test/logic/settings/day_start_change_keeps_past_test.dart` | 하루 시작 시각을 바꿔도 지난 기록의 날짜는 그대로 | 1 | 로직 | `test/audit_stage4_test.dart` |
| `test/logic/settings/day_start_wheel_test.dart` | 하루 시작 시각 휠 | 4 | 로직 | `test/wheel_ae_test.dart` |
| `test/logic/settings/default_timer_mode_test.dart` | 설정: 반 칸 모양 이름, 타이머 기본 모드 | 1 | 로직 | `test/az_decisions_test.dart` |
| `test/logic/settings/half_cell_names_and_mode_choices_test.dart` | 설정: 반 칸 모양 이름, 기본 모드 고르기 | 1 | 그리기 | `test/az_decisions_test.dart` |
| `test/logic/settings/motivation_hint_test.dart` | 동기부여 문구 입력칸 힌트 | 1 | 로직 | `test/motivation_hint_ax_test.dart` |
| `test/logic/settings/motivation_save_test.dart` | 설정: 동기부여 문구 저장 | 1 | 로직 | `test/settings_behavior_test.dart` |
| `test/logic/settings/motivation_text_default_test.dart` | 동기부여 문구: 기본은 빈 값 | 3 | 로직 | `test/motivation_empty_ap_test.dart` |
| `test/logic/settings/postpone_limit_number_fields_test.dart` | 설정: 미루기 제한 횟수·미루는 간격 숫자 입력칸, 범위 밖은 최대로 | 1 | 그리기 | `test/settings_behavior_test.dart` |
| `test/logic/settings/removed_speed_chip_and_tutorial_replay_test.dart` | 설정: 타이머 배속 칩·튜토리얼 다시 보기 항목 없음 | 1 | 그리기 | `test/settings_behavior_test.dart` |
| `test/logic/settings/review_intervals_test.dart` | 설정: 복습 간격, 미루기 제한 | 1 | 로직 | `test/settings_behavior_test.dart` |
| `test/logic/settings/review_settings_test.dart` | 복습 설정: 주간 요일, 알림 시각 | 1 | 로직 | `test/am2_reviews_test.dart` |
| `test/logic/settings/timer_defaults_test.dart` | 설정: 타이머 기본값 입력 | 1 | 둘 다 | `test/settings_behavior_test.dart` |
| `test/logic/settings/week_start_day_test.dart` | 주 시작 요일 설정 | 2 | 로직 | `test/audit_stage4_test.dart` |
| `test/logic/tracker/app_clock_realtime_test.dart` | 앱 시계: 쉬는 동안에도 실제 시계를 따름 | 3 | 로직 | `test/audit_stage1_test.dart` |
| `test/logic/tracker/background_elapsed_test.dart` | 측정: 백그라운드에 있던 시간 반영 | 3 | 로직 | `test/measurement_rules_test.dart` |
| `test/logic/tracker/cancel_button_back_icon_test.dart` | 트래커: 취소 버튼은 뒤로가기 아이콘 | 1 | 그리기 | `test/tracker_skeleton_test.dart` |
| `test/logic/tracker/crash_recovery_test.dart` | 측정: 앱이 죽은 뒤 다시 열 때 복구 | 3 | 로직 | `test/audit_stage4_test.dart` |
| `test/logic/tracker/dial_stars_test.dart` | 포모도로 원판: 별과 눈금 | 1 | 로직 | `test/tracker_controls_test.dart` |
| `test/logic/tracker/exam_leave_block_test.dart` | 시험 중: 트래커 밖으로 나가지 않음 | 5 | 로직 | `test/leave_block_j5_test.dart` |
| `test/logic/tracker/exam_running_template_removed_test.dart` | 시험: 진행 중 템플릿이 없어져도 이어짐 | 2 | 로직 | `test/audit_stage4_test.dart` |
| `test/logic/tracker/exam_skip_subject_test.dart` | 시험: 과목 넘기기 확인, 가운데 버튼 | 4 | 로직 | `test/exam_skip_j3_test.dart` |
| `test/logic/tracker/exam_subject_start_times_test.dart` | 시험: 과목마다 실제 시작 시각으로 기록 | 1 | 로직 | `test/audit_stage1_test.dart` |
| `test/logic/tracker/exam_tab_test.dart` | 시험 칸: 취소, 앱 바, 템플릿 고르기 | 3 | 둘 다 · 로직 | `test/tracker_skeleton_test.dart` |
| `test/logic/tracker/exam_template_kind_storage_test.dart` | 시험 템플릿 종류: 저장 값 | 1 | 로직 | `test/measurement_rules_test.dart` |
| `test/logic/tracker/exam_timeline_test.dart` | 시험: 타임라인 표시 여부 | 2 | 로직 | `test/exam_timeline_h4_test.dart` |
| `test/logic/tracker/fullscreen_buttons_auto_hide_test.dart` | 전체화면 타이머: 버튼은 시계 위에 떠 있고 자동으로 숨었다가 탭하면 보임 | 1 | 둘 다 | `test/fullscreen_clock_ratio_test.dart` |
| `test/logic/tracker/log_list_sort_test.dart` | 트래커 기록: 노드별 합계·시간순, 정렬 | 1 | 로직 | `test/tracker_skeleton_test.dart` |
| `test/logic/tracker/measured_time_registration_test.dart` | 측정 시간: 등록 여부와 상관없이 한 번만 | 2 | 로직 | `test/audit_stage1_test.dart` |
| `test/logic/tracker/measurement_restore_test.dart` | 측정: 저장 → 다시 열기 복원 | 2 | 로직 | `test/measurement_rules_test.dart` |
| `test/logic/tracker/measuring_target_test.dart` | 측정 화면: 대상 칸, 옮기기, 고르기 창 | 5 | 둘 다 · 로직 | `test/hierarchy_timer_test.dart` |
| `test/logic/tracker/monotonic_clock_test.dart` | 측정: 기기 시각을 바꿔도 경과는 그대로 | 2 | 로직 | `test/audit_stage4_test.dart` |
| `test/logic/tracker/multi_segment_session_test.dart` | 측정: 여러 구간 세션의 계획·등록 | 2 | 로직 | `test/audit_stage4_test.dart` |
| `test/logic/tracker/node_segments_test.dart` | 측정: 한 번에 노드 하나, 구간, 상위 시간 | 8 | 로직 | `test/hierarchy_timer_test.dart` |
| `test/logic/tracker/node_timer_inherit_test.dart` | 포모도로 시간: 중간 노드 값을 아래 대상이 물려받음 | 1 | 로직 | `test/audit_stage5_test.dart` |
| `test/logic/tracker/one_measurement_at_a_time_test.dart` | 측정: 한 번에 하나, 측정 중 칸 이동 | 5 | 로직 | `test/measurement_rules_test.dart` |
| `test/logic/tracker/picker_new_node_test.dart` | 대상 고르기 창: + 로 새 노드 | 1 | 로직 | `test/audit_stage5_test.dart` |
| `test/logic/tracker/pomodoro_break_not_recorded_test.dart` | 포모도로: 휴식은 기록하지 않음 | 3 | 로직 | `test/audit_stage1_test.dart` |
| `test/logic/tracker/pomodoro_controls_test.dart` | 포모도로 조작 버튼: 취소·시작·정지 | 3 | 둘 다 · 로직 | `test/tracker_controls_test.dart` |
| `test/logic/tracker/pomodoro_remaining_calc_test.dart` | 포모도로 칸: 남은 시간 계산 | 6 | 로직 | `test/tracker_tabs_test.dart` |
| `test/logic/tracker/result_sheet_plans_test.dart` | 측정 결과 창: 계획 체크, 계층별 시간 | 2 | 로직 | `test/hierarchy_timer_test.dart` |
| `test/logic/tracker/result_sheet_restore_test.dart` | 측정 결과 창: 앱을 다시 열면 다시 뜸 | 2 | 로직 | `test/audit_stage1_test.dart` |
| `test/logic/tracker/stopwatch_laps_test.dart` | 스톱워치: 구간 기록·목록 | 2 | 둘 다 · 로직 | `test/tracker_tabs_test.dart` |
| `test/logic/tracker/stopwatch_no_level_times_test.dart` | 스톱워치: 계층별 시간 없음 | 1 | 로직 | `test/tracker_controls_test.dart` |
| `test/logic/tracker/tab_lock_while_measuring_test.dart` | 측정 중: 다른 측정 칸으로 못 감 | 1 | 로직 | `test/tracker_tabs_test.dart` |
| `test/logic/tracker/tracker_break_toggle_and_combined_exam_test.dart` | 트래커 화면 배치: 시계 크기, 목차줄, 휴식 토글, 복합 시험 | 2 | 둘 다 | `test/tracker_skeleton_test.dart` |
| `test/logic/tracker/tracker_capsule_tabs_and_dial_countdown_test.dart` | 트래커 칸과 보기 캡슐 | 2 | 로직 | `test/tracker_tabs_test.dart` |
| `test/logic/tracker/view_swipe_test.dart` | 트래커 보기 스와이프 | 6 | 둘 다 · 로직 | `test/tracker_tabs_test.dart` |
| `test/pure/study_date_utils_test.dart` | 날짜 인덱스·하루 시작 경계 계산 | 2 | 로직 | `test/pure/timer_and_date_test.dart` |
| `test/pure/study_time_union_test.dart` | 공부 시간 합계: 기간 안으로 자르고 겹치는 시간은 한 번 | 7 | 로직 | `test/pure/study_time_union_aa_test.dart` |
| `test/pure/time_range_instants_test.dart` | 시간 범위는 시작·끝 일시로 저장하고 날은 계산 | 7 | 로직 | `test/pure/datetime_unify_t_test.dart` |
| `test/pure/timer_settings_inherit_test.dart` | 타이머 설정 상속, 한 바퀴 길이 | 2 | 로직 | `test/pure/timer_and_date_test.dart` |
| `test/render/catalog/catalog_shots_test.dart` | 화면 스크린샷 모음(CATALOG_SHOTS=1일 때만) | 2 | expect 없음 | `test/catalog/catalog_shots_test.dart` |
| `test/render/chip_row/top_chips_test.dart` | 설정 상단 칩: 폭 전체에 펼치고, 모자라면 한 줄 가로 스크롤 | 1 | 둘 다 | `test/settings_behavior_test.dart` |
| `test/render/coachmark_help/coachmark_box_inside_screen_test.dart` | 처음 사용 안내와 ? 도움말 | 1 | 그리기 | `test/coachmark_o_test.dart` |
| `test/render/coachmark_help/coachmark_in_frame_test.dart` | 처음 사용 안내: 틀 안에서도 강조 자리 | 1 | 그리기 | `test/coachmark_frame_test.dart` |
| `test/render/common_skeleton/date_item_add_buttons_same_place_test.dart` | 템플릿 탭: 세 구역의 추가 버튼은 같은 위젯·왼쪽 끝·높이 | 1 | 둘 다 | `test/calendar_marks_l4_test.dart` |
| `test/render/common_skeleton/skeleton_dial_diameter_test.dart` | 트래커 공통 골격: 세 칸의 자리 | 1 | 그리기 | `test/tracker_skeleton_test.dart` |
| `test/render/common_skeleton/skeleton_slots_same_places_test.dart` | 트래커 골격: 대상·옵션·조작·시계 칸 위치·크기 같음 | 1 | 둘 다 | `test/tracker_skeleton_test.dart` |
| `test/render/common_skeleton/stopwatch_portrait_order_test.dart` | 스톱워치 세로: 숫자 → 버튼 → 구간 기록 → 구간 목록 | 1 | 둘 다 | `test/tracker_tabs_test.dart` |
| `test/render/common_skeleton/tracker_clock_ratio_and_target_row_top_test.dart` | 트래커 화면 배치: 시계 크기, 목차줄, 휴식 토글, 복합 시험 | 2 | 그리기 | `test/tracker_skeleton_test.dart` |
| `test/render/common_skeleton/tracker_safe_area_body_to_edge_test.dart` | 트래커: 안전 영역 | 1 | 그리기 | `test/tracker_skeleton_test.dart` |
| `test/render/dday/template_tab_name_no_dday_in_design_settings_test.dart` | 템플릿 탭: 날짜 항목·D-day 넣기·고치기·지우기 | 1 | 그리기 | `test/calendar_marks_l4_test.dart` |
| `test/render/fixed_buttons/date_time_picker_buttons_inside_screen_test.dart` | 일시 고르기 창 | 1 | 그리기 | `test/date_time_picker_x_test.dart` |
| `test/render/fixed_buttons/input_buttons_above_keyboard_test.dart` | 입력 화면 공통 틀: 키보드가 올라오면 버튼은 키보드 위 | 1 | 그리기 | `test/reminder_input_u_test.dart` |
| `test/render/fixed_buttons/input_buttons_fixed_bottom_test.dart` | 입력 화면 공통 틀: 버튼 고정, 줄바꿈 | 1 | 그리기 | `test/reminder_input_u_test.dart` |
| `test/render/fixed_buttons/onboarding_buttons_fixed_test.dart` | 나에게 맞추기: 모든 단계에서 버튼은 화면 안에 고정 | 1 | 둘 다 | `test/onboarding_o_test.dart` |
| `test/render/fixed_buttons/result_sheet_buttons_test.dart` | 측정 결과 창: 항목이 많아도 버튼이 보이고 넘치지 않음 | 2 | 둘 다 | `test/tracker_skeleton_test.dart` |
| `test/render/fixed_buttons/sheet_close_confirm_buttons_fixed_test.dart` | 시트: 버튼은 고정 | 2 | 그리기 | `test/audit_stage6_test.dart` |
| `test/render/fixed_buttons/sheet_save_buttons_fixed_test.dart` | 시트 버튼 고정: 보기 만들기·기록 고치기 저장 | 2 | 둘 다 | `test/audit_stage6_test.dart` |
| `test/render/fixed_form/calendar_sizes_structure_test.dart` | 캘린더 보기: 창 크기·배율마다 같은 구성 | 1 | 둘 다 | `test/calendar_redesign_f_test.dart` |
| `test/render/fixed_form/number_style_sheet_test.dart` | 가로 폰 숫자 표시 시트: 견본 세 개가 가로 한 줄 | 1 | 둘 다 | `test/tracker_controls_test.dart` |
| `test/render/fixed_form/routine_amount_unit_side_by_side_test.dart` | 리마인더 추가(루틴): 넓은 창은 수량·단위가 나란히 | 1 | 그리기 | `test/reminder_input_u_test.dart` |
| `test/render/fixed_form/routine_weekdays_one_row_test.dart` | 루틴 추가: 요일 7칸은 좁은 폰에서도 한 줄, 폭이 같음 | 1 | 둘 다 | `test/reminder_input_u_test.dart` |
| `test/render/fixed_form/toolbar_items_no_overlap_test.dart` | 플래너: 보기 전환, 단위 전환 | 1 | 그리기 | `test/planner_view_p_test.dart` |
| `test/render/infinite_anchor_dot/anchor_dot_center_on_grid_test.dart` | ∞ 보기 노란 점: 중심은 특이사항 열 오른쪽 세로선 위 | 1 | 둘 다 | `test/infinite_ba_test.dart` |
| `test/render/infinite_anchor_dot/dots_use_theme_colors_test.dart` | 측정 중 점·∞ 노란 점 색: 테마 색 | 2 | 그리기 | `test/av_fixes_test.dart` |
| `test/render/infinite_head/head_deep_area_rows_test.dart` | ∞ 보기: 머리는 최소 3줄 | 1 | 그리기 | `test/infinite_head_min3_bc_test.dart` |
| `test/render/infinite_head/head_names_from_tree_test.dart` | ∞ 보기: 머리줄은 트리에서 | 1 | 그리기 | `test/infinite_header_l1_test.dart` |
| `test/render/infinite_head/head_tooltip_above_body_test.dart` | ∞ 보기 머리: 툴팁은 위로 떠 본문을 덮지 않는다 | 1 | 둘 다 | `test/infinite_ba_test.dart` |
| `test/render/infinite_head/left_head_5x3_10x3_test.dart` | ∞ 보기: 왼쪽 위 머리 배치 | 3 | 그리기 | `test/infinite_head_aq_test.dart` |
| `test/render/infinite_head/left_head_merged_cells_test.dart` | ∞ 보기: 연·월·특이사항 머리 병합, 본문 라벨 | 1 | 그리기 | `test/infinite_head_aw_test.dart` |
| `test/render/infinite_head/top_row_only_137_buttons_test.dart` | ∞ 보기: 좌측 상단 맨 위 행에는 1·3·7 버튼만 | 1 | 그리기 | `test/planner_view_p_test.dart` |
| `test/render/infinite_selected_day/selection_ring_outer_border_test.dart` | ∞ 보기 고른 범위: 바깥 테두리 하나 | 2 | 로직 | `test/selection_ring_test.dart` |
| `test/render/nav_selection/bottom_nav_selection_test.dart` | 내비게이션 선택 표시 | 1 | 그리기 | `test/nav_and_wrap_test.dart` |
| `test/render/nav_selection/full_menu_rows_same_as_side_nav_test.dart` | 전체 메뉴: 줄 모양, 접고 펴기 | 1 | 그리기 | `test/drawer_q_test.dart` |
| `test/render/nav_selection/full_menu_selection_test.dart` | 전체 메뉴 하위 항목: 지금 화면은 프라임 배경 + 흰 글자 | 1 | 둘 다 | `test/audit_stage6_test.dart` |
| `test/render/nav_selection/mini_tab_and_rail_selection_test.dart` | 미니 탭·좌측 레일·서랍의 선택 표시 | 2 | 둘 다 | `test/nav_and_wrap_test.dart` |
| `test/render/nav_selection/mini_tab_no_dot_test.dart` | 리마인더 미니 탭: 점 없음 | 1 | 그리기 | `test/reminder_stage_e_test.dart` |
| `test/render/nav_selection/mini_tab_no_shadow_test.dart` | 트래커 미니 탭: 그림자 없음 | 1 | 그리기 | `test/tracker_controls_test.dart` |
| `test/render/nav_selection/side_nav_landscape_width_test.dart` | 좌측 내비: 가로 폰에서 이름이 안 잘리는 폭 | 1 | 둘 다 | `test/side_nav_fit_test.dart` |
| `test/render/nav_selection/side_nav_width_236_test.dart` | 왼쪽 서랍·레일: 폭, 하위 메뉴 선택 | 1 | 그리기 | `test/side_nav_fit_test.dart` |
| `test/render/nav_selection/tracker_safe_area_bottom_nav_test.dart` | 트래커: 안전 영역 | 1 | 그리기 | `test/tracker_skeleton_test.dart` |
| `test/render/nav_selection/view_capsule_icons_only_test.dart` | 트래커 칸과 보기 캡슐 | 1 | 그리기 | `test/tracker_tabs_test.dart` |
| `test/render/no_shadow/no_shadow_test.dart` | 그림자 없음: 서랍·∞ 보기·작은 창·대화상자·시트·메뉴·스낵바·안내 말풍선 | 5 | 둘 다 · 로직 | `test/bh_no_shadow_test.dart` |
| `test/render/onboarding/motivation_hint_same_one_line_test.dart` | 동기부여 힌트: 설정·나에게 맞추기에서 같은 한 줄 | 1 | 둘 다 | `test/motivation_hint_ax_test.dart` |
| `test/render/onboarding/motivation_input_empty_with_hint_test.dart` | 동기부여 문구: 기본은 빈 값 | 1 | 그리기 | `test/motivation_empty_ap_test.dart` |
| `test/render/onboarding/pomodoro_bar_zero_break_test.dart` | 나에게 맞추기 포모도로 단계: 한 사이클 막대 | 1 | 그리기 | `test/pomodoro_cycle_ah_test.dart` |
| `test/render/onboarding/pomodoro_cycle_bar_no_overflow_test.dart` | 나에게 맞추기 포모도로 단계: 폭·글자 1.3에서 넘치지 않음 | 1 | 둘 다 | `test/pomodoro_cycle_ah_test.dart` |
| `test/render/one_line_ellipsis/input_help_wraps_at_spaces_test.dart` | 입력 화면 공통 틀: 버튼 고정, 줄바꿈 | 1 | 그리기 | `test/reminder_input_u_test.dart` |
| `test/render/overflow/goal_graph_area_name_no_overflow_test.dart` | 목표 그래프: 영역 고르기 | 1 | 그리기 | `test/goal_graph_area_o_test.dart` |
| `test/render/overflow/graph_view_no_overlap_test.dart` | 분석 그래프 뷰: 배치 | 1 | 그리기 | `test/stage_d_charts_test.dart` |
| `test/render/overflow/infinite_units_no_layout_error_test.dart` | ∞ 보기: 연 단위 배치 | 1 | 그리기 | `test/infinite_view_stage_b_test.dart` |
| `test/render/overflow/landscape_layout_test.dart` | 영역 관리: 폰 가로에서 그래프·구조 편집·템플릿 레이아웃 오류 없음 | 1 | 로직 | `test/area_management_stage_c_test.dart` |
| `test/render/overflow/layout_overflow_test.dart` | 화면별 overflow·두 줄 글자 검사 | 6 | 그리기 | `test/layout_overflow_test.dart` |
| `test/render/overflow/period_row_below_toolbar_test.dart` | 플래너 툴바: 기간 줄 | 1 | 그리기 | `test/planner_toolbar_h3_test.dart` |
| `test/render/overflow/plan_input_node_tree_test.dart` | 계획 입력: 고르기 트리가 열리고 넘치지 않는다 | 1 | 둘 다 | `test/plan_lane_tree_test.dart` |
| `test/render/overflow/structure_add_inline_no_overflow_test.dart` | 구조 편집: 적는 줄과 + 버튼이 넘치지 않음 | 1 | 둘 다 | `test/structure_add_o_test.dart` |
| `test/render/ratio_size/clock_fits_cell_test.dart` | 시험 원·포모도로 원판은 칸 안 | 2 | 둘 다 · 로직 | `test/clock_fit_ac_test.dart` |
| `test/render/ratio_size/fullscreen_clock_short_side_ratio_test.dart` | 전체화면 타이머: 시계는 화면 짧은 변의 정한 비율 | 1 | 둘 다 | `test/fullscreen_clock_ratio_test.dart` |
| `test/render/ratio_size/fullscreen_rotate_dial_test.dart` | 전체화면 타이머: 돌리면 원판 크기를 돌린 뒤의 칸에 맞춤 | 1 | 로직 | `test/audit_stage6_test.dart` |
| `test/render/ratio_size/graph_view_canvas_fills_test.dart` | 그래프 뷰: 캔버스가 남은 화면을 다 쓰고 점이 고르게 퍼진다 | 1 | 둘 다 | `test/stage_d_charts_test.dart` |
| `test/render/safe_area/input_frame_avoids_gesture_bar_test.dart` | 입력 화면 공통 틀: 아래 제스처 바(인셋)는 피한다 | 1 | 둘 다 | `test/reminder_input_u_test.dart` |
| `test/render/safe_area/result_sheet_inset_test.dart` | 측정 결과 창 버튼은 아래 인셋(홈 표시줄) 밖 | 1 | 둘 다 | `test/audit_stage6_test.dart` |
| `test/render/safe_area/safe_area_edges_test.dart` | 안전 영역: 본문은 끝까지, 누르는 요소만 인셋을 피함 | 2 | 그리기 | `test/audit_stage6_test.dart` |
| `test/render/safe_area/tracker_safe_area_result_buttons_test.dart` | 트래커: 780x360 결과 창 버튼은 아래 인셋 밖 | 1 | 둘 다 | `test/tracker_skeleton_test.dart` |
| `test/render/selection_style/chip_and_menu_selection_test.dart` | 고르기 표시: 칩, 기록 정렬 메뉴 | 2 | 둘 다 | `test/selection_style_aj_test.dart` |
| `test/render/selection_style/plan_record_toggle_style_test.dart` | 캘린더 계획/기록 칸: 켜진 칸 표시 | 1 | 그리기 | `test/av_fixes_test.dart` |
| `test/render/selection_style/unit_switch_selection_test.dart` | 플래너 툴바: 단위 전환 고른 칸만 프라임 바탕 + 흰 글자 | 1 | 둘 다 | `test/selection_style_ak_test.dart` |
| `test/render/snackbar/snackbar_one_line_test.dart` | 스낵바: 한 줄 말줄임 | 1 | 그리기 | `test/audit_stage6_test.dart` |
| `test/render/template_calendar_marks/template_marks_absent_without_template_test.dart` | 기간 템플릿의 캘린더 표시 | 1 | 그리기 | `test/period_template_calendar_test.dart` |
| `test/render/time_wheel/time_wheel_no_selected_box_test.dart` | 시각 휠: 고른 값 뒤 둥근 바탕 상자 없음 | 1 | 둘 다 | `test/bi_time_wheel_test.dart` |
| `test/render/today_study_graphs/today_study_graphs_no_overflow_test.dart` | 대시보드 오늘 공부 시간 그래프: 폭·글자 1.3에서 넘침 없음 | 1 | 둘 다 | `test/today_study_graphs_an_test.dart` |
| `test/render/week_record_baseline/analysis_daily_time_baseline_test.dart` | 일주일 기록: 고른 날은 기준선에 표시 | 1 | 그리기 | `test/bf_week_widget_test.dart` |
| `test/render/week_record_baseline/week_record_baseline_test.dart` | 대시보드 일주일 기록: 기준선 표시, 아래 안내 글자 없음 | 1 | 둘 다 | `test/bf_week_widget_test.dart` |
| `test/logic/flows/usage_flows_test.dart` | 사용 흐름 F1~F10을 위젯 테스트 실행기로 돌리는 입구(선언은 integration_test/flows_1210.dart) | 0 | — | `test/flows/flows_1210_test.dart` |

새 파일 246개. 선언 697개 가운데 옮기는 것 517개, 그대로 두는 것 180개.

## 선언별 표

| 옛 위치 | 테스트 이름 | 분류 | 새 파일 |
|---|---|---|---|
| `integration_test/app_test.dart:9` | study_tracker 통합 구동 스모크 테스트 | 그리기 | 옮기지 않음(기기에서 도는 통합 테스트 자리) |
| `integration_test/flows_1210.dart:151` | F1 첫 실행 → 나에게 맞추기 | expect 없음 | 옮기지 않음(기기에서 도는 통합 테스트 자리) |
| `integration_test/flows_1210.dart:223` | F2 영역과 노드 만들기 | expect 없음 | 옮기지 않음(기기에서 도는 통합 테스트 자리) |
| `integration_test/flows_1210.dart:231` | F3 계획 세우기 | expect 없음 | 옮기지 않음(기기에서 도는 통합 테스트 자리) |
| `integration_test/flows_1210.dart:269` | F4 측정해서 기록 남기기 | expect 없음 | 옮기지 않음(기기에서 도는 통합 테스트 자리) |
| `integration_test/flows_1210.dart:323` | F5 확인 필요 처리와 사유 | expect 없음 | 옮기지 않음(기기에서 도는 통합 테스트 자리) |
| `integration_test/flows_1210.dart:372` | F6 분석과 회고 | expect 없음 | 옮기지 않음(기기에서 도는 통합 테스트 자리) |
| `integration_test/flows_1210.dart:397` | F7 루틴 만들고 체크 | expect 없음 | 옮기지 않음(기기에서 도는 통합 테스트 자리) |
| `integration_test/flows_1210.dart:422` | F8 복습 등록하고 미루기·완료 | expect 없음 | 옮기지 않음(기기에서 도는 통합 테스트 자리) |
| `integration_test/flows_1210.dart:462` | F9 투두 만들고 기한 정하기 | expect 없음 | 옮기지 않음(기기에서 도는 통합 테스트 자리) |
| `integration_test/flows_1210.dart:507` | F10 실시간이 아닌 기록 추가 | expect 없음 | 옮기지 않음(기기에서 도는 통합 테스트 자리) |
| `test/am2_reviews_test.dart:66` | 일일: 오늘 기록한 노드 목록, 하나씩 체크, 다 하면 성공 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 일일: 오늘 기록한 노드 목록, 하나씩 체크, 다 하면 성공 (1280 s=1.3)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/reminder/review_daily_test.dart` |
| `test/am2_reviews_test.dart:105` | 주간: 정한 요일부터 보이고 미루기 없음 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 주간: 정한 요일부터 보이고 미루기 없음 (1280 s=1.3)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/reminder/review_weekly_test.dart` |
| `test/am2_reviews_test.dart:139` | 끝낸 투두도 목록에 남는다(숨기기 버튼 없음) | 로직 | `test/logic/reminder/todo_done_stays_test.dart` |
| `test/am2_reviews_test.dart:155` | 간격: 성공·진행 중·만료 모두 목록에, 오늘 할 것이 없으면 다 했어요 | 로직 | `test/logic/reminder/review_interval_list_test.dart` |
| `test/am2_reviews_test.dart:187` | 주간: 그 주가 지나도록 다 안 하면 안 함으로 남음 | 로직 | `test/logic/reminder/review_weekly_test.dart` |
| `test/am2_reviews_test.dart:208` | 미루기: 일일만, 미룬 날로 옮겨지고 제한을 넘기면 만료 | 로직 | `test/logic/reminder/review_daily_test.dart` |
| `test/am2_reviews_test.dart:237` | 놓친 일일 복습은 미룬 것으로 센다 | 로직 | `test/logic/reminder/review_daily_test.dart` |
| `test/am2_reviews_test.dart:269` | 설정: 주간 복습 요일·일일·주간 알림 시각, 다시 켜도 남음 | 로직 | `test/logic/settings/review_settings_test.dart` |
| `test/am2_reviews_test.dart:297` | 알림함: 정한 시각부터, 복습 알림을 끄면 없음 | 로직 | `test/logic/common/inbox_review_time_test.dart` |
| `test/app_text_controller_af_test.dart:29` | 조합 중인 구간이 있어도 밑줄 없이 그린다(글자는 그대로) | 로직 | `test/logic/common/text_input_composing_test.dart` |
| `test/app_text_controller_af_test.dart:57` | 입력칸에 그려진 글자에도 밑줄 없음 | 로직 | `test/logic/common/text_input_composing_test.dart` |
| `test/app_text_controller_af_test.dart:79` | lib의 입력칸은 모두 AppTextEditingController를 쓴다 | 로직 | `test/logic/common/text_input_composing_test.dart` |
| `test/area_management_stage_c_test.dart:44` | 360: 목표 그래프 옆에 늘 붙은 상세 영역이 없고, 노드를 누르면 본문 자리에 상세 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 1280: 목표 그래프 옆에 늘 붙은 상세 영역이 없고, 노드를 누르면 본문 자리에 상세) | 로직 | `test/logic/planner_area/area_detail_placement_test.dart` |
| `test/area_management_stage_c_test.dart:60` | 360: 구조 편집은 전체 깊이 트리, 중간 노드도 접고 편다 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 1280: 구조 편집은 전체 깊이 트리, 중간 노드도 접고 편다) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_area/structure_tree_fold_test.dart` |
| `test/area_management_stage_c_test.dart:98` | 360: 기간 템플릿은 트리와 같은 줄, 접으면 한 주가 숨는다 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 1280: 기간 템플릿은 트리와 같은 줄, 접으면 한 주가 숨는다) | 로직 | `test/logic/planner_template/template_row_fold_test.dart` |
| `test/area_management_stage_c_test.dart:116` | 구조 편집 끌기: 중간 노드 순서를 바꾸는 동작이 상태에 남는다 | 로직 | `test/logic/planner_area/structure_reorder_drag_test.dart` |
| `test/area_management_stage_c_test.dart:130` | 폰 가로(heightCompact): 그래프·구조 편집·템플릿 레이아웃 오류 없음 | 로직 | `test/render/overflow/landscape_layout_test.dart` |
| `test/area_node_detail_test.dart:31` | 320 배율 1.0: 영역이 없으면 구조 편집이 먼저, 만든 노드는 이름을 눌러 상세 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 1280 배율 1.3: 영역이 없으면 구조 편집이 먼저, 만든 노드는 이름을 눌러 상세) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_area/empty_area_and_node_detail_test.dart` |
| `test/audit_stage1_test.dart:18` | #1 쉬는 동안에도 앱 시계는 실제 시계대로 측정 없이 2분 켜 두면 지금이 2분 흐름 | 로직 | `test/logic/tracker/app_clock_realtime_test.dart` |
| `test/audit_stage1_test.dart:28` | #1 쉬는 동안에도 앱 시계는 실제 시계대로 켜 두고 12분 뒤 시작하면 시작 시각이 지금 | 로직 | `test/logic/tracker/app_clock_realtime_test.dart` |
| `test/audit_stage1_test.dart:38` | #1 쉬는 동안에도 앱 시계는 실제 시계대로 10분 일시정지 뒤 다시 시작: 쉰 10분은 측정에서 빠짐 | 로직 | `test/logic/tracker/app_clock_realtime_test.dart` |
| `test/audit_stage1_test.dart:55` | #3 포모도로 사이클의 휴식은 기록하지 않음 집중 25 → 휴식 5 → 집중 2분에 멈춤: 구간 두 개, 합 27분 | 로직 | `test/logic/tracker/pomodoro_break_not_recorded_test.dart` |
| `test/audit_stage1_test.dart:79` | #3 포모도로 사이클의 휴식은 기록하지 않음 휴식 중에 일시정지해도 휴식은 빠짐 | 로직 | `test/logic/tracker/pomodoro_break_not_recorded_test.dart` |
| `test/audit_stage1_test.dart:100` | #3 포모도로 사이클의 휴식은 기록하지 않음 휴식 끔은 휴식이 없어 구간 하나 | 로직 | `test/logic/tracker/pomodoro_break_not_recorded_test.dart` |
| `test/audit_stage1_test.dart:121` | #4 시험 과목마다 실제 시작 시각 끝까지 치른 시험: 과목 기록이 단계 시작 시각에, 세션 머리는 전체 범위 | 로직 | `test/logic/tracker/exam_subject_start_times_test.dart` |
| `test/audit_stage1_test.dart:156` | #5 결과 창은 저장되고 다시 열면 다시 뜸 시험이 끝나 결과 창이 뜬 채 앱이 꺼짐 → 다시 열면 결과 창, 저장하면 기록 | 로직 | `test/logic/tracker/result_sheet_restore_test.dart` |
| `test/audit_stage1_test.dart:191` | #5 결과 창은 저장되고 다시 열면 다시 뜸 일반 측정 결과 창(구간·구간 이름 포함)도 다시 열면 그대로 | 로직 | `test/logic/tracker/result_sheet_restore_test.dart` |
| `test/audit_stage1_test.dart:216` | #2 측정 시간은 등록 여부와 상관없이 정확히 한 번 플래너에 등록 / #2 측정 시간은 등록 여부와 상관없이 정확히 한 번 등록 없이 넘기기 | 로직 | `test/logic/tracker/measured_time_registration_test.dart` |
| `test/audit_stage1_test.dart:255` | #2 측정 시간은 등록 여부와 상관없이 정확히 한 번 나중에 영역을 붙여 등록해도 시간이 그대로 | 로직 | `test/logic/tracker/measured_time_registration_test.dart` |
| `test/audit_stage2_test.dart:9` | #7 로그인·로그아웃이 다른 프로필 DB를 덮어쓰지 않음 게스트 → 로그인 → 고침 → 로그아웃 → 다시 로그인 | 로직 | `test/logic/account_sync/profile_db_isolation_test.dart` |
| `test/audit_stage2_test.dart:42` | #7 로그인·로그아웃이 다른 프로필 DB를 덮어쓰지 않음 오프라인 계정 UUID: 같은 아이디면 같고, 다른 아이디면 다름 | 로직 | `test/logic/account_sync/profile_db_isolation_test.dart` |
| `test/audit_stage2_test.dart:55` | #6 다시 켜도 로그인이 유지됨 로그인하고 고친 뒤 앱을 다시 켜면 그 계정과 그 데이터 | 로직 | `test/logic/account_sync/login_persistence_test.dart` |
| `test/audit_stage3_test.dart:19` | #9 구조 편집은 트리 루트를 그린다 예시 데이터에 새 영역을 더하면 구조 편집에 나옴 | 로직 | `test/logic/planner_area/structure_roots_and_order_test.dart` |
| `test/audit_stage3_test.dart:41` | #9 구조 편집은 트리 루트를 그린다 데이터 초기화 뒤 영역을 만들면 구조 편집에 나옴 | 로직 | `test/logic/planner_area/structure_roots_and_order_test.dart` |
| `test/audit_stage3_test.dart:52` | #9 구조 편집은 트리 루트를 그린다 드래그로 순서를 바꾸면 규칙에 루트 id로 남음 | 로직 | `test/logic/planner_area/structure_roots_and_order_test.dart` |
| `test/audit_stage4_test.dart:28` | 단조 시계: 기기 시각을 바꿔도 경과는 그대로 측정 중 기기 시각을 1시간 뒤로: 15분은 15분, 끝은 지금 벽시계 | 로직 | `test/logic/tracker/monotonic_clock_test.dart` |
| `test/audit_stage4_test.dart:47` | 단조 시계: 기기 시각을 바꿔도 경과는 그대로 일시정지 중 시각을 뒤로 돌려도 쉰 시간이 음수가 되지 않음 | 로직 | `test/logic/tracker/monotonic_clock_test.dart` |
| `test/audit_stage4_test.dart:63` | 앱이 죽으면 다시 열 때 기록을 고치게 물어봄 앱이 죽고 3시간 뒤 열기 / 앱이 죽으면 다시 열 때 기록을 고치게 물어봄 기기를 다시 켠 뒤 열기 | 로직 | `test/logic/tracker/crash_recovery_test.dart` |
| `test/audit_stage4_test.dart:92` | 앱이 죽으면 다시 열 때 기록을 고치게 물어봄 일시정지한 측정은 그대로 이어짐 | 로직 | `test/logic/tracker/crash_recovery_test.dart` |
| `test/audit_stage4_test.dart:108` | 앱이 죽으면 다시 열 때 기록을 고치게 물어봄 시험 중 앱이 죽음: 지금 과목이 앱이 죽은 기록 | 로직 | `test/logic/tracker/crash_recovery_test.dart` |
| `test/audit_stage4_test.dart:152` | 자정을 넘긴 기록 일 보기, 하루 시작 00:00: 23:00–24:00과 다음 날 00:00–01:00으로 나뉨 | 로직 | `test/logic/planner_calendar/midnight_crossing_records_test.dart` |
| `test/audit_stage4_test.dart:168` | 자정을 넘긴 기록 일 보기, 하루 시작 04:00: 23:00–01:00 한 덩어리(같은 하루 아래쪽) | 로직 | `test/logic/planner_calendar/midnight_crossing_records_test.dart` |
| `test/audit_stage4_test.dart:179` | 자정을 넘긴 기록 기록 고치기: 23:30–다음 날 00:30은 1시간으로 저장 | 로직 | `test/logic/planner_calendar/midnight_crossing_records_test.dart` |
| `test/audit_stage4_test.dart:206` | 주 시작 요일·나에게 맞추기 일요일 시작: 주 보기와 통계의 이번 주가 일요일부터 | 로직 | `test/logic/settings/week_start_day_test.dart` |
| `test/audit_stage4_test.dart:221` | 주 시작 요일·나에게 맞추기 나에게 맞추기에서 고른 값으로 설정을 열어도 멈추지 않음 | 로직 | `test/logic/settings/week_start_day_test.dart` |
| `test/audit_stage4_test.dart:262` | 하루 시작 시각을 바꿔도 지난 기록의 날짜는 그대로 04:00일 때 02:30에 잰 기록은 어제, 00:00으로 바꾼 뒤에도 어제 | 로직 | `test/logic/settings/day_start_change_keeps_past_test.dart` |
| `test/audit_stage4_test.dart:292` | 여러 구간 세션 측정 중 계획을 옮기면 구간마다 그 계획의 제목 | 로직 | `test/logic/tracker/multi_segment_session_test.dart` |
| `test/audit_stage4_test.dart:313` | 여러 구간 세션 마지막 구간만 대상이 없어도 플래너에 등록할 수 있음(앞 구간만 등록) | 로직 | `test/logic/tracker/multi_segment_session_test.dart` |
| `test/audit_stage4_test.dart:344` | 진행 중 시험의 템플릿이 없어져도 진행 중 시험은 시작할 때의 템플릿으로 감(목록에 없어도) | 로직 | `test/logic/tracker/exam_running_template_removed_test.dart` |
| `test/audit_stage4_test.dart:365` | 진행 중 시험의 템플릿이 없어져도 시험 전체 화면이 그려지고 끝까지 감 | 로직 | `test/logic/tracker/exam_running_template_removed_test.dart` |
| `test/audit_stage4_test.dart:383` | ∞ 보기 주 시작 요일 주 시작을 일요일로 하면 1행이 일요일부터, 머리 요일도 일부터 | 로직 | `test/logic/planner_infinite/week_start_row_test.dart` |
| `test/audit_stage5_test.dart:14` | 중간 노드 포모도로 시간 구조 편집에 중간 노드 줄이 있고, 정한 값을 그 아래 대상이 물려받음 | 로직 | `test/logic/tracker/node_timer_inherit_test.dart` |
| `test/audit_stage5_test.dart:52` | 고르기 창 새 노드 깊은 노드에서 + 로 만들면 그 노드 바로 아래 | 로직 | `test/logic/tracker/picker_new_node_test.dart` |
| `test/audit_stage5_test.dart:75` | 루틴 날짜 넘김 오늘 했음 표시는 다음 날 풀리고 알림함에 다시 뜸 | 로직 | `test/logic/reminder/routine_day_rollover_test.dart` |
| `test/audit_stage5_test.dart:93` | 복습 미루기 어제 놓친 복습을 미루면 미룸은 한 번만 늘어남 | 로직 | `test/logic/reminder/review_postpone_count_test.dart` |
| `test/audit_stage5_test.dart:117` | 투두 ↔ 플래너 계획 기한 창에서 명칭·기간·노드로 계획을 만들고, 완료는 양쪽이 같음 | 로직 | `test/logic/reminder/todo_to_plan_test.dart` |
| `test/audit_stage5_test.dart:174` | 계획 진행 계산 계획에 이은 한 일 기록의 양(숫자, 없으면 1)이 진행에 더해짐 | 로직 | `test/logic/planner/plan_progress_from_records_test.dart` |
| `test/audit_stage5_test.dart:203` | 새 id 연달아 만든 계획·기록·루틴·투두의 id가 겹치지 않음 | 로직 | `test/logic/data/new_ids_unique_test.dart` |
| `test/audit_stage5_test.dart:231` | 확인 필요 자동 생성 기한이 지났는데 기록이 없는 계획은 확인 필요가 되고, 기록이 있으면 안 됨 | 로직 | `test/logic/planner/needs_check_auto_test.dart` |
| `test/audit_stage6_test.dart:24` | 점유 시간은 기간 템플릿에서 칸 글자 "이름 시작–끝"을 읽음 | 로직 | `test/logic/planner_calendar/occupied_blocks_from_template_test.dart` |
| `test/audit_stage6_test.dart:31` | 점유 시간은 기간 템플릿에서 템플릿이 없으면 점유 블록 없음, 기간 안 그 요일에만 블록 | 로직 | `test/logic/planner_calendar/occupied_blocks_from_template_test.dart` |
| `test/audit_stage6_test.dart:64` | 점유 시간은 기간 템플릿에서 템플릿 기간 표시는 날짜에서 | 로직 | `test/logic/planner_calendar/occupied_blocks_from_template_test.dart` |
| `test/audit_stage6_test.dart:78` | 주·일 보기의 지금 시각 선은 실제 시계를 따름 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_calendar/now_line_real_clock_test.dart` |
| `test/audit_stage6_test.dart:94` | 글자·숫자는 데이터에서 회고 "지금 기준"은 저장한 조건으로 다시 계산(지어낸 +70분 없음) | 로직 | `test/logic/data/texts_from_data_test.dart` |
| `test/audit_stage6_test.dart:111` | 글자·숫자는 데이터에서 다음 주 계획 없는 영역은 계획에서 계산 | 로직 | `test/logic/data/texts_from_data_test.dart` |
| `test/audit_stage6_test.dart:134` | 글자·숫자는 데이터에서 간트 범위는 계획과 오늘을 품는 주들 | 로직 | `test/logic/data/texts_from_data_test.dart` |
| `test/audit_stage6_test.dart:146` | 글자·숫자는 데이터에서 동기화 줄은 마지막으로 올린 때에서 | 로직 | `test/logic/data/texts_from_data_test.dart` |
| `test/audit_stage6_test.dart:157` | 새 계획의 분량은 사용자가 넣은 값(없으면 0, 지어내지 않음) | 로직 | `test/logic/planner/new_plan_amount_test.dart` |
| `test/audit_stage6_test.dart:184` | 스낵바 글자는 한 줄 말줄임 | 그리기 | `test/render/snackbar/snackbar_one_line_test.dart` |
| `test/audit_stage6_test.dart:199` | 전체화면 타이머를 돌리면 원판 크기를 돌린 뒤의 칸에 맞춤(세로 폰을 눕힘) | 로직 | `test/render/ratio_size/fullscreen_rotate_dial_test.dart` |
| `test/audit_stage6_test.dart:241` | 시트 버튼은 고정(가로 폰 780×360, 글자 1.3배) 도움말 닫기 | 그리기 | `test/render/fixed_buttons/sheet_close_confirm_buttons_fixed_test.dart` |
| `test/audit_stage6_test.dart:248` | 시트 버튼은 고정(가로 폰 780×360, 글자 1.3배) 대상 고르기 확정 | 그리기 | `test/render/fixed_buttons/sheet_close_confirm_buttons_fixed_test.dart` |
| `test/audit_stage6_test.dart:255` | 시트 버튼은 고정(가로 폰 780×360, 글자 1.3배) 보기 만들기 저장 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/fixed_buttons/sheet_save_buttons_fixed_test.dart` |
| `test/audit_stage6_test.dart:267` | 시트 버튼은 고정(가로 폰 780×360, 글자 1.3배) 기록 고치기 저장 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/fixed_buttons/sheet_save_buttons_fixed_test.dart` |
| `test/audit_stage6_test.dart:321` | 안전 영역: 본문은 끝까지, 누르는 요소만 인셋을 피함 입력 화면(계획 입력) | 그리기 | `test/render/safe_area/safe_area_edges_test.dart` |
| `test/audit_stage6_test.dart:337` | 안전 영역: 본문은 끝까지, 누르는 요소만 인셋을 피함 로그인 화면 | 그리기 | `test/render/safe_area/safe_area_edges_test.dart` |
| `test/audit_stage6_test.dart:343` | 측정 결과 창 버튼은 아래 인셋(홈 표시줄) 밖 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/safe_area/result_sheet_inset_test.dart` |
| `test/audit_stage6_test.dart:362` | 전체 메뉴의 하위 항목: 지금 화면은 프라임 배경 + 흰 글자 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/nav_selection/full_menu_selection_test.dart` |
| `test/audit_stage6_test.dart:383` | 그래프 '최근 30일 활동'(결정 9: 30일 공부 시간으로 색 진하기) 노드 시간은 아래 노드 기록까지 더하고, 30일 밖은 뺌 | 로직 | `test/logic/analysis/graph_recent_30_days_test.dart` |
| `test/audit_stage6_test.dart:403` | 그래프 '최근 30일 활동'(결정 9: 30일 공부 시간으로 색 진하기) 칩을 고르면 가장 많이 한 노드가 가장 진하고, 상세에 30일 시간 | 로직 | `test/logic/analysis/graph_recent_30_days_test.dart` |
| `test/av_fixes_test.dart:45` | 대시보드 설정 기본 끌기 손잡이 없이 왼쪽 손잡이 하나, 손잡이로 순서 바꾸기 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/dashboard/widget_settings_drag_test.dart` |
| `test/av_fixes_test.dart:65` | 대시보드 설정 배치된 위젯을 목록 아래(배치되지 않은 구역)로 끌어내려 놓으면 빠진다 | 로직 | `test/logic/dashboard/widget_settings_drag_test.dart` |
| `test/av_fixes_test.dart:77` | 대시보드 설정 목록 안에서 놓으면 빠지지 않는다 | 로직 | `test/logic/dashboard/widget_settings_drag_test.dart` |
| `test/av_fixes_test.dart:86` | 캘린더 계획/기록 칸: 켜진 칸은 프라임 바탕 + 흰 글자, 굵기 차이 없음 | 그리기 | `test/render/selection_style/plan_record_toggle_style_test.dart` |
| `test/av_fixes_test.dart:110` | 측정 중 점·∞ 기준 점 색은 테마에 있고 다크 값이 따로 있다 | 로직 | `test/logic/common/theme_has_dot_colors_test.dart` |
| `test/av_fixes_test.dart:122` | light: 측정 중 점과 노란 점이 테마 색을 쓴다 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: dark: 측정 중 점과 노란 점이 테마 색을 쓴다) | 그리기 | `test/render/infinite_anchor_dot/dots_use_theme_colors_test.dart` |
| `test/av_fixes_test.dart:148` | ∞ 보기 노란 점은 AppColors.anchorDot | 그리기 | `test/render/infinite_anchor_dot/dots_use_theme_colors_test.dart` |
| `test/av_fixes_test.dart:166` | 나에게 맞추기 4/8: Enter로 하위를 넣은 뒤에도 입력칸 포커스 유지 | 로직 | `test/logic/onboarding/sub_input_focus_test.dart` |
| `test/az_decisions_test.dart:48` | AZ-1 ∞ 고른 날: 프라임 바탕 + 흰 글자, 굵게 안 함 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: AZ-1 ∞ 고른 날: 프라임 바탕 + 흰 글자, 굵게 안 함 (1280 s=1.3)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/selected_day_fill_test.dart` |
| `test/az_decisions_test.dart:76` | AZ-2 월 보기 날짜 → 작은 창, [일 보기]로 일 보기 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: AZ-2 월 보기 날짜 → 작은 창, [일 보기]로 일 보기 (1280 s=1.3)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_calendar/date_popup_test.dart` |
| `test/az_decisions_test.dart:128` | AZ-2 연 보기 날짜 → 작은 창, 창 밖을 누르면 닫힘 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: AZ-2 연 보기 날짜 → 작은 창, 창 밖을 누르면 닫힘 (1280 s=1.3)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_calendar/date_popup_test.dart` |
| `test/az_decisions_test.dart:156` | AZ-8 측정 방식: 지금 정하는 것 상자 없음, 설명 문장은 있음 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: AZ-8 측정 방식: 지금 정하는 것 상자 없음, 설명 문장은 있음 (1280 s=1.3)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/onboarding/measure_step_box_test.dart` |
| `test/az_decisions_test.dart:178` | AZ-7·AZ-6 설정: 반 칸 모양 이름, 기본 모드 고르기 | 그리기 | `test/logic/settings/half_cell_names_and_mode_choices_test.dart` |
| `test/az_decisions_test.dart:200` | AZ-6 기본 모드: 카운트업으로 두면 다시 켤 때 스톱워치 칸 | 로직 | `test/logic/settings/default_timer_mode_test.dart` |
| `test/az_decisions_test.dart:218` | AZ-3 날짜 항목에는 시각 종류가 없다(저장 형식: days·repeat만) | 로직 | `test/logic/planner_template/date_item_no_time_test.dart` |
| `test/bf_week_widget_test.dart:32` | 폭 320.0 배율 1.0: 대시보드 일주일 기록은 기준선 표시, 아래 안내 글자 없음 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 폭 1280.0 배율 1.3: 대시보드 일주일 기록은 기준선 표시, 아래 안내 글자 없음) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/week_record_baseline/week_record_baseline_test.dart` |
| `test/bf_week_widget_test.dart:52` | 분석 날짜별 시간도 대시보드와 같은 기준선 표시 | 그리기 | `test/render/week_record_baseline/analysis_daily_time_baseline_test.dart` |
| `test/bh_no_shadow_test.dart:51` | 테마: 떠 있는 버튼·대화상자·메뉴·시트·스낵바·카드 그림자 0 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/common/theme_shadow_zero_test.dart` |
| `test/bh_no_shadow_test.dart:83` | 전체 메뉴 서랍: 그림자 없음, 뒤 어두운 막은 그대로 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 전체 메뉴 서랍: 그림자 없음, 뒤 어두운 막은 그대로 (1280 s=1.3)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/no_shadow/no_shadow_test.dart` |
| `test/bh_no_shadow_test.dart:94` | ∞ 보기: 노란 점 번짐·고른 칸 고리 그림자 없음, 고리는 테두리 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: ∞ 보기: 노란 점 번짐·고른 칸 고리 그림자 없음, 고리는 테두리 (1280 s=1.3)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/no_shadow/no_shadow_test.dart` |
| `test/bh_no_shadow_test.dart:122` | 연·월 작은 창: elevation 0 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 연·월 작은 창: elevation 0 (1280 s=1.3)) | 로직 | `test/render/no_shadow/no_shadow_test.dart` |
| `test/bh_no_shadow_test.dart:137` | 대화상자·아래 시트·고르기 메뉴·스낵바: 그림자 없음 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 대화상자·아래 시트·고르기 메뉴·스낵바: 그림자 없음 (1280 s=1.3)) | 로직 | `test/render/no_shadow/no_shadow_test.dart` |
| `test/bh_no_shadow_test.dart:178` | 처음 사용 안내 말풍선: elevation 0 | 로직 | `test/render/no_shadow/no_shadow_test.dart` |
| `test/bi_time_wheel_test.dart:54` | 높이는 세 줄이고 예전(96)보다 낮다 | 로직 | `test/logic/common/time_wheel_look_test.dart` |
| `test/bi_time_wheel_test.dart:59` | 평소에는 값만, 만지면 세 칸 모두 앞뒤 값, 도는 것은 만진 칸뿐, 멈추면 숨김 | 로직 | `test/logic/common/time_wheel_look_test.dart` |
| `test/bi_time_wheel_test.dart:98` | 고른 값 뒤 둥근 바탕 상자 없음 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/time_wheel/time_wheel_no_selected_box_test.dart` |
| `test/bi_time_wheel_test.dart:113` | 설정 하루 시작 시각: 320 × 1.0 높이 고정 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 설정 하루 시작 시각: 1280 × 1.3 높이 고정) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/common/time_wheel_look_test.dart` |
| `test/calendar_day_start_test.dart:38` | day · 하루 시작 04:00: 01–02시 기록 자리와 지금 선 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: week · 하루 시작 00:00: 01–02시 기록 자리와 지금 선) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_calendar/day_start_axis_test.dart` |
| `test/calendar_day_start_test.dart:76` | 끌어 만들기: 하루 시작 04:00이면 맨 아래 칸이 03:30–04:00 | 로직 | `test/logic/planner_calendar/day_start_axis_test.dart` |
| `test/calendar_marks_l4_test.dart:51` | 세 구역의 추가 버튼은 같은 위젯·왼쪽 끝·높이 (320.0) … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 세 구역의 추가 버튼은 같은 위젯·왼쪽 끝·높이 (1280.0)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/common_skeleton/date_item_add_buttons_same_place_test.dart` |
| `test/calendar_marks_l4_test.dart:82` | 탭 이름은 템플릿, 플래너 디자인 설정에는 D-day·반복 일정이 없다 | 그리기 | `test/render/dday/template_tab_name_no_dday_in_design_settings_test.dart` |
| `test/calendar_marks_l4_test.dart:93` | D-day: 기본은 남은 날, 지난 날·둘 다로 바꿀 수 있다 | 로직 | `test/logic/planner_template/date_items_and_dday_test.dart` |
| `test/calendar_marks_l4_test.dart:126` | 날짜 항목 n일마다: 기준일부터 간격(일)마다, 숫자만 받는다 | 로직 | `test/logic/planner_template/date_items_and_dday_test.dart` |
| `test/calendar_marks_l4_test.dart:167` | 날짜 항목: 하루(색 자동) → 기간 → 반복 → 시각, 지우기는 확인 뒤 | 로직 | `test/logic/planner_template/date_items_and_dday_test.dart` |
| `test/calendar_marks_l4_test.dart:242` | 색을 고르면 그 색 | 로직 | `test/logic/planner_template/date_items_and_dday_test.dart` |
| `test/calendar_redesign_f_test.dart:64` | F-1 주 보기 시각 있는 계획은 그 일시의 날에 카드, 종일 줄은 없다(AT-4) | 로직 | `test/logic/planner_calendar/week_view_cards_test.dart` |
| `test/calendar_redesign_f_test.dart:89` | F-1 주 보기 나란히: 계획 왼쪽 반 · 기록 오른쪽 반 / 겹쳐: 겹치는 둘이 나란히 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_calendar/week_view_cards_test.dart` |
| `test/calendar_redesign_f_test.dart:116` | F-1 주 보기 보기 토글: 계획만·기록만, 둘 다 끌 수 없음, 다시 열어도 그대로 | 로직 | `test/logic/planner_calendar/week_view_cards_test.dart` |
| `test/calendar_redesign_f_test.dart:154` | F-3 월 보기 이은 기록은 계획 칩에 체크, 계획 없는 기록은 따로 칩 | 로직 | `test/logic/planner_calendar/month_view_chips_test.dart` |
| `test/calendar_redesign_f_test.dart:197` | F-3 월 보기 넘치면 +N, 누르면 그날 작은 창 → 일 보기 | 로직 | `test/logic/planner_calendar/month_view_chips_test.dart` |
| `test/calendar_redesign_f_test.dart:220` | F-4 간트 처음은 영역 줄만, 펼치면 하위, 접힘 상태는 저장 | 로직 | `test/logic/planner_gantt/gantt_rows_and_toggle_test.dart` |
| `test/calendar_redesign_f_test.dart:239` | F-4 간트 보기 토글: 기록만이면 계획 막대가 없다 | 로직 | `test/logic/planner_gantt/gantt_rows_and_toggle_test.dart` |
| `test/calendar_redesign_f_test.dart:262` | F-5 크기마다 같은 구조, 오류 없음 360×780 배율 1.0 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: F-5 크기마다 같은 구조, 오류 없음 844×390 배율 1.3) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/fixed_form/calendar_sizes_structure_test.dart` |
| `test/calendar_show_z_test.dart:49` | week: 한쪽만 보이면 남은 쪽이 열 폭 전체, 배치 버튼 꺼짐 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: day: 한쪽만 보이면 남은 쪽이 열 폭 전체, 배치 버튼 꺼짐) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_calendar/plan_record_show_toggle_test.dart` |
| `test/calendar_show_z_test.dart:93` | 기록 카드 제목은 노드 이름, 계획 카드는 계획 이름 | 로직 | `test/logic/planner_calendar/plan_record_show_toggle_test.dart` |
| `test/calendar_show_z_test.dart:111` | 노드가 없는 기록은 노드 없음 | 로직 | `test/logic/planner_calendar/plan_record_show_toggle_test.dart` |
| `test/catalog/catalog_shots_test.dart:466` | catalog shots (CATALOG_SHOTS=1일 때만) | expect 없음 | `test/render/catalog/catalog_shots_test.dart` |
| `test/catalog/catalog_shots_test.dart:480` | testWidgets(base, (t) async { (이름이 변수) | expect 없음 | `test/render/catalog/catalog_shots_test.dart` |
| `test/cleanup_j_test.dart:11` | J-1 목표 그래프: 안내 문장 없음, 2층 경로는 (2층) | 로직 | `test/logic/planner_area/goal_graph_no_hint_test.dart` |
| `test/cleanup_j_test.dart:37` | J-2 리마인더 화면에는 오늘 남은 것이 없다 | 그리기 | `test/logic/reminder/no_remaining_today_on_reminder_test.dart` |
| `test/cleanup_j_test.dart:45` | J-2 대시보드 리마인더 카드: 오늘 남은 것 = 루틴·복습·투두 남은 수 | 로직 | `test/logic/dashboard/reminder_card_remaining_test.dart` |
| `test/clock_fit_ac_test.dart:74` | 시험 원(선 두께 포함)은 칸 안: Size(300.0, 300.0) … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 시험 원(선 두께 포함)은 칸 안: Size(800.0, 500.0)) | 로직 | `test/render/ratio_size/clock_fits_cell_test.dart` |
| `test/clock_fit_ac_test.dart:90` | 포모도로 원판(눈금·아우라 포함)은 칸 안: Size(300.0, 300.0) … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 포모도로 원판(눈금·아우라 포함)은 칸 안: Size(800.0, 500.0)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/ratio_size/clock_fits_cell_test.dart` |
| `test/coachmark_frame_test.dart:9` | 틀 안에서도 강조와 설명 상자가 대상 자리에 온다 | 그리기 | `test/render/coachmark_help/coachmark_in_frame_test.dart` |
| `test/coachmark_o_test.dart:61` | 처음 들어오면 안내, 끝까지 보면 다시 안 뜸(저장), ? → 다시 보기로 다시 뜸 | 로직 | `test/logic/common/coachmark_first_visit_test.dart` |
| `test/coachmark_o_test.dart:98` | 건너뛰면 저장되고 다시 열어도 안 뜸, 데이터 초기화하면 다시 뜸 | 로직 | `test/logic/common/coachmark_first_visit_test.dart` |
| `test/coachmark_o_test.dart:119` | 미리보기(나에게 맞추기 둘러보기) 안에서는 안 뜸 | 로직 | `test/logic/common/coachmark_first_visit_test.dart` |
| `test/coachmark_o_test.dart:129` | 데이터가 없어도: 없는 대상은 건너뛰고 오류 없음 | 로직 | `test/logic/common/coachmark_first_visit_test.dart` |
| `test/coachmark_o_test.dart:147` | 320×640 배율 1.0: 설명 상자는 늘 화면 안 … (같은 선언이 이름만 바꿔 10번 돈다. 마지막: 844×390 배율 1.3: 설명 상자는 늘 화면 안) | 그리기 | `test/render/coachmark_help/coachmark_box_inside_screen_test.dart` |
| `test/dashboard_study_levels_r_test.dart:46` | 오늘 기록이 있는 노드만, 처음은 영역만 펼침, 상위 시간 = 하위 합 | 로직 | `test/logic/dashboard/today_study_levels_test.dart` |
| `test/dashboard_study_levels_r_test.dart:78` | 펼쳐서 측정 중인 노드까지: 측정 중 표시, 시간이 실시간으로 늘어남 | 로직 | `test/logic/dashboard/today_study_levels_test.dart` |
| `test/dashboard_study_levels_r_test.dart:107` | 만료된 노드라도 오늘 기록이 있으면 보인다 | 로직 | `test/logic/dashboard/today_study_levels_test.dart` |
| `test/dashboard_study_levels_r_test.dart:134` | 320×640 배율 1.3: 목록이 길어도 위젯 크기는 그대로, 목록만 스크롤 … (같은 선언이 이름만 바꿔 5번 돈다. 마지막: 844×390 배율 1.3: 목록이 길어도 위젯 크기는 그대로, 목록만 스크롤) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/dashboard/today_study_levels_test.dart` |
| `test/dashboard_tap_au_test.dart:30` | 오늘 공부 시간 → 트래커 기록, 오늘 묶음이 맨 위 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/dashboard/widget_tap_targets_test.dart` |
| `test/dashboard_tap_au_test.dart:80` | 하루 시작 시각 앞의 새벽 기록은 전날 묶음 | 로직 | `test/logic/dashboard/widget_tap_targets_test.dart` |
| `test/dashboard_tap_au_test.dart:110` | 확인 필요 → 확인 필요 목록(특이사항 목록의 처리할 것) | 로직 | `test/logic/dashboard/widget_tap_targets_test.dart` |
| `test/dashboard_widgets_s_test.dart:50` | 설정의 배치되지 않은 위젯에 새 위젯이 분류대로 나오고 넣으면 배치된다 | 로직 | `test/logic/dashboard/widget_catalog_test.dart` |
| `test/dashboard_widgets_s_test.dart:84` | 일주일 기록은 분석 소속, 누르면 분석으로 | 로직 | `test/logic/dashboard/widget_catalog_test.dart` |
| `test/dashboard_widgets_s_test.dart:93` | 오늘의 투두: 오늘 할 투두를 보이고 위젯 안에서 체크, 누르면 리마인더 투두 | 로직 | `test/logic/dashboard/widget_catalog_test.dart` |
| `test/dashboard_widgets_s_test.dart:118` | 오늘의 투두: 기한이 오늘에 걸친 것은 한 뒤에도 남고, 미래 기한은 안 보임 | 로직 | `test/logic/dashboard/widget_catalog_test.dart` |
| `test/dashboard_widgets_s_test.dart:149` | 내 영역: 만료 안 된 영역마다 이번 주 시간·오늘 계획 수 | 로직 | `test/logic/dashboard/widget_catalog_test.dart` |
| `test/dashboard_widgets_s_test.dart:182` | 내 영역: 줄을 누르면 영역 관리의 그 영역 그래프 | 로직 | `test/logic/dashboard/widget_catalog_test.dart` |
| `test/dashboard_widgets_s_test.dart:205` | 내 영역: [영역 추가]는 구조 편집의 새 영역 칸을 열고 바로 적는다 | 로직 | `test/logic/dashboard/widget_catalog_test.dart` |
| `test/dashboard_widgets_s_test.dart:229` | 내 영역: [계획 추가]는 노드 고르기를 열고, 고르면 그 노드로 계획 입력 | 로직 | `test/logic/dashboard/widget_catalog_test.dart` |
| `test/dashboard_widgets_s_test.dart:250` | 분석 위젯: 분석과 같은 계산, 기간을 바꾸면 따라 바뀐다 | 로직 | `test/logic/dashboard/widget_catalog_test.dart` |
| `test/dashboard_widgets_s_test.dart:282` | 비교 대상: 지난 기간 대비를 고르면 차이 줄이 나온다 | 로직 | `test/logic/dashboard/widget_catalog_test.dart` |
| `test/dashboard_widgets_s_test.dart:303` | 설정에서 기간·비교 칩을 고른다 | 로직 | `test/logic/dashboard/widget_catalog_test.dart` |
| `test/dashboard_widgets_s_test.dart:315` | 빈 상태: 한 줄 안내만, 위젯을 누르면 그 화면으로 | 로직 | `test/logic/dashboard/widget_catalog_test.dart` |
| `test/date_item_dots_at_test.dart:71` | 자리: 3개까지 점, 4개 이상이면 점 2 + (+) | 로직 | `test/logic/planner_template/date_item_dots_test.dart` |
| `test/date_item_dots_at_test.dart:80` | ∞ 보기: 항목 1개 → 오른쪽부터 첫 항목, 크기는 칸 비율 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: ∞ 보기: 항목 4개 → 오른쪽부터 첫 항목, 크기는 칸 비율) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_template/date_item_dots_test.dart` |
| `test/date_item_dots_at_test.dart:127` | 연·월·주·일 보기에도 점 | 로직 | `test/logic/planner_template/date_item_dots_test.dart` |
| `test/date_item_dots_at_test.dart:148` | ∞ 특이사항 열: 그 주 칸을 누르면 그 주 항목 목록 | 로직 | `test/logic/planner_template/date_item_dots_test.dart` |
| `test/date_time_picker_x_test.dart:49` | 달력은 설정의 주 시작 요일부터 | 로직 | `test/logic/common/date_time_picker_test.dart` |
| `test/date_time_picker_x_test.dart:67` | 빨간 날: 일요일·공휴일은 빨강, 평일은 아님 | 로직 | `test/logic/common/date_time_picker_test.dart` |
| `test/date_time_picker_x_test.dart:92` | 하루 시작(04:00) 뒤 자정을 넘긴 01시는 다음 날짜로 | 로직 | `test/logic/common/date_time_picker_test.dart` |
| `test/date_time_picker_x_test.dart:128` | 320×700 배율 1.0: 잘리지 않고 버튼이 화면 안 … (같은 선언이 이름만 바꿔 6번 돈다. 마지막: 1280×800 배율 1.3: 잘리지 않고 버튼이 화면 안) | 그리기 | `test/render/fixed_buttons/date_time_picker_buttons_inside_screen_test.dart` |
| `test/datetime_unify_t_test.dart:25` | 기록 고치기: 끝 날짜를 다음 날로 넣어 저장 | 로직 | `test/logic/common/time_range_input_test.dart` |
| `test/datetime_unify_t_test.dart:56` | 기록 고치기: 끝이 시작보다 이르거나 미래면 칸 아래 한 줄, 저장 막힘 | 로직 | `test/logic/common/time_range_input_test.dart` |
| `test/datetime_unify_t_test.dart:88` | 플래너 기록 입력: 하루 시작 시각을 넘는 기록을 넣고 두 날에 나뉨 | 로직 | `test/logic/common/time_range_input_test.dart` |
| `test/drawer_q_test.dart:83` | 600×900: 큰 항목·하위 항목 줄이 좌측 내비와 같은 모양 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 844×390: 큰 항목·하위 항목 줄이 좌측 내비와 같은 모양) | 그리기 | `test/render/nav_selection/full_menu_rows_same_as_side_nav_test.dart` |
| `test/drawer_q_test.dart:129` | 320 배율 1.0: 전체 메뉴는 같은 줄 위젯, 펼치기 표시로 하위 항목을 접고 편다 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 600 배율 1.3: 전체 메뉴는 같은 줄 위젯, 펼치기 표시로 하위 항목을 접고 편다) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/common/full_menu_rows_fold_test.dart` |
| `test/exam_skip_j3_test.dart:41` | 일반 화면: 넘기기 → 취소면 단계 그대로 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 전체화면: 넘기기 → 취소면 단계 그대로) | 로직 | `test/logic/tracker/exam_skip_subject_test.dart` |
| `test/exam_skip_j3_test.dart:58` | 일반 화면: 넘기기 → 넘기기면 다음 단계 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 전체화면: 넘기기 → 넘기기면 다음 단계) | 로직 | `test/logic/tracker/exam_skip_subject_test.dart` |
| `test/exam_skip_j3_test.dart:70` | 마지막 과목은 시험을 마칠지 묻는다 | 로직 | `test/logic/tracker/exam_skip_subject_test.dart` |
| `test/exam_skip_j3_test.dart:85` | J-4 일반 화면: 과목 중 가운데 버튼은 일시정지 모양 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: J-4 전체화면: 과목 중 가운데 버튼은 일시정지 모양) | 로직 | `test/logic/tracker/exam_skip_subject_test.dart` |
| `test/exam_timeline_h4_test.dart:24` | 과목 하나(쉬는 시간 포함 복합이어도): 타임라인 없음 | 로직 | `test/logic/tracker/exam_timeline_test.dart` |
| `test/exam_timeline_h4_test.dart:38` | 과목 둘 이상: 타임라인 있음 | 로직 | `test/logic/tracker/exam_timeline_test.dart` |
| `test/first_run_test.dart:28` | 저장된 것이 없는 첫 실행: 로그인 화면이 먼저 뜬다 | 로직 | `test/logic/onboarding/first_run_flow_test.dart` |
| `test/first_run_test.dart:35` | 게스트로 시작하면 나에게 맞추기로 간다 | 로직 | `test/logic/onboarding/first_run_flow_test.dart` |
| `test/first_run_test.dart:43` | 나에게 맞추기를 마치면 다시 가로채지 않는다 | 로직 | `test/logic/onboarding/first_run_flow_test.dart` |
| `test/first_run_test.dart:54` | 이미 쓰던 데이터(마침 표시가 없는 저장본)는 가로채지 않는다 | 로직 | `test/logic/onboarding/first_run_flow_test.dart` |
| `test/fullscreen_clock_ratio_test.dart:58` | 폰 세로 dial: 짧은 변의 0.85 … (같은 선언이 이름만 바꿔 32번 돈다. 마지막: 태블릿 가로 exam 회전: 짧은 변의 0.85) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/ratio_size/fullscreen_clock_short_side_ratio_test.dart` |
| `test/fullscreen_clock_ratio_test.dart:78` | 버튼은 시계 위에 떠 있고 자동으로 숨었다가 탭하면 다시 보인다 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/tracker/fullscreen_buttons_auto_hide_test.dart` |
| `test/goal_graph_area_o_test.dart:23` | 처음에는 첫 영역, 고르면 그 영역 그래프와 이름, 다시 열어도 그대로 | 로직 | `test/logic/planner_area/goal_graph_area_pick_test.dart` |
| `test/goal_graph_area_o_test.dart:63` | 고른 영역이 만료되면 빈칸 대신 첫 영역 | 로직 | `test/logic/planner_area/goal_graph_area_pick_test.dart` |
| `test/goal_graph_area_o_test.dart:76` | 영역 이름을 바꾸면: 트리 노드에 이어진 칸은 남고 경로 글자뿐인 칸은 빠진다 | 로직 | `test/logic/planner_area/goal_graph_area_pick_test.dart` |
| `test/goal_graph_area_o_test.dart:108` | 320.0 폭 1.3배: 영역 이름 칸이 비지 않고 넘치지 않음 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 600.0 폭 1.3배: 영역 이름 칸이 비지 않고 넘치지 않음) | 그리기 | `test/render/overflow/goal_graph_area_name_no_overflow_test.dart` |
| `test/hierarchy_timer_test.dart:71` | 측정·구간 중간 노드(수학)를 잼: 기록 구간 하나가 그 노드 | 로직 | `test/logic/tracker/node_segments_test.dart` |
| `test/hierarchy_timer_test.dart:90` | 측정·구간 노드를 바꾸면 구간이 끊기고 바로 이어짐, 상위 계층 기록은 저장 안 함 | 로직 | `test/logic/tracker/node_segments_test.dart` |
| `test/hierarchy_timer_test.dart:117` | 측정·구간 이 계층만 멈추면 재는 노드를 부모로 옮겨 계속 잼 | 로직 | `test/logic/tracker/node_segments_test.dart` |
| `test/hierarchy_timer_test.dart:132` | 측정·구간 위 계층을 멈추면 그 아래까지 빠지고, 루트를 멈추면 측정 끝 | 로직 | `test/logic/tracker/node_segments_test.dart` |
| `test/hierarchy_timer_test.dart:147` | 측정·구간 상위 합산 = 자손 구간 합(계층별 시간) | 로직 | `test/logic/tracker/node_segments_test.dart` |
| `test/hierarchy_timer_test.dart:177` | 측정·구간 일시정지는 구간을 닫고, 다시 시작하면 같은 노드로 새 구간 | 로직 | `test/logic/tracker/node_segments_test.dart` |
| `test/hierarchy_timer_test.dart:196` | 측정·구간 측정 중 노드를 옮겨도 집중·휴식 시간은 시작할 때 값 | 로직 | `test/logic/tracker/node_segments_test.dart` |
| `test/hierarchy_timer_test.dart:207` | 측정·구간 결과 창에서 대상을 고르면: 여러 노드를 쟀으면 노드 없던 구간에만 | 로직 | `test/logic/tracker/node_segments_test.dart` |
| `test/hierarchy_timer_test.dart:229` | 화면 측정 중에도 트래커에 계층별 시간 표시 없음, 시계·버튼 위치 그대로 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/tracker/measuring_target_test.dart` |
| `test/hierarchy_timer_test.dart:246` | 화면 측정 중 대상 칸: 지금 노드 자리에서 열고, 지금 → 앞으로 확인 후 옮김 | 로직 | `test/logic/tracker/measuring_target_test.dart` |
| `test/hierarchy_timer_test.dart:276` | 화면 설정에서 확인 창을 끄면 고르는 즉시 옮김(뼈대 설계: 끄면 묻지 않고 바로 적용) | 로직 | `test/logic/tracker/measuring_target_test.dart` |
| `test/hierarchy_timer_test.dart:302` | 화면 고르기 창 계획 연결 단계: 계획 막대만, 하드코딩된 오늘 할 일은 없음 | 로직 | `test/logic/tracker/measuring_target_test.dart` |
| `test/hierarchy_timer_test.dart:321` | 화면 고르기 창: 하위 칩(하위 개수)로 내려가 중간 노드 확정 | 로직 | `test/logic/tracker/measuring_target_test.dart` |
| `test/hierarchy_timer_test.dart:350` | 화면 결과 창: 계획 없는 대상이면 계획 체크가 안 뜨고, 고를 때 연결한 계획만 기록에 | 로직 | `test/logic/tracker/result_sheet_plans_test.dart` |
| `test/hierarchy_timer_test.dart:382` | 화면 결과 창 계층별 시간, 기록 탭은 세션 머리 줄 아래 구간 | 로직 | `test/logic/tracker/result_sheet_plans_test.dart` |
| `test/hierarchy_timer_test.dart:440` | v3 → v4 마이그레이션 기록: laneId → 같은 id 노드, area만 → 영역 루트, 세션마다 구간 하나 | 로직 | `test/logic/data/migration_v3_v4_measure_test.dart` |
| `test/hierarchy_timer_test.dart:456` | v3 → v4 마이그레이션 대상: area+mid → 영역 아래 그 이름 노드, laneId → 그 노드 | 로직 | `test/logic/data/migration_v3_v4_measure_test.dart` |
| `test/hierarchy_timer_test.dart:473` | v3 → v4 마이그레이션 측정 중이던 것: 하위 대상은 버리고 지금까지를 구간 하나로 | 로직 | `test/logic/data/migration_v3_v4_measure_test.dart` |
| `test/hierarchy_timer_test.dart:512` | v3 → v4 마이그레이션 다시 돌려도 같고, 불러오면 노드 경로로 보임 | 로직 | `test/logic/data/migration_v3_v4_measure_test.dart` |
| `test/hierarchy_timer_test.dart:525` | v3 → v4 마이그레이션 트리 계산: 노드 총 시간 = 그 노드와 자손 구간 합 | 로직 | `test/logic/data/migration_v3_v4_measure_test.dart` |
| `test/holidays_l3_test.dart:12` | 월 보기: 공휴일·대체공휴일 빨강, 대체공휴일만 끄면 원래 공휴일만 | 로직 | `test/logic/planner_calendar/holiday_marks_test.dart` |
| `test/infinite_ba_test.dart:57` | 1칸 폭 열: 머리는 색 점, 열 이름은 막대 안에 세로로 (s=1.0) … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 1칸 폭 열: 머리는 색 점, 열 이름은 막대 안에 세로로 (s=1.3)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/column_heads_test.dart` |
| `test/infinite_ba_test.dart:108` | 기간 줄(주차·D-day)은 영역마다 한 줄: 가운데 단계에는 없음 (year) … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 기간 줄(주차·D-day)은 영역마다 한 줄: 가운데 단계에는 없음 (day)) | 로직 | `test/logic/planner_infinite/column_heads_test.dart` |
| `test/infinite_ba_test.dart:139` | BA-1 1·3·7 버튼 따로 정한 열·접힌 영역·가운데 단계까지 모두 같은 칸 수 | 로직 | `test/logic/planner_infinite/column_width_buttons_test.dart` |
| `test/infinite_ba_test.dart:169` | BA-1 1·3·7 버튼 누를 때마다 1 → 3 → 7 → 1, 매번 모든 열이 같은 값 | 로직 | `test/logic/planner_infinite/column_width_buttons_test.dart` |
| `test/infinite_ba_test.dart:189` | BA-2 노란 점 머리 위까지 끌어 첫 줄(0)에 놓은 뒤에도 다시 끌 수 있다(마우스) | 로직 | `test/logic/planner_infinite/anchor_dot_drag_test.dart` |
| `test/infinite_ba_test.dart:208` | BA-2 노란 점 머리 툴팁은 위로 떠 본문을 덮지 않는다 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/infinite_head/head_tooltip_above_body_test.dart` |
| `test/infinite_ba_test.dart:230` | BA-3 week: 노란 점 중심은 특이사항 열 오른쪽 세로선 위 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: BA-3 month: 노란 점 중심은 특이사항 열 오른쪽 세로선 위) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/infinite_anchor_dot/anchor_dot_center_on_grid_test.dart` |
| `test/infinite_ba_test.dart:252` | BA-4 접힌 노드 머리 접힌 영역·가운데 단계: 1칸 열 하나, 이름 칸 아래는 접기 버튼(빈 칸 없음) | 로직 | `test/logic/planner_infinite/folded_node_head_test.dart` |
| `test/infinite_ba_test.dart:304` | BA-4 접힌 노드 머리 화면: 다단계 영역을 접으면 1칸만 남는다(하위 열·계획 막대 없음) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/folded_node_head_test.dart` |
| `test/infinite_head_aq_test.dart:58` | 접힘: 5×3 배치 | 그리기 | `test/render/infinite_head/left_head_5x3_10x3_test.dart` |
| `test/infinite_head_aq_test.dart:67` | 펼침: 10×3 배치, 요일 7칸 | 그리기 | `test/render/infinite_head/left_head_5x3_10x3_test.dart` |
| `test/infinite_head_aq_test.dart:77` | 가로 접힘 초기화 버튼이 없고 특이사항 머리에 글자 이름이 없다 | 그리기 | `test/render/infinite_head/left_head_5x3_10x3_test.dart` |
| `test/infinite_head_aq_test.dart:92` | 달력 접기 버튼은 주 단위에서만 누를 수 있다 | 로직 | `test/logic/planner_infinite/calendar_fold_button_and_unit_heads_test.dart` |
| `test/infinite_head_aq_test.dart:127` | 연 단위: 머리 칸이 본문 열과 맞고 열 이름이 있다 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 일 단위: 머리 칸이 본문 열과 맞고 열 이름이 있다) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/calendar_fold_button_and_unit_heads_test.dart` |
| `test/infinite_head_aw_test.dart:49` | 접힘 5×3: 연·월·특이사항 머리는 2·3줄을 하나로 병합한 칸 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 펼침 10×3: 연·월·특이사항 머리는 2·3줄을 하나로 병합한 칸) | 그리기 | `test/render/infinite_head/left_head_merged_cells_test.dart` |
| `test/infinite_head_aw_test.dart:98` | 주 단위 본문 월 라벨에는 "월"이 없다(숫자만), 연도는 네 자리 세로 | 로직 | `test/logic/planner_infinite/body_month_year_labels_numbers_only_test.dart` |
| `test/infinite_head_aw_test.dart:122` | 월·연 단위 본문 칸도 머리에 단위가 있으므로 숫자만 | 로직 | `test/logic/planner_infinite/body_month_year_labels_numbers_only_test.dart` |
| `test/infinite_head_min3_bc_test.dart:79` | 모델 영역이 없으면 3행 | 로직 | `test/logic/planner_infinite/head_min_three_rows_test.dart` |
| `test/infinite_head_min3_bc_test.dart:84` | 모델 영역만 있거나(1단계) 영역 + 대상(2단계)이어도 3행 | 로직 | `test/logic/planner_infinite/head_min_three_rows_test.dart` |
| `test/infinite_head_min3_bc_test.dart:109` | 모델 4단계 영역이면 4행 | 로직 | `test/logic/planner_infinite/head_min_three_rows_test.dart` |
| `test/infinite_head_min3_bc_test.dart:120` | 빈 상태: 머리 3줄, 왼쪽은 1줄·2줄 요일·3줄 요일 이름 | 로직 | `test/logic/planner_infinite/head_min_three_rows_test.dart` |
| `test/infinite_head_min3_bc_test.dart:130` | 얕은 영역만: 머리 3줄 그대로 | 로직 | `test/logic/planner_infinite/head_min_three_rows_test.dart` |
| `test/infinite_head_min3_bc_test.dart:141` | 깊은 영역: 분류 머리가 단계 수만큼, 왼쪽은 2줄이 늘어난다 | 그리기 | `test/render/infinite_head/head_deep_area_rows_test.dart` |
| `test/infinite_header_l1_test.dart:28` | 머리줄에는 트리 노드 이름만(계획 제목 없음), 행 수는 트리에서 | 그리기 | `test/render/infinite_head/head_names_from_tree_test.dart` |
| `test/infinite_header_l1_test.dart:43` | 노드를 보이면 행이 늘고 왼쪽 위 윗줄은 맨 위에 고정(K-1) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/head_rows_and_fold_button_test.dart` |
| `test/infinite_header_l1_test.dart:80` | 접기 버튼: 누르면 하위가 한 열로 접히고 저장, 다시 누르면 풀림 | 로직 | `test/logic/planner_infinite/head_rows_and_fold_button_test.dart` |
| `test/infinite_labels_ai_test.dart:62` | 주 단위: 달마다 월 칸 하나(그 달에 시작하는 주 수만큼), 연도는 세로 4글자 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/year_month_labels_test.dart` |
| `test/infinite_labels_ai_test.dart:111` | 스크롤: 라벨은 묶음 안에서 화면 위에 붙었다가 묶음 끝에서 밀려난다 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/year_month_labels_test.dart` |
| `test/infinite_labels_ai_test.dart:152` | 주 시작 요일을 바꾸면 묶음이 바뀐다 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/year_month_labels_test.dart` |
| `test/infinite_labels_ai_test.dart:173` | day 단위도 같은 규칙: 연도 세로, 묶음 하나 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: month 단위도 같은 규칙: 연도 세로, 묶음 하나) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/year_month_labels_test.dart` |
| `test/infinite_labels_ai_test.dart:196` | 달력을 접어도 같은 규칙 | 로직 | `test/logic/planner_infinite/year_month_labels_test.dart` |
| `test/infinite_lone_area_ar_test.dart:40` | 하위 없는 영역: 빈 줄 칸 없이 영역 칸 병합(3행) … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 하위 없는 영역: 빈 줄 칸 없이 영역 칸 병합(4행 이상)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/lone_area_merge_test.dart` |
| `test/infinite_view_stage_b_test.dart:38` | 큰 화면에서도 오른쪽 상세 영역이 없다(B-4) | 로직 | `test/logic/planner_infinite/no_side_detail_test.dart` |
| `test/infinite_view_stage_b_test.dart:48` | 노란 점: 꾹 눌러 두 칸 내리면 저장값 2, 점도 두 칸 아래 | 로직 | `test/logic/planner_infinite/anchor_dot_scroll_test.dart` |
| `test/infinite_view_stage_b_test.dart:65` | 노란 점: 스크롤 영역 위에서 바로 끌어도 점만 움직임(touch) … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 노란 점: 스크롤 영역 위에서 바로 끌어도 점만 움직임(mouse)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/anchor_dot_scroll_test.dart` |
| `test/infinite_view_stage_b_test.dart:95` | 노란 점은 스크롤해도 같은 자리, 스크롤은 격자선에 맞춰 멈춘다 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/anchor_dot_scroll_test.dart` |
| `test/infinite_view_stage_b_test.dart:117` | 끝없이 내려가도 오늘 버튼으로 돌아온다(범위 무한) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/endless_range_test.dart` |
| `test/infinite_view_stage_b_test.dart:137` | 좌측 상단 칸 수 버튼은 연 단위에서도 1·3·7을 돈다 | 로직 | `test/logic/planner_infinite/cell_count_units_test.dart` |
| `test/infinite_view_stage_b_test.dart:155` | year 단위: 전체 1칸 뒤 열 하나를 3·7로 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: day 단위: 전체 1칸 뒤 열 하나를 3·7로) | 로직 | `test/logic/planner_infinite/cell_count_units_test.dart` |
| `test/infinite_view_stage_b_test.dart:181` | 연 단위: 왼쪽 연도 줄과 본문 오늘 선이 같은 줄에 있다 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/year_row_matches_today_line_test.dart` |
| `test/infinite_view_stage_b_test.dart:205` | 360×780 연 단위: 레이아웃 오류 없음 … (같은 선언이 이름만 바꿔 16번 돈다. 마지막: 844×390 일 단위: 레이아웃 오류 없음) | 그리기 | `test/render/overflow/infinite_units_no_layout_error_test.dart` |
| `test/input_host_y_test.dart:35` | 영역 관리에서 연 계획 입력: 제목은 앱 바에 한 번, 하위 탭 줄 숨김 | 로직 | `test/logic/common/input_screen_host_test.dart` |
| `test/input_host_y_test.dart:50` | 저장하면 연 곳(영역 관리)으로 | 로직 | `test/logic/common/input_screen_host_test.dart` |
| `test/input_host_y_test.dart:63` | 대시보드에서 연 계획 입력은 나가면 대시보드로 | 로직 | `test/logic/common/input_screen_host_test.dart` |
| `test/input_host_y_test.dart:77` | 손대지 않았으면 내비로 바로 나가고, 입력은 남지 않는다 | 로직 | `test/logic/common/input_screen_host_test.dart` |
| `test/input_host_y_test.dart:89` | 입력한 뒤 내비로 나가면 확인: 계속 작성은 그대로, 나가기는 버리고 이동 | 로직 | `test/logic/common/input_screen_host_test.dart` |
| `test/input_host_y_test.dart:115` | 앱 바 알림·뒤로가기도 같은 확인 | 로직 | `test/logic/common/input_screen_host_test.dart` |
| `test/input_host_y_test.dart:134` | 넓은 창의 좌측 내비도 같은 확인 | 로직 | `test/logic/common/input_screen_host_test.dart` |
| `test/input_host_y_test.dart:147` | 리마인더 투두 추가도 같은 틀: 앱 바 제목, 저장 뒤 리마인더 | 로직 | `test/logic/common/input_screen_host_test.dart` |
| `test/layout_overflow_test.dart:1292` | Noto Sans KR이 실제로 불러와졌다 (테스트 글꼴 Ahem이 아님) | 그리기 | `test/render/overflow/layout_overflow_test.dart` |
| `test/layout_overflow_test.dart:1314` | 빈 상태 대시보드 w=320 s=1.0 … (같은 선언이 이름만 바꿔 376번 돈다. 마지막: 빈 상태 온보딩/측정 방식 시험 w=1280 s=1.3) | 그리기 | `test/render/overflow/layout_overflow_test.dart` |
| `test/layout_overflow_test.dart:1329` | 대시보드 w=320 s=1.0 … (같은 선언이 이름만 바꿔 1016번 돈다. 마지막: 온보딩/측정 방식 시험 w=1280 s=1.3) | 그리기 | `test/render/overflow/layout_overflow_test.dart` |
| `test/layout_overflow_test.dart:1338` | 페이지/설정 w=360 s=1.0 … (같은 선언이 이름만 바꿔 6번 돈다. 마지막: 페이지/설정 w=395 s=1.3) | 그리기 | `test/render/overflow/layout_overflow_test.dart` |
| `test/layout_overflow_test.dart:1349` | 입력/기록 크기 780x360 s=1.0 … (같은 선언이 이름만 바꿔 144번 돈다. 마지막: 온보딩/측정 방식 시험 크기 320x640 s=1.3) | 그리기 | `test/render/overflow/layout_overflow_test.dart` |
| `test/layout_overflow_test.dart:1364` | 대시보드 가로 844x390 s=1.0 … (같은 선언이 이름만 바꿔 120번 돈다. 마지막: 대시보드/모든 위젯 가로 740x360 s=1.3) | 그리기 | `test/render/overflow/layout_overflow_test.dart` |
| `test/leave_block_j5_test.dart:31` | 시험 중 하단 내비 → 트래커 그대로, 스낵바 | 로직 | `test/logic/tracker/exam_leave_block_test.dart` |
| `test/leave_block_j5_test.dart:42` | 시험 중 notifier로 옮겨도 막힌다(전체 메뉴·딥 이동 공통) | 로직 | `test/logic/tracker/exam_leave_block_test.dart` |
| `test/leave_block_j5_test.dart:54` | 시험 중 뒤로가기 → 그대로, 스낵바 | 로직 | `test/logic/tracker/exam_leave_block_test.dart` |
| `test/leave_block_j5_test.dart:65` | 시험 중에도 열리는 것: 알림·프로필·타이머 설정 페이지, 기록의 플래너 바로가기 | 로직 | `test/logic/tracker/exam_leave_block_test.dart` |
| `test/leave_block_j5_test.dart:91` | 포모도로 중 하단 내비 → 옮겨지고, 돌아오면 측정이 이어짐 | 로직 | `test/logic/tracker/exam_leave_block_test.dart` |
| `test/measurement_rules_test.dart:120` | 측정 중에는 그 칸에만 머묾 포모도로 측정 중: 다른 두 칸 막힘, 기록은 열리고 돌아오면 측정 칸 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 측정 중에는 그 칸에만 머묾 시험 측정 중: 다른 두 칸 막힘, 기록은 열리고 돌아오면 측정 칸) | 로직 | `test/logic/tracker/one_measurement_at_a_time_test.dart` |
| `test/measurement_rules_test.dart:153` | 측정 중에는 그 칸에만 머묾 측정이 없으면 기록에서 돌아갈 때 마지막으로 보던 칸 | 로직 | `test/logic/tracker/one_measurement_at_a_time_test.dart` |
| `test/measurement_rules_test.dart:163` | 측정 중 다른 측정 시작 막힘 일반 타이머 측정 중: 시험 시작 막힘, 측정 그대로 | 로직 | `test/logic/tracker/one_measurement_at_a_time_test.dart` |
| `test/measurement_rules_test.dart:175` | 측정 중 다른 측정 시작 막힘 결과 창이 떠 있으면 새 측정도 막힘 | 로직 | `test/logic/tracker/one_measurement_at_a_time_test.dart` |
| `test/measurement_rules_test.dart:188` | 측정 중 다른 측정 시작 막힘 일반 타이머와 시험이 동시에 있는 상태는 만들 수 없음(assert) | 로직 | `test/logic/tracker/one_measurement_at_a_time_test.dart` |
| `test/measurement_rules_test.dart:218` | 저장 → 다시 열기: 측정과 측정 칸 복원 포모도로 / 저장 → 다시 열기: 측정과 측정 칸 복원 스톱워치 / 저장 → 다시 열기: 측정과 측정 칸 복원 시험 | 로직 | `test/logic/tracker/measurement_restore_test.dart` |
| `test/measurement_rules_test.dart:240` | 저장 → 다시 열기: 측정과 측정 칸 복원 측정이 없는 저장본을 합치면 남아 있던 측정이 지워짐 | 로직 | `test/logic/tracker/measurement_restore_test.dart` |
| `test/measurement_rules_test.dart:251` | 백그라운드: 쉬는 동안의 시간이 반영됨 스톱워치 30분: 복귀 즉시 1800초 | 로직 | `test/logic/tracker/background_elapsed_test.dart` |
| `test/measurement_rules_test.dart:262` | 백그라운드: 쉬는 동안의 시간이 반영됨 시험: 경계를 두 번 지나도 각 단계는 경계 시각에 시작 | 로직 | `test/logic/tracker/background_elapsed_test.dart` |
| `test/measurement_rules_test.dart:285` | 백그라운드: 쉬는 동안의 시간이 반영됨 시험: 끝날 시각을 지나 돌아오면 결과 창, 끝은 마지막 경계 시각 | 로직 | `test/logic/tracker/background_elapsed_test.dart` |
| `test/measurement_rules_test.dart:305` | 시험 템플릿 종류: 저장 값은 예전 문자열 그대로 | 로직 | `test/logic/tracker/exam_template_kind_storage_test.dart` |
| `test/motivation_empty_ap_test.dart:14` | 처음 상태의 문구는 빈 값, 띠 보이기는 켜짐 | 로직 | `test/logic/settings/motivation_text_default_test.dart` |
| `test/motivation_empty_ap_test.dart:20` | 처음에는 대시보드 띠 없음, 문구를 넣으면 보이고 비우면 다시 없음 | 로직 | `test/logic/settings/motivation_text_default_test.dart` |
| `test/motivation_empty_ap_test.dart:39` | 설정 문구 입력칸: 비어 있고 힌트가 보임 | 그리기 | `test/render/onboarding/motivation_input_empty_with_hint_test.dart` |
| `test/motivation_empty_ap_test.dart:51` | 나에게 맞추기 마지막 단계: 줄마다 힌트, 비우면 미리보기 띠 없음 | 로직 | `test/logic/settings/motivation_text_default_test.dart` |
| `test/motivation_hint_ax_test.dart:18` | 힌트 문장은 하나, 예시·인용 없음 | 로직 | `test/logic/settings/motivation_hint_test.dart` |
| `test/motivation_hint_ax_test.dart:30` | 320: 설정·나에게 맞추기 8/8 힌트가 같은 한 줄 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 1280: 설정·나에게 맞추기 8/8 힌트가 같은 한 줄) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/onboarding/motivation_hint_same_one_line_test.dart` |
| `test/nav_and_wrap_test.dart:86` | 프라임 컬러는 한 곳(AppColors.primaryColor)에서 라이트·다크 공통 | 로직 | `test/logic/common/prime_color_single_source_test.dart` |
| `test/nav_and_wrap_test.dart:101` | 하단 내비: 선택 칸은 프라임 배경 + 흰 아이콘·글자 | 그리기 | `test/render/nav_selection/bottom_nav_selection_test.dart` |
| `test/nav_and_wrap_test.dart:121` | 미니 탭: 캡슐, 아이콘 옆 이름 한 줄, 선택 표시 통일, 제안한 아이콘 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/nav_selection/mini_tab_and_rail_selection_test.dart` |
| `test/nav_and_wrap_test.dart:228` | 좌측 레일·서랍: 선택 행은 프라임 배경 + 흰 글자, 알약 없음 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/nav_selection/mini_tab_and_rail_selection_test.dart` |
| `test/nav_and_wrap_test.dart:293` | 잘린 글자 전체 보기 길게 누르면 전체 글자, 떼면 잠시 뒤 닫힘 | 로직 | `test/logic/common/truncated_text_reveal_test.dart` |
| `test/nav_and_wrap_test.dart:309` | 잘린 글자 전체 보기 앱이 창 안의 틀에서 옮겨지고 줄어도 말풍선은 누른 자리 바로 위 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/common/truncated_text_reveal_test.dart` |
| `test/nav_and_wrap_test.dart:363` | 잘린 글자 전체 보기 잘리지 않은 글자는 말풍선 없음 | 로직 | `test/logic/common/truncated_text_reveal_test.dart` |
| `test/nav_and_wrap_test.dart:372` | 잘린 글자 전체 보기 짧게 누르면 버튼은 그대로 동작하고 말풍선 없음 | 로직 | `test/logic/common/truncated_text_reveal_test.dart` |
| `test/nav_and_wrap_test.dart:380` | 잘린 글자 전체 보기 마우스를 올려 두면 전체 글자, 벗어나면 닫힘 | 로직 | `test/logic/common/truncated_text_reveal_test.dart` |
| `test/node_hide_test.dart:15` | 320 배율 1.0: ⋯ 숨기기 → 숨김 줄 → 숨김 풀기 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 1280 배율 1.3: ⋯ 숨기기 → 숨김 줄 → 숨김 풀기) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_area/node_hide_test.dart` |
| `test/node_lifecycle_n_test.dart:24` | 새 노드는 만든 실제 시각을 갖고, 추정값이 아니다 | 로직 | `test/logic/planner_area/node_create_expire_delete_test.dart` |
| `test/node_lifecycle_n_test.dart:35` | 예시의 기간 지난 노드는 켤 때 끝난 다음 날 하루 시작으로 자동 만료 | 로직 | `test/logic/planner_area/node_create_expire_delete_test.dart` |
| `test/node_lifecycle_n_test.dart:51` | 직접 만료 → 대상 고르기에서 빠지고, 되돌리면 다시 고를 수 있음 | 로직 | `test/logic/planner_area/node_create_expire_delete_test.dart` |
| `test/node_lifecycle_n_test.dart:68` | 측정 중인 노드가 만료되면 그 시각에 측정을 멈추고 기록으로 저장 | 로직 | `test/logic/planner_area/node_create_expire_delete_test.dart` |
| `test/node_lifecycle_n_test.dart:88` | 삭제: 하위·계획·기록이 함께 지워지고 다른 노드 기록은 그대로 | 로직 | `test/logic/planner_area/node_create_expire_delete_test.dart` |
| `test/node_lifecycle_n_test.dart:114` | 구조 편집 ⋯ 삭제: 개수를 적은 확인 창, 대신 만료하기 | 로직 | `test/logic/planner_area/node_create_expire_delete_test.dart` |
| `test/node_lifecycle_n_test.dart:146` | 다시 켜도 만료 값이 남는다(저장) | 로직 | `test/logic/planner_area/node_create_expire_delete_test.dart` |
| `test/notification_inbox_test.dart:53` | 배지 숫자: 100 이상은 99+ | 로직 | `test/logic/common/inbox_badge_test.dart` |
| `test/notification_inbox_test.dart:59` | 앱 바 오른쪽: 도움말 · 알림 · 프로필 · 전체 메뉴, 본문 위 떠 있는 ?는 없음 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/common/app_bar_actions_test.dart` |
| `test/notification_inbox_test.dart:86` | 배지: 알림함 개수, 설정 스위치를 따라 바뀜 | 로직 | `test/logic/common/inbox_badge_test.dart` |
| `test/notification_inbox_test.dart:113` | 알림함: 구역·순서(사유 필요 먼저), 끈 구역은 숨김 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/common/inbox_sections_actions_test.dart` |
| `test/notification_inbox_test.dart:132` | 알림함: 확인 필요 했음 → 사라짐, 못 했음 → 플래너 사유 입력 | 로직 | `test/logic/common/inbox_sections_actions_test.dart` |
| `test/notification_inbox_test.dart:158` | 알림함: 사유 필요는 창 없이 바로 플래너 사유 입력 | 로직 | `test/logic/common/inbox_sections_actions_test.dart` |
| `test/notification_inbox_test.dart:171` | 알림함: 복습 완료·미루기, 루틴 체크 → 사라짐(리마인더와 같은 결과) | 로직 | `test/logic/common/inbox_sections_actions_test.dart` |
| `test/notification_inbox_test.dart:218` | 다 처리하면 "알림이 없어요." 배지도 없음 | 로직 | `test/logic/common/inbox_sections_actions_test.dart` |
| `test/notification_inbox_test.dart:242` | ∞ 보기 특이사항 머리: 처리할 것 개수(진한 회색), 0이면 숫자 없음 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/notes_head_count_test.dart` |
| `test/notification_inbox_test.dart:278` | 플래너 도구 줄에 따로 사유 기록 추가 버튼 없음(사유는 확인 항목에서만) | 그리기 | `test/logic/planner/no_reason_add_button_test.dart` |
| `test/notification_inbox_test.dart:287` | 특이사항 목록: 확인 항목을 누르면 바로 했음이 아니라 처리 창 | 로직 | `test/logic/planner/notes_list_handling_test.dart` |
| `test/number_field_be_test.dart:29` | 영역 관리 타이머 창: 숫자 입력칸, 휠·−/+ 없음, 범위 밖은 저장 때 최소·최대로 | 로직 | `test/logic/common/number_field_test.dart` |
| `test/number_field_be_test.dart:70` | 루틴 수량 시트: 숫자 입력칸으로 고쳐 저장, 휠·−/+ 없음 | 로직 | `test/logic/common/number_field_test.dart` |
| `test/number_field_be_test.dart:101` | 입력칸은 0~999, 999 넘게 적으면 999, 비우면 원래 값 | 로직 | `test/logic/common/number_field_test.dart` |
| `test/onboarding_area_ag_test.dart:82` | 이름을 치는 즉시 미리보기에 영역 줄, 하위는 그 아래(칩 줄 없음) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/onboarding/first_area_step_test.dart` |
| `test/onboarding_area_ag_test.dart:98` | 기존 영역은 흐린 글자로 보이고 펼쳐 하위를 볼 수 있다(고치기 없음) | 로직 | `test/logic/onboarding/first_area_step_test.dart` |
| `test/onboarding_area_ag_test.dart:115` | 하위 줄의 x로 그 하위만 빠진다 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/onboarding/first_area_step_test.dart` |
| `test/onboarding_area_ag_test.dart:138` | 고르지 않으면 기존 영역과 겹치지 않는 팔레트 색, 저장된다 | 로직 | `test/logic/onboarding/first_area_step_test.dart` |
| `test/onboarding_area_ag_test.dart:155` | 하위 색: 기본은 영역 색을 따르고, 따로 고른 하위는 그대로 | 로직 | `test/logic/onboarding/first_area_step_test.dart` |
| `test/onboarding_area_ag_test.dart:189` | 자유 색: HEX로 고르면 그 색, 버튼이 골라진 모양 | 로직 | `test/logic/onboarding/first_area_step_test.dart` |
| `test/onboarding_area_ag_test.dart:204` | 하위 0·3개에서 입력칸·버튼 자리 같음(예시 데이터) … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 하위 0·3개에서 입력칸·버튼 자리 같음(빈 데이터)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/onboarding/first_area_step_test.dart` |
| `test/onboarding_exam_preview_bb_test.dart:66` | 템플릿 있음: 시험 이름·교시, 과목 칩, 시간표 줄 (320×640 s=1.0) … (같은 선언이 이름만 바꿔 10번 돈다. 마지막: 템플릿 있음: 시험 이름·교시, 과목 칩, 시간표 줄 (844×390 s=1.3)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/onboarding/exam_preview_test.dart` |
| `test/onboarding_exam_preview_bb_test.dart:104` | 템플릿 없음: 시험 고르기 전 빈 화면 (320×640 s=1.0) … (같은 선언이 이름만 바꿔 10번 돈다. 마지막: 템플릿 없음: 시험 고르기 전 빈 화면 (844×390 s=1.3)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/onboarding/exam_preview_test.dart` |
| `test/onboarding_exam_preview_bb_test.dart:119` | 미리보기는 누를 수 없다: 눌러도 시험이 시작되거나 창이 뜨지 않음 | 로직 | `test/logic/onboarding/exam_preview_test.dart` |
| `test/onboarding_kids_ay_test.dart:69` | 320×700 ×1.0: 3개에서 막히고 하나 지우면 풀림 … (같은 선언이 이름만 바꿔 10번 돈다. 마지막: 844×390 ×1.3: 3개에서 막히고 하나 지우면 풀림) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/onboarding/sub_node_limit_test.dart` |
| `test/onboarding_o_test.dart:58` | O-1·O-6: 첫 영역과 적은 하위 노드만 만들고 자동 노드·줄은 없다 | 로직 | `test/logic/onboarding/steps_and_previews_test.dart` |
| `test/onboarding_o_test.dart:95` | O-1: 영역 이름을 비우면 노드를 하나도 만들지 않는다 | 로직 | `test/logic/onboarding/steps_and_previews_test.dart` |
| `test/onboarding_o_test.dart:104` | O-2: 입력 칸에 지금 기본값이 들어 있고 그대로 넘기면 그 값이 저장된다 | 로직 | `test/logic/onboarding/steps_and_previews_test.dart` |
| `test/onboarding_o_test.dart:129` | O-3: 이유는 세 칸, 1줄은 강조·2·3줄은 연하게, 미리보기 띠에 바로 반영 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/onboarding/steps_and_previews_test.dart` |
| `test/onboarding_o_test.dart:155` | O-7: 미리보기는 누를 수 없고 값을 바꾸면 바로 바뀐다 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/onboarding/steps_and_previews_test.dart` |
| `test/onboarding_o_test.dart:180` | O-7: 주 시작 요일을 바꾸면 미리보기 주 달력 첫 칸이 바뀐다 | 로직 | `test/logic/onboarding/steps_and_previews_test.dart` |
| `test/onboarding_o_test.dart:195` | O-7: 측정 방식 탭을 누르면 설명이 바뀐다 | 로직 | `test/logic/onboarding/steps_and_previews_test.dart` |
| `test/onboarding_o_test.dart:213` | O-8: 둘러보기는 목록 순서대로, 점 표시, 건너뛰기는 마지막 페이지로 | 로직 | `test/logic/onboarding/steps_and_previews_test.dart` |
| `test/onboarding_o_test.dart:257` | O-7: 320×640 모든 단계에서 버튼은 화면 안에 고정 … (같은 선언이 이름만 바꿔 5번 돈다. 마지막: O-7: 844×390 모든 단계에서 버튼은 화면 안에 고정) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/fixed_buttons/onboarding_buttons_fixed_test.dart` |
| `test/period_template_calendar_test.dart:27` | 320 배율 1.0: 월 보기 띠 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 1280 배율 1.3: 월 보기 띠) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_template/template_calendar_marks_test.dart` |
| `test/period_template_calendar_test.dart:69` | 320 배율 1.0: 연 보기 이름표 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 1280 배율 1.3: 연 보기 이름표) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_template/template_calendar_marks_test.dart` |
| `test/period_template_calendar_test.dart:82` | 320 배율 1.0: ∞ 보기 세로 선, 주 보기 블록 이름 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 1280 배율 1.3: ∞ 보기 세로 선, 주 보기 블록 이름) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_template/template_calendar_marks_test.dart` |
| `test/period_template_calendar_test.dart:105` | 템플릿이 없으면 띠·이름표·선이 없다 | 그리기 | `test/render/template_calendar_marks/template_marks_absent_without_template_test.dart` |
| `test/period_template_manage_test.dart:20` | 320 배율 1.0: 버튼 셋이 넘치지 않고 편집이 채워진 입력 화면을 연다 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 1280 배율 1.3: 버튼 셋이 넘치지 않고 편집이 채워진 입력 화면을 연다) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_template/template_manage_test.dart` |
| `test/period_template_manage_test.dart:46` | 캘린더에서 보기: 그 기간 첫날이 든 월 보기로 간다 | 로직 | `test/logic/planner_template/template_manage_test.dart` |
| `test/period_template_manage_test.dart:57` | 끝내기: 끝날만 당겨지고 목록에 남는다. 범위 밖 날은 바꾸지 않는다 | 로직 | `test/logic/planner_template/template_manage_test.dart` |
| `test/period_template_manage_test.dart:74` | 편집은 미래에만: 시작한 템플릿의 한 주 틀을 바꾸면 어제까지는 옛 틀, 오늘부터 새 템플릿 | 로직 | `test/logic/planner_template/template_manage_test.dart` |
| `test/period_template_manage_test.dart:106` | 편집은 미래에만: 틀이 그대로면 나누지 않고, 끝날은 어제보다 앞으로 당겨지지 않는다. 시작 전 템플릿은 통째로 | 로직 | `test/logic/planner_template/template_manage_test.dart` |
| `test/plan_lane_tree_test.dart:13` | 320 배율 1.0: 계획 입력에서 고르기 트리가 열리고 넘치지 않는다 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 1280 배율 1.3: 계획 입력에서 고르기 트리가 열리고 넘치지 않는다) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/overflow/plan_input_node_tree_test.dart` |
| `test/plan_lane_tree_test.dart:36` | 시간식 계획의 시간 양이 저장된다 | 로직 | `test/logic/planner/plan_hours_amount_saved_test.dart` |
| `test/planner_design_l2_test.dart:26` | 진입 버튼은 오른쪽 버튼 묶음의 맨 왼쪽, 누르면 디자인 설정 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner/design_settings_test.dart` |
| `test/planner_design_l2_test.dart:39` | 머리줄 노드 스위치는 노드의 머리줄 보이기 값을 바꾼다(영역은 스위치 없음) | 로직 | `test/logic/planner/design_settings_test.dart` |
| `test/planner_design_l2_test.dart:61` | 주 시작 요일·하루 시작 시각은 앱 설정과 같은 값 | 로직 | `test/logic/planner/design_settings_test.dart` |
| `test/planner_design_l2_test.dart:96` | 빨간 날 토글: 저장되고 월 보기 날짜 색에 반영 | 로직 | `test/logic/planner/design_settings_test.dart` |
| `test/planner_toolbar_h3_test.dart:18` | 360×780: 기간 줄은 툴바 아래 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 844×390: 기간 줄은 툴바 아래) | 그리기 | `test/render/overflow/period_row_below_toolbar_test.dart` |
| `test/planner_toolbar_h3_test.dart:47` | 화살표로 기간이 바뀐다 | 로직 | `test/logic/planner/period_arrows_change_period_test.dart` |
| `test/planner_view_p_test.dart:40` | 하위 탭 이름은 플래너(캘린더 아님), 화면 제목도 플래너 | 그리기 | `test/logic/planner/sub_tab_named_planner_test.dart` |
| `test/planner_view_p_test.dart:48` | 보기 버튼: 지금 보기 이름, 누르면 세 보기가 펼쳐지고 고르면 접힌다 | 로직 | `test/logic/planner/view_and_unit_switch_test.dart` |
| `test/planner_view_p_test.dart:68` | 단위 전환은 세 보기가 같이 쓰고, 보기마다 따로 기억(다시 열어도) | 로직 | `test/logic/planner/view_and_unit_switch_test.dart` |
| `test/planner_view_p_test.dart:100` | 연 → 월, 월 → 일 바로 가기는 캘린더 보기의 단위를 바꾼다 | 로직 | `test/logic/planner/view_and_unit_switch_test.dart` |
| `test/planner_view_p_test.dart:110` | ∞ 좌측 상단 맨 위 행에는 1·3·7 버튼만(연·월·주·일 없음) | 그리기 | `test/render/infinite_head/top_row_only_137_buttons_test.dart` |
| `test/planner_view_p_test.dart:140` | 간트 축척: 단위를 바꾸면 하루 폭이 그 단위 값 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner/view_and_unit_switch_test.dart` |
| `test/planner_view_p_test.dart:177` | 320×640 배율 1.0: 툴바 요소가 겹치지 않고 툴바 안 … (같은 선언이 이름만 바꿔 10번 돈다. 마지막: 844×390 배율 1.3: 툴바 요소가 겹치지 않고 툴바 안) | 그리기 | `test/render/fixed_form/toolbar_items_no_overlap_test.dart` |
| `test/pomodoro_cycle_ah_test.dart:46` | 원판 없음, 두 줄 막대, 입력을 바꾸면 비율이 바뀐다, 색은 색 쌍 | 로직 | `test/logic/onboarding/pomodoro_cycle_bar_test.dart` |
| `test/pomodoro_cycle_ah_test.dart:78` | 휴식 0분: 집중 한 칸만, 깨지지 않는다 | 그리기 | `test/render/onboarding/pomodoro_bar_zero_break_test.dart` |
| `test/pomodoro_cycle_ah_test.dart:102` | 320.0 폭 · 글자 1.3: 넘치지 않음 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 1280.0 폭 · 글자 1.3: 넘치지 않음) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/onboarding/pomodoro_cycle_bar_no_overflow_test.dart` |
| `test/pure/app_data_test.dart:51` | 저장: 목표 그래프·노드 연결·영역 색 관문·간선·연결·루트 색이 저장 후 다시 불러와도 같음 | 로직 | 그대로 |
| `test/pure/app_data_test.dart:92` | 저장: 목표 그래프·노드 연결·영역 색 v4 → v5: 관문·간선·연결이 없으면 빈 값, 있으면 그대로 | 로직 | 그대로 |
| `test/pure/app_data_test.dart:107` | 저장: 목표 그래프·노드 연결·영역 색 영역 색: 루트 노드의 색, 없으면 기본 색 | 로직 | 그대로 |
| `test/pure/app_data_test.dart:127` | 목표 그래프 잠금은 상태의 간선을 따른다 선행 노드를 끝내야 열림, 간선을 지우면 잠금도 없어짐 | 로직 | 그대로 |
| `test/pure/app_data_test.dart:144` | 목표 그래프 잠금은 상태의 간선을 따른다 관문: 필요한 개수를 채워야 열림. 연관 간선과 다른 층은 잠금에 안 씀 | 로직 | 그대로 |
| `test/pure/app_data_test.dart:184` | 통계는 기록에서 계산 데이터가 없으면 0 | 로직 | 그대로 |
| `test/pure/app_data_test.dart:192` | 통계는 기록에서 계산 기간 시간: 플래너 기록 + 측정(등록 여부 상관없이 한 번, 시험 제외) | 로직 | 그대로 |
| `test/pure/app_data_test.dart:237` | 통계는 기록에서 계산 계획 대비: 기간 안 확인 항목 중 했음 | 로직 | 그대로 |
| `test/pure/app_data_test.dart:259` | 통계는 기록에서 계산 루틴 달성: 오늘 앞 6일 중 해당 없는 날(평일 루틴의 주말·만들기 전)은 빼고 셈 | 로직 | 그대로 |
| `test/pure/app_data_test.dart:276` | 통계는 기록에서 계산 새 루틴(오늘 만듦)의 지난 6일은 모두 해당 없음, 했음은 그날만 | 로직 | 그대로 |
| `test/pure/app_data_test.dart:288` | 통계는 기록에서 계산 수량: 다른 날 센 수량은 오늘 0, 목표에 닿으면 그날 했음 | 로직 | 그대로 |
| `test/pure/app_data_test.dart:299` | 통계는 기록에서 계산 노드를 잰 세션 수: 구간이 여럿이어도 세션 하나는 한 번, 기간 밖은 뺌 | 로직 | 그대로 |
| `test/pure/area_color_test.dart:8` | 쓰이지 않은 첫 팔레트 색(대소문자 무시) | 로직 | 그대로 |
| `test/pure/area_color_test.dart:14` | 모두 쓰였으면 가장 적게 쓰인 색(같으면 앞쪽) | 로직 | 그대로 |
| `test/pure/calendar_entries_test.dart:84` | 하루 항목 계획·기록을 모으고 시각 순, 종일은 뒤 | 로직 | 그대로 |
| `test/pure/calendar_entries_test.dart:96` | 하루 항목 하루 시작 시각을 넘는 계획·기록은 걸친 날마다 그날 몫만(T-4) | 로직 | 그대로 |
| `test/pure/calendar_entries_test.dart:123` | 하루 항목 보기 토글: 계획만 / 기록만 | 로직 | 그대로 |
| `test/pure/calendar_entries_test.dart:135` | 하루 항목 측정 기록은 하루 창에 걸친 부분만 | 로직 | 그대로 |
| `test/pure/calendar_entries_test.dart:155` | 월 칩: 계획에 이은 기록은 계획 칩에 합침, 계획 없는 기록은 따로 | 로직 | 그대로 |
| `test/pure/calendar_entries_test.dart:170` | 겹치는 항목은 나란히: 이어 겹치는 묶음끼리 칸 수를 나눔 | 로직 | 그대로 |
| `test/pure/calendar_entries_test.dart:187` | 간트 처음은 영역 줄만(접힘), 펼치면 하위 | 로직 | 그대로 |
| `test/pure/calendar_entries_test.dart:204` | 간트 접힌 줄은 하위 계획·기록까지, 펼친 줄은 자기 것만 | 로직 | 그대로 |
| `test/pure/calendar_entries_test.dart:216` | 간트 트랙 나누기: 겹치는 기간은 다른 트랙 | 로직 | 그대로 |
| `test/pure/calendar_label_groups_test.dart:7` | 같은 열쇠가 이어지는 줄이 한 묶음, 양 끝은 범위 끝까지 늘림 | 로직 | 그대로 |
| `test/pure/calendar_label_groups_test.dart:18` | 주 단위 월 묶음은 줄 첫날(주 첫 요일)이 속한 달 | 로직 | 그대로 |
| `test/pure/calendar_label_groups_test.dart:38` | 라벨은 묶음 안에서 화면 위에 붙고, 묶음 끝에서 밀려 올라간다 | 로직 | 그대로 |
| `test/pure/calendar_label_groups_test.dart:51` | 묶음이 라벨보다 짧으면 아래에 붙고 위가 잘린다 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:18` | 반복 일정 매년(월·일) | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:23` | 반복 일정 매월(일): 31일은 31일이 있는 달에만, 미루지 않음 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:28` | 반복 일정 특정 달들(1·7월 25일), 주말이어도 그대로 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:34` | 반복 일정 규칙형: 3월부터 3개월마다 = 분기 마지막 달 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:50` | 반복 일정 상대 날짜: 매월 마지막 날·마지막 날 2일 전(윤년 2월) | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:61` | 반복 일정 매년 2월 29일은 윤년에만 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:71` | 날짜 항목 하루·기간 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:85` | 날짜 항목 반복 + 기간: 매년 5월 20일부터 3일 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:96` | 날짜 항목 저장·불러오기(두 가지 때) | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:110` | D-day 남은 날: 기준일 D-day, 전에는 날마다 D-n, 후는 없음 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:118` | D-day 지난 날: 후 D+n만 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:126` | D-day 둘 다 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:144` | 날짜 항목 n일마다 기준일, 기준일 + n, + 2n …에만 들고 기준일 전에는 없다 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:154` | 날짜 항목 n일마다 길이 2일이면 드는 날과 그다음 날 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:162` | 날짜 항목 n일마다 저장했다 읽어도 같다 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:167` | 37 → 38: D-day의 간격(step)을 뺀다 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:180` | v25 → 지금은 빈 목록 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:187` | v34 → v35: 반복 일정 → 반복 날짜 항목(색 자동, 서로 다름), D-day 두 방향 | 로직 | 그대로 |
| `test/pure/calendar_marks_test.dart:234` | v35 → v36: 시각 있던 날짜 항목은 날짜만 남긴다(하루 시작 시각 기준) | 로직 | 그대로 |
| `test/pure/datetime_unify_t_test.dart:23` | v26 → v27 변환 일정식: 그날 하루 창 기준(하루 시작보다 이른 시각은 다음 날 새벽) | 로직 | `test/pure/time_range_instants_test.dart` |
| `test/pure/datetime_unify_t_test.dart:80` | v26 → v27 변환 그날 쓰던 하루 시작 시각으로(예전 값 기록) | 로직 | `test/pure/time_range_instants_test.dart` |
| `test/pure/datetime_unify_t_test.dart:110` | v26 → v27 변환 기록: 시간 기록은 일시, "한 일"과 길이 0인 기록은 날만 | 로직 | `test/pure/time_range_instants_test.dart` |
| `test/pure/datetime_unify_t_test.dart:151` | v26 → v27 변환 기간 계획 시각: 하루짜리는 일시, 여러 날은 종일(날 유지) | 로직 | `test/pure/time_range_instants_test.dart` |
| `test/pure/datetime_unify_t_test.dart:204` | 날은 일시와 하루 시작 시각으로 계산 하루 시작 04:00: 03:00 기록은 전날 | 로직 | `test/pure/time_range_instants_test.dart` |
| `test/pure/datetime_unify_t_test.dart:216` | 날은 일시와 하루 시작 시각으로 계산 하루를 넘는 기록은 걸친 날마다 그날 몫(분석 날짜별 시간) | 로직 | `test/pure/time_range_instants_test.dart` |
| `test/pure/datetime_unify_t_test.dart:235` | 날은 일시와 하루 시작 시각으로 계산 하루를 넘는 계획의 날, 하루 시작을 바꾸면 다시 계산 | 로직 | `test/pure/time_range_instants_test.dart` |
| `test/pure/day_window_test.dart:10` | 시계 분 구간 길이: 끝이 이르면 자정을 넘긴 것 | 로직 | 그대로 |
| `test/pure/day_window_test.dart:17` | 하루 시작 04:00: 04시가 맨 위, 자정 뒤 01시는 아래쪽 | 로직 | 그대로 |
| `test/pure/day_window_test.dart:34` | 글자: 하루 시작 00:00이면 창 끝은 24:00, 04:00이면 04:00 | 로직 | 그대로 |
| `test/pure/day_window_test.dart:41` | 순간 구간: 창은 그날 04:00 ~ 다음 날 04:00 | 로직 | 그대로 |
| `test/pure/day_window_test.dart:53` | 순간이 든 창과 dayIndexFromEpochMs(하루 시작)가 같은 날 | 로직 | 그대로 |
| `test/pure/force_layout_test.dart:22` | 모두 한 점에서 시작해도 상자(점+이름)가 겹치지 않고 영역 안 | 로직 | 그대로 |
| `test/pure/force_layout_test.dart:47` | 선으로 이은 것끼리 가깝다(부모와 자식 거리 < 아무 둘 평균 거리) | 로직 | 그대로 |
| `test/pure/force_layout_test.dart:73` | 같은 입력이면 같은 결과, 빈 입력은 빈 결과 | 로직 | 그대로 |
| `test/pure/gantt_scale_test.dart:14` | 하루 폭은 일 → 연으로 갈수록 좁다 | 로직 | 그대로 |
| `test/pure/gantt_scale_test.dart:22` | 날짜축 범위는 단위 경계로 넓힌다 | 로직 | 그대로 |
| `test/pure/gantt_scale_test.dart:41` | 머리 칸: 빈틈·겹침 없이 범위를 덮고 단위 한 칸씩 | 로직 | 그대로 |
| `test/pure/infinite_header_test.dart:31` | 행 수 = 영역 행 + 보이는 노드가 가장 많은 경로 | 로직 | 그대로 |
| `test/pure/infinite_header_test.dart:36` | 줄은 가장 깊은 보이는 노드, 맨 아래 행까지 늘어남. 중간은 아래 열을 걸침 | 로직 | 그대로 |
| `test/pure/infinite_header_test.dart:58` | 숨긴 노드는 칸이 없고 자식이 보이는 조상 바로 아래 행에 | 로직 | 그대로 |
| `test/pure/infinite_header_test.dart:73` | 줄보다 깊은 노드의 계획은 그 줄에 | 로직 | 그대로 |
| `test/pure/infinite_header_test.dart:79` | 접으면 하위까지 1칸 열 하나(막대 없음), 행 수는 그대로 | 로직 | 그대로 |
| `test/pure/infinite_header_test.dart:106` | 보이는 하위가 없는 영역은 영역 칸이 맨 아래까지 병합(빈 줄 칸 없음) | 로직 | 그대로 |
| `test/pure/infinite_header_test.dart:120` | 얕은 영역만 있어도 3행, 하위 없는 영역은 한 칸 | 로직 | 그대로 |
| `test/pure/infinite_header_test.dart:134` | 하위를 모두 숨긴 영역도 한 칸, 숨긴 하위 계획은 영역 열로 | 로직 | 그대로 |
| `test/pure/infinite_header_test.dart:149` | 가운데 단계가 비면 아래 줄 칸이 그 행까지 병합(빈 칸 없음) | 로직 | 그대로 |
| `test/pure/infinite_header_test.dart:164` | 노드가 없으면 빈 머리줄 3행(오류 없음) | 로직 | 그대로 |
| `test/pure/korean_holidays_test.dart:82` | 음력 공휴일(설날·부처님오신날·추석 당일) 2015 … (같은 선언이 이름만 바꿔 16번 돈다. 마지막: 음력 공휴일(설날·부처님오신날·추석 당일) 2030) | 로직 | 그대로 |
| `test/pure/korean_holidays_test.dart:236` | 한 해 전체(공휴일 + 대체공휴일*), 임시공휴일 제외 2017 … (같은 선언이 이름만 바꿔 7번 돈다. 마지막: 한 해 전체(공휴일 + 대체공휴일*), 임시공휴일 제외 2026) | 로직 | 그대로 |
| `test/pure/korean_holidays_test.dart:240` | 공휴일과 대체공휴일은 구분된 값 | 로직 | 그대로 |
| `test/pure/korean_holidays_test.dart:247` | 대체공휴일 시행 전에는 대체 없음(2020 개천절 토요일, 2022 성탄절 일요일) | 로직 | 그대로 |
| `test/pure/korean_holidays_test.dart:252` | 먼 해도 계산된다(범위 제한 없음): 설날은 1월 21일~2월 20일 | 로직 | 그대로 |
| `test/pure/korean_particle_test.dart:5` | 을/를 | 로직 | 그대로 |
| `test/pure/korean_particle_test.dart:14` | 로/으로 | 로직 | 그대로 |
| `test/pure/migration_test.dart:77` | v1 → v2 최신 버전, 줄에서 area·path·parts를 지움(parts는 v23에서 트리로) | 로직 | 그대로 |
| `test/pure/migration_test.dart:87` | v1 → v2 줄 path로 트리를 만듦: 영역 루트, 중간 노드 하나로 합침, 줄 id 그대로 | 로직 | 그대로 |
| `test/pure/migration_test.dart:100` | v1 → v2 줄 순서가 노드 순서, 숨긴 줄은 숨긴 노드, 기간은 없음 | 로직 | 그대로 |
| `test/pure/migration_test.dart:107` | v1 → v2 모르는 필드와 다른 데이터는 그대로 | 로직 | 그대로 |
| `test/pure/migration_test.dart:113` | v1 → v2 계획이 가리키는 줄은 모두 트리 노드로 존재 | 로직 | 그대로 |
| `test/pure/migration_test.dart:119` | v1 → v2 다시 돌려도 같음 | 로직 | 그대로 |
| `test/pure/migration_test.dart:126` | v1 → v2 입력 JSON은 건드리지 않음 | 로직 | 그대로 |
| `test/pure/migration_test.dart:134` | 불러오면 줄의 영역·경로를 트리에서 계산 | 로직 | 그대로 |
| `test/pure/migration_test.dart:143` | 저장하면 v2: nodes가 있고 줄에는 area·path가 없음 | 로직 | 그대로 |
| `test/pure/migration_test.dart:155` | SQLite onUpgrade: 저장된 앱 상태를 읽어 옮겨 다시 씀 | 로직 | 그대로 |
| `test/pure/migration_test.dart:171` | SQLite onUpgrade: 저장된 것이 없으면 아무것도 안 씀 | 로직 | 그대로 |
| `test/pure/migration_test.dart:188` | v2 → v3: 트래커 칸 포모도로 \| 스톱워치 \| 시험 \| 기록 카운트다운은 포모도로 칸의 카운트다운 보기, countdownMinutes는 버림 | 로직 | 그대로 |
| `test/pure/migration_test.dart:196` | v2 → v3: 트래커 칸 포모도로 \| 스톱워치 \| 시험 \| 기록 포모도로·카운트업은 원판 보기 | 로직 | 그대로 |
| `test/pure/migration_test.dart:201` | v2 → v3: 트래커 칸 포모도로 \| 스톱워치 \| 시험 \| 기록 저장된 측정에 종류: 카운트업이면 스톱워치, 아니면 포모도로 | 로직 | 그대로 |
| `test/pure/migration_test.dart:214` | v2 → v3: 트래커 칸 포모도로 \| 스톱워치 \| 시험 \| 기록 불러오면 보기가 들어오고 다시 돌려도 같음 | 로직 | 그대로 |
| `test/pure/migration_test.dart:226` | v2 → v3: 트래커 칸 포모도로 \| 스톱워치 \| 시험 \| 기록 측정·구간 JSON 왕복 | 로직 | 그대로 |
| `test/pure/migration_test.dart:240` | 예시 데이터: 계획·기록·측정이 가리키는 줄은 모두 있음(bio→bio27, lin 없음) | 로직 | 그대로 |
| `test/pure/migration_test.dart:261` | v5 → v6: 오늘 측정 패널 접힘 상태 삭제 trackerPanelCollapsed 키를 버리고 버전을 올림, 두 번 불러도 같음 | 로직 | 그대로 |
| `test/pure/migration_test.dart:273` | v5 → v6: 오늘 측정 패널 접힘 상태 삭제 저장 JSON에 trackerPanelCollapsed가 없음 | 로직 | 그대로 |
| `test/pure/migration_test.dart:279` | v6 → v7: 버전만 올림(예전 저장본에는 진행 중 시험이 없음), 두 번 불러도 같음 | 로직 | 그대로 |
| `test/pure/migration_test.dart:287` | v7 → v8: 버전만 올림(진행 중 시험의 끝난 과목 시작 시각은 비워 둠), 두 번 불러도 같음 | 로직 | 그대로 |
| `test/pure/migration_test.dart:310` | v8 → v9: 버전만 올림(예전 저장본에는 결과 창이 없음), 두 번 불러도 같음 | 로직 | 그대로 |
| `test/pure/migration_test.dart:317` | v9 → v10: 영역 우선순위·영역 타이머를 이름 대신 루트 id로, 없는 이름은 버림 | 로직 | 그대로 |
| `test/pure/migration_test.dart:366` | v10 → v11: 측정 시계·앱이 죽은 기록 고치기는 없으면 빈 값 | 로직 | 그대로 |
| `test/pure/migration_test.dart:378` | v11 → v12: 주 시작 요일 글자 → 번호, 하루 시작 시각은 고를 수 있는 값으로 | 로직 | 그대로 |
| `test/pure/migration_test.dart:395` | v12 → v13: 하루 시작 시각 이력은 비어 있음, 저장 후 다시 읽어도 같음 | 로직 | 그대로 |
| `test/pure/migration_test.dart:411` | v13 → v14: 진행 중 시험에 템플릿 복사본, 템플릿이 없으면 시험을 비움 | 로직 | 그대로 |
| `test/pure/migration_test.dart:455` | v3 → v4: 측정 중이던 것의 일시정지 시간은 구간에 넣지 않음 일시정지 중: 닫힌 구간 길이 = 잰 시간(60초) | 로직 | 그대로 |
| `test/pure/migration_test.dart:464` | v3 → v4: 측정 중이던 것의 일시정지 시간은 구간에 넣지 않음 재던 중: 열린 구간이 잰 시간만큼(지금 − 일시정지 합) | 로직 | 그대로 |
| `test/pure/migration_test.dart:475` | 저장본의 재는 대상이 비어 있으면 합친 뒤에도 비어 있음 | 로직 | 그대로 |
| `test/pure/migration_test.dart:484` | v14 → v15: 줄·영역의 직접 고친 타이머를 노드로 옮기고 예전 키는 지움 | 로직 | 그대로 |
| `test/pure/migration_test.dart:531` | v15 → v16: 루틴 done·history6Days를 지금을 오늘로 보고 날짜로 옮김 | 로직 | 그대로 |
| `test/pure/migration_test.dart:558` | v16 → v17: 투두 기한을 계획(todoId)으로, 계획 없는 기한은 첫 줄에 만듦 | 로직 | 그대로 |
| `test/pure/migration_test.dart:597` | v17 → v18: 템플릿 기간 글자를 날짜·메모로 | 로직 | 그대로 |
| `test/pure/migration_test.dart:648` | v19 → v20: 포모도로 모드를 휴식 토글로(무중단 → 끔, 사이클·없음 → 켬) | 로직 | 그대로 |
| `test/pure/migration_test.dart:664` | v20 → v21: 주 단위 7칸 열(wideSevenLanes)을 열별 칸 수 7로, 나머지는 기본 | 로직 | 그대로 |
| `test/pure/migration_test.dart:693` | v21 → v22: 계획 시각은 없음(null), 보기 설정은 기본값 | 로직 | 그대로 |
| `test/pure/migration_test.dart:744` | v32 → v33: 줄 색이 영역 색과 같으면 따라가는 줄, 다르면 따로 정한 줄 | 로직 | 그대로 |
| `test/pure/migration_test.dart:795` | v31 → v32: 루틴 요일 규칙을 요일 집합으로, 저장·불러오기 그대로 | 로직 | 그대로 |
| `test/pure/migration_test.dart:827` | v30 → v31: 대시보드 비교 대상은 비어 있고 저장·불러오기 그대로 | 로직 | 그대로 |
| `test/pure/migration_test.dart:840` | v29 → v30: 플래너 보기·보기마다 단위, 고정한 첫 화면 이름 옮김, 저장·불러오기 그대로 | 로직 | 그대로 |
| `test/pure/migration_test.dart:879` | v28 → v29: 본 안내는 비어 있고 저장·불러오기 그대로 | 로직 | 그대로 |
| `test/pure/migration_test.dart:892` | v27 → v28: 목표 그래프 영역은 비어 있고(첫 영역을 고름) 저장·불러오기 그대로 | 로직 | 그대로 |
| `test/pure/migration_test.dart:906` | v22 → v23: 줄 parts를 트리로(줄·중간 노드는 머리줄에 보이기, 다른 이름은 줄인 이름) | 로직 | 그대로 |
| `test/pure/node_hidden_test.dart:10` | v38 → v39: hidden: true는 만든 시각의 hiddenAtMs로, 나머지는 그대로 | 로직 | 그대로 |
| `test/pure/node_hidden_test.dart:35` | 숨긴 노드와 그 하위: 고르기에서 빠지고, 숨긴 날까지만 보인다 | 로직 | 그대로 |
| `test/pure/node_lifecycle_test.dart:36` | 자동 만료 끝난 다음 날 하루 시작 시각에 만료(물려받은 기간도), 그 전엔 살아 있음 | 로직 | 그대로 |
| `test/pure/node_lifecycle_test.dart:53` | 자동 만료 바뀐 게 없으면 같은 목록을 돌려준다 | 로직 | 그대로 |
| `test/pure/node_lifecycle_test.dart:58` | 자동 만료 기간을 늘리면 자동 만료가 풀린다 | 로직 | 그대로 |
| `test/pure/node_lifecycle_test.dart:71` | 직접 만료·되돌리기 상위를 만료하면 살아 있는 하위도 같은 시각, 이미 만료된 하위는 그대로 | 로직 | 그대로 |
| `test/pure/node_lifecycle_test.dart:85` | 직접 만료·되돌리기 되돌리면 함께 만료된 하위도 살고, 기간이 지난 하위는 자동 만료 그대로 | 로직 | 그대로 |
| `test/pure/node_lifecycle_test.dart:97` | 직접 만료·되돌리기 자동 만료는 되돌리기 대신 기간을 늘려야 함 | 로직 | 그대로 |
| `test/pure/node_lifecycle_test.dart:103` | 직접 만료·되돌리기 직접 만료한 상위 아래에 새로 붙은 노드도 함께 만료 | 로직 | 그대로 |
| `test/pure/node_lifecycle_test.dart:112` | 저장·불러오기: 생성·만료 값이 그대로 | 로직 | 그대로 |
| `test/pure/node_lifecycle_test.dart:125` | v23 → v24: 생성 시각 추정 = 가장 이른 기록(자손 포함)·기간 시작·지금 중 가장 이른 값 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:35` | 조회 하위는 순서대로, 숨긴 것은 빼고 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:52` | 조회 경로·루트·하위 여부 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:63` | 조회 깊이 제한 없음 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:78` | 기간 물려받기 자기 기간이 있으면 자기 것 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:83` | 기간 물려받기 없으면 가장 가까운 기간 있는 상위 것(중간 노드 건너뜀) | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:88` | 기간 물려받기 상위 어디에도 없으면 무기한(null) | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:93` | 기간 물려받기 상위 기간은 바로 위 노드가 따르는 기간 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:100` | 기간 물려받기 자기 기간을 지우면 다시 물려받음 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:108` | 상위 기간 넘김 안쪽이면 그대로 적용 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:115` | 상위 기간 넘김 넘으면 적용하지 않고 물어봄(상위 기간과 고른 기간을 알려 줌) | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:125` | 상위 기간 넘김 끝만 넘어도 물어봄 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:132` | 상위 기간 넘김 상위에 기간이 없으면 무엇이든 적용 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:137` | 상위 기간 넘김 상위까지 늘리기: 기간 있는 상위만 넓어지고 이 노드에 고른 기간 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:146` | 상위 기간 넘김 상위까지 늘리기: 한쪽만 넘으면 그쪽만 넓어짐 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:151` | 상위 기간 넘김 상위 기간 안으로 맞추기 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:157` | 상위 기간 넘김 고른 기간이 통째로 밖이어도 상위 안으로 들어옴 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:166` | 구조 바꾸기(구조 편집) 같은 부모 안 순서 바꾸기: 뒤로·앞으로, 다른 부모는 그대로 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:178` | 구조 바꾸기(구조 편집) 중간 노드를 다른 부모 아래 끝으로: 하위도 따라온다 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:188` | 구조 바꾸기(구조 편집) 옮길 수 없는 까닭 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:222` | 하위 밖 경고 자기 기간 밖의 하위 노드를 알려 줌 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:228` | 하위 밖 경고 모두 안쪽이거나 자기 기간이 없으면 경고 없음 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:237` | 예시 트리(목업) 줄은 모두 같은 id의 트리 노드를 가리킴 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:243` | 예시 트리(목업) 27·28학년도 수능 기간, 줄은 학년도 기간을 물려받음 | 로직 | 그대로 |
| `test/pure/node_tree_test.dart:253` | 부모가 서로를 가리키는(고리) 저장본에서도 하위 찾기가 끝남 | 로직 | 그대로 |
| `test/pure/periodic_review_test.dart:9` | v36 → v37: 옮길 값은 없고 새 칸은 기본값, 시작 날은 처음 읽는 날 | 로직 | 그대로 |
| `test/pure/periodic_review_test.dart:32` | 체크·미루기 기록은 저장했다 읽어도 같다 | 로직 | 그대로 |
| `test/pure/periodic_review_test.dart:60` | 미루기 한 번: 횟수 +1, 제한 안이면 간격만큼 뒤로, 넘기면 만료 | 로직 | 그대로 |
| `test/pure/periodic_review_test.dart:73` | 주간 복습 요일이 주에서 놓이는 날(주 시작 요일 기준) | 로직 | 그대로 |
| `test/pure/plan_hours_amount_test.dart:6` | 정수 시간은 시간 단위, 소수 시간은 분, 숫자가 없으면 분량 없음 | 로직 | 그대로 |
| `test/pure/red_days_test.dart:13` | 기본: 일요일·공휴일·대체공휴일만 기본 색, 토요일 미표기 | 로직 | 그대로 |
| `test/pure/red_days_test.dart:22` | 우선순위: 공휴일·대체공휴일 > 토·일 | 로직 | 그대로 |
| `test/pure/red_days_test.dart:36` | 요일 머리는 요일 표시만 | 로직 | 그대로 |
| `test/pure/red_days_test.dart:43` | 저장·불러오기 | 로직 | 그대로 |
| `test/pure/red_days_test.dart:48` | v24 → 지금: 기본값(토요일 미표기, 나머지 기본 색) | 로직 | 그대로 |
| `test/pure/red_days_test.dart:56` | v33 → v34: 켜짐 → 기본 색, 꺼짐 → 미표기 | 로직 | 그대로 |
| `test/pure/study_time_union_aa_test.dart:31` | 같은 노드의 겹치는 기록 둘은 한 번만(10:00–11:00, 10:30–11:30 = 90분) | 로직 | `test/pure/study_time_union_test.dart` |
| `test/pure/study_time_union_aa_test.dart:45` | 다른 노드끼리 겹치면 노드마다는 제 시간, 위 노드·전체는 한 번 | 로직 | `test/pure/study_time_union_test.dart` |
| `test/pure/study_time_union_aa_test.dart:67` | 전날 23:00 → 오늘 06:00 기록(하루 시작 04:00)은 오늘 2시간, 전날 5시간 | 로직 | `test/pure/study_time_union_test.dart` |
| `test/pure/study_time_union_aa_test.dart:76` | 측정 중인 구간과 저장된 구간이 겹치면 한 번(측정 중 포함 합계) | 로직 | `test/pure/study_time_union_test.dart` |
| `test/pure/study_time_union_aa_test.dart:93` | 겹치는 기록이 아무리 많아도 하루 합계는 하루 창 길이를 넘지 않는다 | 로직 | `test/pure/study_time_union_test.dart` |
| `test/pure/study_time_union_aa_test.dart:114` | coveredMinutes: 붙은 구간·떨어진 구간·빈 목록 | 로직 | `test/pure/study_time_union_test.dart` |
| `test/pure/study_time_union_aa_test.dart:130` | 계층 시간(levelTimes): 노드 안·상위에서 겹치는 시간은 한 번(issues_1208b AN) | 로직 | `test/pure/study_time_union_test.dart` |
| `test/pure/time_zone_test.dart:14` | 뉴욕(UTC−5): 11월 30일 19:41 | 로직 | 그대로 |
| `test/pure/time_zone_test.dart:24` | 서울(UTC+9): 12월 1일 09:41, 하루 시작 04:00이면 같은 날 | 로직 | 그대로 |
| `test/pure/time_zone_test.dart:32` | 날짜·분 → 순간 → 날짜·분이 그대로(일광 절약 시간 경계 포함) | 로직 | 그대로 |
| `test/pure/timer_and_date_test.dart:10` | StudyDateUtils (ver.1.0.1) 2026-12-01 기준 인덱스 701 및 요일 계산 검증 | 로직 | `test/pure/study_date_utils_test.dart` |
| `test/pure/timer_and_date_test.dart:18` | StudyDateUtils (ver.1.0.1) 하루 시작 시각(04:00) 경계에 따른 날짜 분리 검증 | 로직 | `test/pure/study_date_utils_test.dart` |
| `test/pure/timer_and_date_test.dart:59` | TimerService (ver.1.0.1 노드 상속 및 포모도로 규칙) 노드 -> 가장 가까운 부모(중간 노드 포함) -> 설정 기본값 순서로 상속한다 | 로직 | `test/pure/timer_settings_inherit_test.dart` |
| `test/pure/timer_and_date_test.dart:87` | TimerService (ver.1.0.1 노드 상속 및 포모도로 규칙) 휴식 끔의 한 바퀴는 집중+휴식의 합(30분)이며 십자별은 최대 24개까지 증가한다 | 로직 | `test/pure/timer_settings_inherit_test.dart` |
| `test/pure/web_int_safety_test.dart:9` | 단조 시계: 만들 때 터지지 않고, 실행 식별값은 16바이트 16진수 | 로직 | 그대로 |
| `test/pure/web_int_safety_test.dart:15` | 지문: 32비트 FNV-1a가 VM·웹에서 같은 값 | 로직 | 그대로 |
| `test/reason_cover_test.dart:17` | 월·∞ 보기: 사유 기간의 날만 사유 색, 앞뒤 날은 그대로 | 로직 | `test/logic/planner/reason_cover_test.dart` |
| `test/red_day_marks_at_test.dart:42` | 네 줄 모두 세 칸, 지금 값이 프라임 바탕 | 로직 | `test/logic/planner/red_day_settings_test.dart` |
| `test/red_day_marks_at_test.dart:66` | 직접 고른 색: 창에서 팔레트 칸을 누르면 그 색, 닫기는 그대로 | 로직 | `test/logic/planner/red_day_settings_test.dart` |
| `test/red_day_marks_at_test.dart:86` | 달력: 토요일 공휴일은 공휴일 색, 직접 고른 색이 월 보기에 그대로 | 로직 | `test/logic/planner/red_day_settings_test.dart` |
| `test/reminder_header_v_test.dart:12` | 리마인더 모든 하위 화면에 날짜·설정 버튼 없음 | 로직 | `test/logic/reminder/no_header_row_test.dart` |
| `test/reminder_input_u_test.dart:65` | 공통 틀 버튼은 아래에 고정 [취소][저장], 내용만 스크롤 | 그리기 | `test/render/fixed_buttons/input_buttons_fixed_bottom_test.dart` |
| `test/reminder_input_u_test.dart:77` | 공통 틀 키보드가 올라오면 버튼은 키보드 위 | 그리기 | `test/render/fixed_buttons/input_buttons_above_keyboard_test.dart` |
| `test/reminder_input_u_test.dart:87` | 공통 틀 아래 제스처 바(인셋)는 피한다 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/safe_area/input_frame_avoids_gesture_bar_test.dart` |
| `test/reminder_input_u_test.dart:99` | 공통 틀 어절 단위 줄바꿈: 어절 안 글자 사이에만 줄바꿈 금지 문자 | 로직 | `test/logic/common/input_frame_word_wrap_test.dart` |
| `test/reminder_input_u_test.dart:105` | 공통 틀 설명 문장은 띄어쓰기에서만 줄이 바뀐다 | 그리기 | `test/render/one_line_ellipsis/input_help_wraps_at_spaces_test.dart` |
| `test/reminder_input_u_test.dart:157` | 투두 이름만이면 기한 없는 투두, 노드는 고르면 저장 | 로직 | `test/logic/reminder/todo_add_test.dart` |
| `test/reminder_input_u_test.dart:170` | 투두 기한을 넣으면 노드가 있어야 저장, 저장하면 바로 플래너 계획(일시) | 로직 | `test/logic/reminder/todo_add_test.dart` |
| `test/reminder_input_u_test.dart:206` | 복습 간격 칩 없음, 설정 간격을 그대로, 노드는 아무 깊이 | 로직 | `test/logic/reminder/review_add_test.dart` |
| `test/reminder_input_u_test.dart:228` | 루틴 수량 목표: 라벨은 짧게, 비우면 단위 막힘, 넣으면 단위 기본값 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/reminder/routine_add_test.dart` |
| `test/reminder_input_u_test.dart:250` | 루틴 수량을 비우면 단위는 저장하지 않음 | 로직 | `test/logic/reminder/routine_add_test.dart` |
| `test/reminder_input_u_test.dart:259` | 루틴 넓은 창은 수량·단위가 나란히 | 그리기 | `test/render/fixed_form/routine_amount_unit_side_by_side_test.dart` |
| `test/reminder_input_u_test.dart:267` | 루틴 요일 7칸은 좁은 폰에서도 한 줄에 모두, 폭이 같음 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/fixed_form/routine_weekdays_one_row_test.dart` |
| `test/reminder_input_u_test.dart:280` | 루틴 요일: 프리셋은 요일을 한 번에, 직접 바꾸면 프리셋 선택이 풀림 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/reminder/routine_add_test.dart` |
| `test/reminder_input_u_test.dart:316` | 루틴 연결할 노드 | 로직 | `test/logic/reminder/routine_add_test.dart` |
| `test/reminder_stage_e_test.dart:11` | 360: 미니 탭 칸에 점이 없다 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 1280: 미니 탭 칸에 점이 없다) | 그리기 | `test/render/nav_selection/mini_tab_no_dot_test.dart` |
| `test/seed_and_reset_test.dart:59` | SqliteService: 예시 넣기·데이터 지우기 처음 열면 넣고 표시를 남김, 다시는 안 넣음 | 로직 | `test/logic/data/seed_once_and_reset_test.dart` |
| `test/seed_and_reset_test.dart:79` | SqliteService: 예시 넣기·데이터 지우기 이미 앱 상태가 있으면(예전 설치) 안 넣고 표시만 남김 | 로직 | `test/logic/data/seed_once_and_reset_test.dart` |
| `test/seed_and_reset_test.dart:94` | SqliteService: 예시 넣기·데이터 지우기 예시가 비어 있으면(출시) 앱 상태 없이 표시만 | 로직 | `test/logic/data/seed_once_and_reset_test.dart` |
| `test/seed_and_reset_test.dart:105` | SqliteService: 예시 넣기·데이터 지우기 지우면 앱 데이터는 없어지고 표시는 남아 다시 안 넣음 | 로직 | `test/logic/data/seed_once_and_reset_test.dart` |
| `test/seed_and_reset_test.dart:117` | SqliteService: 예시 넣기·데이터 지우기 프로필 DB마다 따로: 게스트에 넣어도 계정 DB는 처음이면 넣음, 지우기도 지금 DB만 | 로직 | `test/logic/data/seed_once_and_reset_test.dart` |
| `test/seed_and_reset_test.dart:134` | 앱: 처음 실행·데이터 초기화 처음 실행하면 시드 파일 데이터가 들어감 | 로직 | `test/logic/data/seed_once_and_reset_test.dart` |
| `test/seed_and_reset_test.dart:143` | 앱: 처음 실행·데이터 초기화 프로필 메뉴 데이터 초기화: 확인 창, 취소하면 그대로, 지우면 빈 앱, 다시 켜도 예시 없음 | 로직 | `test/logic/data/seed_once_and_reset_test.dart` |
| `test/seed_and_reset_test.dart:177` | 앱: 처음 실행·데이터 초기화 로그인 상태에서 초기화해도 계정은 남음 | 로직 | `test/logic/data/seed_once_and_reset_test.dart` |
| `test/selection_ring_test.dart:123` | 판정(목업 paint의 out·cav) 범위 밖 칸은 테두리 없음 | 로직 | `test/logic/planner_infinite/selection_ring_test.dart` |
| `test/selection_ring_test.dart:128` | 판정(목업 paint의 out·cav) 이웃이 범위 밖인 변만 그림 | 로직 | `test/logic/planner_infinite/selection_ring_test.dart` |
| `test/selection_ring_test.dart:137` | 판정(목업 paint의 out·cav) 범위 안쪽 칸끼리의 경계에는 선이 없음 | 로직 | `test/logic/planner_infinite/selection_ring_test.dart` |
| `test/selection_ring_test.dart:148` | 판정(목업 paint의 out·cav) 오목 모서리만 메움(양옆 안, 대각선 밖) | 로직 | `test/logic/planner_infinite/selection_ring_test.dart` |
| `test/selection_ring_test.dart:160` | 판정(목업 paint의 out·cav) 주 접힘(월·일 두 칸): 서로가 좌우 이웃, 대각선 없어 모서리 메움 없음 | 로직 | `test/logic/planner_infinite/selection_ring_test.dart` |
| `test/selection_ring_test.dart:181` | 판정(목업 paint의 out·cav) 월·연 줄: 하루가 아닌 기간 칸도 겹치면 범위 안 | 로직 | `test/logic/planner_infinite/selection_ring_test.dart` |
| `test/selection_ring_test.dart:219` | 화면 영역 머리를 고르면 범위 바깥 테두리 하나(칸마다 네모 아님) | 로직 | `test/render/infinite_selected_day/selection_ring_outer_border_test.dart` |
| `test/selection_ring_test.dart:239` | 화면 계획 막대를 고르면 영역·줄 테두리 둘 다 바깥만 | 로직 | `test/render/infinite_selected_day/selection_ring_outer_border_test.dart` |
| `test/selection_ring_test.dart:266` | 화면 그리는 위치: 영역은 칸 바깥 격자선, 줄은 영역 선 바로 안에 붙음(틈 없음) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/selection_ring_test.dart` |
| `test/selection_ring_test.dart:287` | 화면 영역 선이 없는 변: 줄 선이 칸 가장자리(0)에 붙음 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/selection_ring_test.dart` |
| `test/selection_ring_test.dart:301` | 화면 영역 선과 줄 선 사이 틈 없음: 영역 안쪽 끝 = 줄 바깥 끝 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner_infinite/selection_ring_test.dart` |
| `test/selection_style_aj_test.dart:38` | 드롭다운: 펼친 목록의 고른 항목만 프라임 + 흰 글자, 체크·굵기 차이 없음 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/common/dropdown_and_picker_sheet_selection_test.dart` |
| `test/selection_style_aj_test.dart:67` | 칩: 고른 칩만 흰 글자, 체크 표시 없음(테마 한 곳) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/selection_style/chip_and_menu_selection_test.dart` |
| `test/selection_style_aj_test.dart:96` | 메뉴: 기록 정렬 펼친 목록도 같은 모양 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/selection_style/chip_and_menu_selection_test.dart` |
| `test/selection_style_aj_test.dart:109` | 고르기 시트: 지금 영역만 프라임 + 흰 글자, 체크 없음 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/common/dropdown_and_picker_sheet_selection_test.dart` |
| `test/selection_style_ak_test.dart:25` | 390.0: 단위 전환 고른 칸만 프라임 바탕 + 흰 글자 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 1280.0: 단위 전환 고른 칸만 프라임 바탕 + 흰 글자) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/selection_style/unit_switch_selection_test.dart` |
| `test/selection_style_ak_test.dart:82` | 보기 버튼은 프라임 바탕 + 흰 글자, 꺾쇠 없음; 메뉴는 고른 항목만 프라임 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/planner/view_button_selection_test.dart` |
| `test/settings_behavior_test.dart:65` | 동기부여 문구는 저장을 눌러야 반영되고 4번째 줄은 들어가지 않는다 | 로직 | `test/logic/settings/motivation_save_test.dart` |
| `test/settings_behavior_test.dart:103` | 타이머 기본값: 숫자 입력칸, 휠·−/+ 없음, 범위 밖은 최소·최대로 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/settings/timer_defaults_test.dart` |
| `test/settings_behavior_test.dart:165` | 복습 간격: 숫자 입력 + 추가, 다 지우면 안내 문구, 간격 없이 복습 등록 | 로직 | `test/logic/settings/review_intervals_test.dart` |
| `test/settings_behavior_test.dart:202` | 미루기 제한 횟수·미루는 간격: 숫자 입력칸, 범위 밖은 최대로 | 그리기 | `test/logic/settings/postpone_limit_number_fields_test.dart` |
| `test/settings_behavior_test.dart:231` | 색 쌍: + 로 추가하면 선택, 기본 쌍은 × 없음, 직접 만든 쌍은 눌러 고치고 ×로 삭제 | 로직 | `test/logic/settings/color_pairs_test.dart` |
| `test/settings_behavior_test.dart:293` | 색 계산: 휴식=서브, 2바퀴째·아우라는 흰색을 섞은 값, 기본 휴식 색 | 로직 | `test/logic/settings/color_pairs_test.dart` |
| `test/settings_behavior_test.dart:321` | 설정 상단 칩: 들어가면 폭 전체에 펼치고, 모자라면 한 줄 가로 스크롤 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/chip_row/top_chips_test.dart` |
| `test/settings_behavior_test.dart:354` | 트래커: 포모도로에서 팔레트로 색 시트, 누르면 적용·닫힘(측정 중 포함) | 로직 | `test/logic/settings/color_pairs_test.dart` |
| `test/settings_behavior_test.dart:386` | 타이머 배속 전환 칩과 튜토리얼 다시 보기 항목이 없다 | 그리기 | `test/logic/settings/removed_speed_chip_and_tutorial_replay_test.dart` |
| `test/settings_behavior_test.dart:400` | 나에게 맞추기: 첫 실행이면 첫 단계에 이전이 없고 설명 건너뛰기도 없다 | 로직 | `test/logic/onboarding/entry_and_back_test.dart` |
| `test/settings_behavior_test.dart:411` | 나에게 맞추기: 설정에서 들어오면 첫 단계 이전으로 설정에 돌아간다 | 로직 | `test/logic/onboarding/entry_and_back_test.dart` |
| `test/side_nav_fit_test.dart:111` | 가로 폰 844x390 s=1.0: 이름은 안 잘리고, 가장 긴 줄 뒤 여백이 스페이스 한 칸 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 가로 폰 740x360 s=1.3: 이름은 안 잘리고, 가장 긴 줄 뒤 여백이 스페이스 한 칸) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/nav_selection/side_nav_landscape_width_test.dart` |
| `test/side_nav_fit_test.dart:150` | 하위 메뉴 선택: 글자 둘레(±6)만 칠하고 들여쓰기 빈자리는 안 칠함, 줄 전체를 눌러도 감 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/common/side_nav_sub_selection_test.dart` |
| `test/side_nav_fit_test.dart:215` | 가로 폰이 아니면 그대로 236 | 그리기 | `test/render/nav_selection/side_nav_width_236_test.dart` |
| `test/stage_d_charts_test.dart:29` | D-1 주간 시간 그래프 대시보드 일주일 기록: 공용 그래프, 범례 기본은 오늘, 요일을 누르면 그날 | 로직 | `test/logic/dashboard/week_time_graph_test.dart` |
| `test/stage_d_charts_test.dart:54` | D-1 주간 시간 그래프 범례 항목: 색·영역 이름·그날 합계·비율(전체는 100%) | 그리기 | `test/logic/dashboard/week_time_graph_legend_and_analysis_test.dart` |
| `test/stage_d_charts_test.dart:75` | D-1 주간 시간 그래프 분석 날짜별 시간도 같은 그래프 | 그리기 | `test/logic/dashboard/week_time_graph_legend_and_analysis_test.dart` |
| `test/stage_d_charts_test.dart:86` | D-2 그래프 뷰 360×780: 점·이름이 서로 겹치지 않고 진도 막대가 없다 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: D-2 그래프 뷰 844×390: 점·이름이 서로 겹치지 않고 진도 막대가 없다) | 그리기 | `test/render/overflow/graph_view_no_overlap_test.dart` |
| `test/stage_d_charts_test.dart:132` | D-2 그래프 뷰 834×1194: 캔버스가 남은 화면을 다 쓰고 점이 고르게 퍼진다 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: D-2 그래프 뷰 1280×900: 캔버스가 남은 화면을 다 쓰고 점이 고르게 퍼진다) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/ratio_size/graph_view_canvas_fills_test.dart` |
| `test/structure_add_o_test.dart:52` | 영역 추가 → 하위 추가 → 그 아래 하위 추가, 모두 그 자리에서 | 로직 | `test/logic/planner_area/structure_add_inline_test.dart` |
| `test/structure_add_o_test.dart:87` | 취소하거나 비워 두면 만들지 않는다 | 로직 | `test/logic/planner_area/structure_add_inline_test.dart` |
| `test/structure_add_o_test.dart:102` | 320.0 폭 1.3배: 적는 줄과 + 버튼이 넘치지 않음 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 840.0 폭 1.3배: 적는 줄과 + 버튼이 넘치지 않음) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/overflow/structure_add_inline_no_overflow_test.dart` |
| `test/study_time_union_aa_test.dart:13` | 겹치는 기록 둘: 오늘 공부 시간은 겹친 시간을 한 번만 | 로직 | `test/logic/dashboard/today_study_overlap_test.dart` |
| `test/study_time_union_aa_test.dart:46` | 320 배율 1.0: 일주일 기록 범례 항목이 모두 보인다 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 600 배율 1.3: 일주일 기록 범례 항목이 모두 보인다) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/dashboard/today_study_overlap_test.dart` |
| `test/sync_backup_test.dart:88` | 동기화: 실제 요청, 실패는 실패로, 충돌은 진짜 충돌일 때만 서버에 연결 못 하면 실패를 알리고 아무것도 바꾸지 않음 | 로직 | `test/logic/account_sync/sync_requests_test.dart` |
| `test/sync_backup_test.dart:101` | 동기화: 실제 요청, 실패는 실패로, 충돌은 진짜 충돌일 때만 서버가 비었으면: 내려받기는 실패(없음), 올리면 판 1과 지문을 남김 | 로직 | `test/logic/account_sync/sync_requests_test.dart` |
| `test/sync_backup_test.dart:119` | 동기화: 실제 요청, 실패는 실패로, 충돌은 진짜 충돌일 때만 같은 판이면 내려받아도 그대로, 창 없음 | 로직 | `test/logic/account_sync/sync_requests_test.dart` |
| `test/sync_backup_test.dart:128` | 동기화: 실제 요청, 실패는 실패로, 충돌은 진짜 충돌일 때만 다른 기기만 바꿨으면 충돌 없이 서버 것으로 | 로직 | `test/logic/account_sync/sync_requests_test.dart` |
| `test/sync_backup_test.dart:142` | 동기화: 실제 요청, 실패는 실패로, 충돌은 진짜 충돌일 때만 이 기기만 바꿨으면 올리기는 바로, 내려받기는 새 것 없음 | 로직 | `test/logic/account_sync/sync_requests_test.dart` |
| `test/sync_backup_test.dart:155` | 동기화: 실제 요청, 실패는 실패로, 충돌은 진짜 충돌일 때만 양쪽이 다 바뀌면 충돌 → 서버 것 쓰기 / 이 기기 것 쓰기 | 로직 | `test/logic/account_sync/sync_requests_test.dart` |
| `test/sync_backup_test.dart:183` | 동기화: 실제 요청, 실패는 실패로, 충돌은 진짜 충돌일 때만 화면: 충돌 아닐 때는 창 없이 한 줄, 충돌이면 창에서 고름 | 로직 | `test/logic/account_sync/sync_requests_test.dart` |
| `test/sync_backup_test.dart:211` | 백업: 파일로 내보내고, 고른 파일로 가져오기 내보낸 파일을 가져오면 그때 데이터로 돌아감(확인 창을 거쳐) | 로직 | `test/logic/account_sync/backup_file_test.dart` |
| `test/sync_backup_test.dart:244` | 백업: 파일로 내보내고, 고른 파일로 가져오기 백업이 아닌 파일은 거절하고 데이터는 그대로 | 로직 | `test/logic/account_sync/backup_file_test.dart` |
| `test/sync_backup_test.dart:254` | v18 → v19: 계정의 서버 판·지문은 비어 있고 마지막 동기화 때는 남음 | 로직 | `test/logic/data/migration_v18_v19_account_test.dart` |
| `test/today_study_graphs_an_test.dart:59` | 칸 계산: 영역 단계, 하위 단계(부모 직접 시간은 부모 이름 칸) | 로직 | `test/logic/dashboard/today_study_graphs_test.dart` |
| `test/today_study_graphs_an_test.dart:84` | 세 위젯 배치, 영역 → 하위 → 위로 | 로직 | `test/logic/dashboard/today_study_graphs_test.dart` |
| `test/today_study_graphs_an_test.dart:120` | 그래프 면을 누르면 트래커 기록의 오늘 목록으로 | 로직 | `test/logic/dashboard/today_study_graphs_test.dart` |
| `test/today_study_graphs_an_test.dart:129` | 빈 상태: 0분과 빈 그래프, 칩 없음 | 로직 | `test/logic/dashboard/today_study_graphs_test.dart` |
| `test/today_study_graphs_an_test.dart:154` | 폭 320.0 · 글자 1.3: 넘침 없음, 1×1 안에 그래프 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 폭 1280.0 · 글자 1.3: 넘침 없음, 1×1 안에 그래프) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/today_study_graphs/today_study_graphs_no_overflow_test.dart` |
| `test/tracker_controls_test.dart:76` | 순서: 취소 · 시작 · 정지, 측정 전에는 취소·정지 꺼짐 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/tracker/pomodoro_controls_test.dart` |
| `test/tracker_controls_test.dart:99` | 취소: 확인 창에서 계속 측정이면 그대로, 버리기면 기록·결과 창 없이 끝 | 로직 | `test/logic/tracker/pomodoro_controls_test.dart` |
| `test/tracker_controls_test.dart:126` | 정지: 결과 창이 뜨고, 떠 있는 동안 다른 칸(시험·기록 포함)으로 못 감 | 로직 | `test/logic/tracker/pomodoro_controls_test.dart` |
| `test/tracker_controls_test.dart:148` | 스톱워치: 측정 중에도 시계와 구간 목록 사이에 계층별 시간 없음 | 로직 | `test/logic/tracker/stopwatch_no_level_times_test.dart` |
| `test/tracker_controls_test.dart:157` | 미니 탭 캡슐에 그림자 없음 | 그리기 | `test/render/nav_selection/mini_tab_no_shadow_test.dart` |
| `test/tracker_controls_test.dart:175` | 가로 폰 숫자 표시 시트: 견본 세 개가 가로 한 줄 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/fixed_form/number_style_sheet_test.dart` |
| `test/tracker_controls_test.dart:196` | 원판: 별은 눈금 자리 위, 별 바깥 끝 = 눈금 바깥 끝, 칸 맞춤이면 눈금 지름 = 칸 | 로직 | `test/logic/tracker/dial_stars_test.dart` |
| `test/tracker_skeleton_test.dart:103` | 트래커 기록: 노드별 합계·시간순, 기록 0/1/30개, 정렬, 마우스 이동 기록 0개 · 시간순 최근 순 → 노드별 합계(많은 순·적은 순) … (같은 선언이 이름만 바꿔 9번 돈다. 마지막: 트래커 기록: 노드별 합계·시간순, 기록 0/1/30개, 정렬, 마우스 이동 기록 30개 · 시간순 긴 순 → 노드별 합계(많은 순·적은 순)) | 로직 | `test/logic/tracker/log_list_sort_test.dart` |
| `test/tracker_skeleton_test.dart:138` | 안전 영역: 아래 인셋 21·왼쪽 인셋 47 780x360: 시계 칸 위·아래 여백 같고 본문은 화면 아래 끝까지, 레일은 왼쪽 인셋 밖 | 그리기 | `test/render/common_skeleton/tracker_safe_area_body_to_edge_test.dart` |
| `test/tracker_skeleton_test.dart:155` | 안전 영역: 아래 인셋 21·왼쪽 인셋 47 780x360: 결과 창 버튼은 아래 인셋 밖 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/safe_area/tracker_safe_area_result_buttons_test.dart` |
| `test/tracker_skeleton_test.dart:165` | 안전 영역: 아래 인셋 21·왼쪽 인셋 47 390x844(아래 인셋 34): 하단 내비는 인셋 밖, 배경은 끝까지 | 그리기 | `test/render/nav_selection/tracker_safe_area_bottom_nav_test.dart` |
| `test/tracker_skeleton_test.dart:186` | 공통 골격: 세 칸의 자리 같음 780x360: 대상·옵션·조작·시계 칸 위치·크기 같음 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 공통 골격: 세 칸의 자리 같음 390x844: 대상·옵션·조작·시계 칸 위치·크기 같음) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/common_skeleton/skeleton_slots_same_places_test.dart` |
| `test/tracker_skeleton_test.dart:216` | 공통 골격: 세 칸의 자리 같음 780x360: 눈금 바깥 지름 ≥ 본문 높이 - 16 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 공통 골격: 세 칸의 자리 같음 844x390: 눈금 바깥 지름 ≥ 본문 높이 - 16) | 그리기 | `test/render/common_skeleton/skeleton_dial_diameter_test.dart` |
| `test/tracker_skeleton_test.dart:260` | 결과 창: 버튼이 보이고 overflow 없음 780x360: 시험 과목 6개(바로 멈춤) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 결과 창: 버튼이 보이고 overflow 없음 320x640: 시험 과목 6개(모두 끝까지 씀)) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/fixed_buttons/result_sheet_buttons_test.dart` |
| `test/tracker_skeleton_test.dart:289` | 결과 창: 버튼이 보이고 overflow 없음 780x360: 스톱워치 구간 50개 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 결과 창: 버튼이 보이고 overflow 없음 320x640: 스톱워치 구간 50개) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/fixed_buttons/result_sheet_buttons_test.dart` |
| `test/tracker_skeleton_test.dart:318` | 시험 칸 취소: 확인 창에서 버리면 기록·결과 창 없이 끝 | 로직 | `test/logic/tracker/exam_tab_test.dart` |
| `test/tracker_skeleton_test.dart:340` | 시험 칸 시험 중에도 앱 바는 트래커, 뒤로가기 없음 | 로직 | `test/logic/tracker/exam_tab_test.dart` |
| `test/tracker_skeleton_test.dart:350` | 시험 칸 템플릿 고르기: 종합과 과목별 사이에 구분선과 제목, 고르면 시작 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/tracker/exam_tab_test.dart` |
| `test/tracker_skeleton_test.dart:381` | 2026-12-08 트래커 390x844: 시계는 칸의 1.0 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 2026-12-08 트래커 768x1024: 시계는 칸의 0.65) | 그리기 | `test/render/common_skeleton/tracker_clock_ratio_and_target_row_top_test.dart` |
| `test/tracker_skeleton_test.dart:402` | 2026-12-08 트래커 목차줄(대상 칸)은 세로·가로 모두 맨 위 | 그리기 | `test/render/common_skeleton/tracker_clock_ratio_and_target_row_top_test.dart` |
| `test/tracker_skeleton_test.dart:416` | 2026-12-08 트래커 포모도로 휴식 토글: 켬·끔, 측정 중에는 안 바뀜 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/tracker/tracker_break_toggle_and_combined_exam_test.dart` |
| `test/tracker_skeleton_test.dart:447` | 2026-12-08 트래커 취소 버튼은 뒤로가기 아이콘 | 그리기 | `test/logic/tracker/cancel_button_back_icon_test.dart` |
| `test/tracker_skeleton_test.dart:457` | 2026-12-08 트래커 복합 시험: 타임라인(지금 단계 강조)·전체 진행, 막대 = 숫자 폭, 원으로 넘김 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/tracker/tracker_break_toggle_and_combined_exam_test.dart` |
| `test/tracker_tabs_test.dart:82` | 포모도로 칸 계산: 원판과 카운트다운은 같은 규격 휴식 켬: 집중 중에는 집중 남은 시간 | 로직 | `test/logic/tracker/pomodoro_remaining_calc_test.dart` |
| `test/tracker_tabs_test.dart:89` | 포모도로 칸 계산: 원판과 카운트다운은 같은 규격 휴식 켬: 휴식 중에는 휴식 남은 시간 | 로직 | `test/logic/tracker/pomodoro_remaining_calc_test.dart` |
| `test/tracker_tabs_test.dart:95` | 포모도로 칸 계산: 원판과 카운트다운은 같은 규격 휴식 켬: 다음 사이클 집중으로 돌아옴 | 로직 | `test/logic/tracker/pomodoro_remaining_calc_test.dart` |
| `test/tracker_tabs_test.dart:101` | 포모도로 칸 계산: 원판과 카운트다운은 같은 규격 휴식 끔: 지금 바퀴(집중+휴식 30분)의 남은 시간 | 로직 | `test/logic/tracker/pomodoro_remaining_calc_test.dart` |
| `test/tracker_tabs_test.dart:107` | 포모도로 칸 계산: 원판과 카운트다운은 같은 규격 시작 전에는 집중 길이(휴식 켬) / 바퀴 길이(휴식 끔) | 로직 | `test/logic/tracker/pomodoro_remaining_calc_test.dart` |
| `test/tracker_tabs_test.dart:112` | 포모도로 칸 계산: 원판과 카운트다운은 같은 규격 스톱워치는 지난 시간 | 로직 | `test/logic/tracker/pomodoro_remaining_calc_test.dart` |
| `test/tracker_tabs_test.dart:120` | 위 캡슐은 포모도로 \| 스톱워치 \| 시험 \| 기록 | 로직 | `test/logic/tracker/tracker_capsule_tabs_and_dial_countdown_test.dart` |
| `test/tracker_tabs_test.dart:133` | 포모도로 칸: 측정 중 원판 ↔ 카운트다운, 측정은 그대로 | 로직 | `test/logic/tracker/tracker_capsule_tabs_and_dial_countdown_test.dart` |
| `test/tracker_tabs_test.dart:158` | 보기 캡슐은 아이콘만: 시계 \| LED 숫자 | 그리기 | `test/render/nav_selection/view_capsule_icons_only_test.dart` |
| `test/tracker_tabs_test.dart:189` | 보기 스와이프: 시계는 PageView, 캡슐과 양방향 느린 드래그: 손가락을 따라 움직이고, 놓으면 넘어감(측정 중, 버튼 제자리) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/tracker/view_swipe_test.dart` |
| `test/tracker_tabs_test.dart:253` | 보기 스와이프: 시계는 PageView, 캡슐과 양방향 빠른 플링: 짧게 튕겨도 넘어가고, 끝에서는 멈춤 | 로직 | `test/logic/tracker/view_swipe_test.dart` |
| `test/tracker_tabs_test.dart:267` | 보기 스와이프: 시계는 PageView, 캡슐과 양방향 트랙패드: 네이티브(PanZoom) 드래그 | 로직 | `test/logic/tracker/view_swipe_test.dart` |
| `test/tracker_tabs_test.dart:281` | 보기 스와이프: 시계는 PageView, 캡슐과 양방향 트랙패드: 웹 휠 신호(PointerScrollEvent), 관성은 한 쪽으로 끝 | 로직 | `test/logic/tracker/view_swipe_test.dart` |
| `test/tracker_tabs_test.dart:319` | 보기 스와이프: 시계는 PageView, 캡슐과 양방향 보기 캡슐: 누르면 그 쪽으로 넘어가고, 천천히 끌어도 옮겨짐 | 로직 | `test/logic/tracker/view_swipe_test.dart` |
| `test/tracker_tabs_test.dart:352` | 스톱워치는 스와이프해도 보기 그대로 | 로직 | `test/logic/tracker/view_swipe_test.dart` |
| `test/tracker_tabs_test.dart:367` | 스톱워치 세로: 숫자 → 버튼 → 구간 기록 → 구간 목록(남는 높이) | 둘 다 (쪼갤지 사용자 판단 필요) | `test/render/common_skeleton/stopwatch_portrait_order_test.dart` |
| `test/tracker_tabs_test.dart:395` | 스톱워치 구간 55개: 최신이 맨 아래, 목록 안에서만 스크롤, 숫자·버튼 그대로 | 둘 다 (쪼갤지 사용자 판단 필요) | `test/logic/tracker/stopwatch_laps_test.dart` |
| `test/tracker_tabs_test.dart:453` | 측정 중에는 다른 측정 칸(스톱워치·시험)으로 못 감, 기록은 감 | 로직 | `test/logic/tracker/tab_lock_while_measuring_test.dart` |
| `test/tracker_tabs_test.dart:476` | 스톱워치: 구간 기록·이름, 결과 창에서 고치고 기록에 저장 | 로직 | `test/logic/tracker/stopwatch_laps_test.dart` |
| `test/unit/seed_integrity_test.dart:9` | 모든 끝 노드(하위가 없는 노드)에 줄이 있음 | 로직 | `test/logic/data/seed_integrity_test.dart` |
| `test/unit/seed_integrity_test.dart:21` | 1층 목표 노드는 같은 이름의 트리 노드가 있으면 그 노드를 가리킴 | 로직 | `test/logic/data/seed_integrity_test.dart` |
| `test/unit/seed_integrity_test.dart:34` | 투두 계획은 있는 투두와 줄을 가리킴 | 로직 | `test/logic/data/seed_integrity_test.dart` |
| `test/unit/storage_test.dart:10` | #8 SharedPreferences 폴백(웹): 새로고침 뒤에도 내보내기·병합에 데이터 새 서비스(새로고침)로 내보내면 저장소의 칸이 모두 나옴 | 로직 | `test/logic/account_sync/storage_fallback_test.dart` |
| `test/unit/storage_test.dart:25` | #8 SharedPreferences 폴백(웹): 새로고침 뒤에도 내보내기·병합에 데이터 새로고침 뒤 게스트 → 계정 병합: 게스트 데이터가 계정 DB로 | 로직 | `test/logic/account_sync/storage_fallback_test.dart` |
| `test/wheel_ae_test.dart:56` | 플래너 설정: 휠을 끌어 04:00 → 04:37, 저장(이력 한 번) | 로직 | `test/logic/settings/day_start_wheel_test.dart` |
| `test/wheel_ae_test.dart:69` | 끝에서 처음으로 이어서 돈다(59분 다음 00분) | 로직 | `test/logic/settings/day_start_wheel_test.dart` |
| `test/wheel_ae_test.dart:80` | 키보드 입력: 오후·시·분, 범위 밖 분은 59로 | 로직 | `test/logic/settings/day_start_wheel_test.dart` |
| `test/wheel_ae_test.dart:95` | 세 곳이 같은 하루 시작 시각을 보인다 | 로직 | `test/logic/settings/day_start_wheel_test.dart` |
| `test/widget_test.dart:8` | 대시보드 렌더링 및 5대 메인 페이지 전환 검증 (태블릿 레이아웃) | 그리기 | `test/logic/common/main_pages_switch_test.dart` |
