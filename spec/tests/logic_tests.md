# 비즈니스 로직 테스트

2026-12-13에 지금 있는 테스트를 읽어 만든 문서다(`spec/tests/queue_1213.md`). 테스트와 앱 코드는 고치지 않았다.
유지·고침·삭제는 여기서 정하지 않았다. 모두 **사용자 판단 필요**다.

## 읽는 법

- 테스트 하나 = `testWidgets(...)`/`test(...)` 선언 하나. 반복문 안의 선언은 여러 번 돌지만 한 줄로 적고 "실행" 칸에 돈 횟수를 적었다.
- 전체 선언 697개(실행 2722번) 가운데 이 문서에는 분류가 "로직", "둘 다", "expect 없음"인 것과 `test/logic/` 아래 있는 것을 모두, 646개 적었다. `test/render/` 아래 "그리기"는 `render_tests.md`에 있다.
- **가정(테스트 이름)**: 테스트 이름이 곧 그 테스트가 맞다고 가정하는 동작이다. 확인해 주실 것은 줄마다 같다: "이 테스트는 이름에 적힌 대로 동작해야 한다고 가정한다. 이 가정이 맞는가?" 이름만으로 뜻을 알 수 없으면 그 줄을 알려 주면 풀어 쓴다.
- **의도**: 파일마다 "머리말"로 옮겨 적었다. 머리말은 옮기기 전 테스트 파일 맨 위 주석이고 테스트를 쓸 때 Claude가 적은 말이다. 사용자 말이 아니다.
- **파일**: 2026-12-13에 기능·화면 단위로 나눴다(`split_map_1213.md`). 로직은 `test/logic/<기능>/`, 그리기는 `test/render/<구성 요소>/`, 순수 계산은 `test/pure/`. **위치** 칸은 새 파일의 기능 이름이다.
- 분류가 "둘 다"인 테스트는 쪼개지 않고 로직 쪽 파일에 두었다. **쪼갤지 사용자 판단 필요.**
- 본문을 읽어 다시 판정하니 `test/logic/` 아래에 분류가 "그리기"인 선언이 44개 있다(표의 분류 칸). 파일은 옮기지 않았다. **`test/render/`로 옮길지 사용자 판단 필요.**
- **근거**: 사용자 말(`spec/decisions.md`), 설계 문서 (최신), `CLAUDE.md` 가운데 이 테스트의 주제와 맞는 줄. 파일 주제와 테스트 이름으로 맞췄고, 테스트가 기대하는 값 하나하나를 그 줄과 대조하지는 않았다. 맞는 줄을 찾지 못하면 "근거 못 찾음"이다. 머리말이 드는 `issues_1208` 등은 근거로 치지 않았다. "뼈대"는 `뼈대 설계 (최신).md`, "연결"은 `페이지와 연결 (최신).md`다. 줄 내용은 "근거로 든 줄"에 옮겼다.
- 아래 다섯 칸은 테스트 본문을 읽어 판정했다(`queue_1213c.md` 3번). 판정은 `spec/tests/tools/judgments.json`에 있고 이 문서는 그 파일을 읽어 만든다. 판정이 틀린 줄은 알려 주면 그 파일을 고친다. 판정하기 애매한 칸은 "애매: 이유"로 적었다.
  - **분류**: 화면 위치·크기·색·모양만 보면 "그리기", 상태나 동작 뒤 결과(화면에 무엇이 있고 없는지 포함)를 보면 "로직", 한 테스트가 둘을 다 보면 "둘 다". `test/pure`는 모두 "로직". expect가 하나도 없으면 "expect 없음".
  - **전제**: 첫 동작보다 앞에서 시작 상태를 expect로 확인하는가. 보조 함수 안의 expect도 첫 동작보다 앞이면 센다.
  - **동작**: 사용자 동작(누르기·끌기·입력)이나 상태를 바꾸는 호출(notifier 호출, 시간 흐르게 하기, 시각 바꾸기, 다시 띄우기 등)이 있는가. 보조 함수 안에서 해도 센다. 처음 앱을 띄우는 것은 세지 않는다.
  - **안쪽**: 상태·저장 값·함수 결과를 보는 expect가 있는가.
  - **바깥쪽**: 화면에 보이는 것(`find.…`, 위젯 속성, 위치·크기·색)을 보는 expect가 있는가. 상태 객체 값만 보면 바깥쪽이 아니다.
- **실행**: `flutter test` 결과(2026-12-13). 크롬: `flutter test --platform chrome test/pure`는 7분 동안 파일을 불러오는 단계에서 멈춰 테스트가 하나도 시작되지 않았고, 7분에 끊자 23개 파일 중 22개가 "Connection closed before test suite loaded"로 끝났다. 크롬에서의 통과·실패는 모른다.

## 요약

| 파일 | 테스트 수 | 실행 횟수 | 근거 못 찾음 | 전제 없음 | 바깥쪽 결과 없음 | 통과·실패·skip |
|---|---|---|---|---|---|---|
| `integration_test/app_test.dart` | 1 | 0 | 1 | 1 | 0 | 통과 0 · 실패 0 · skip 0 · 안 돌림 1 |
| `integration_test/flows_1210.dart` | 10 | 10 | 10 | 10 | 10 | 통과 10 · 실패 0 · skip 0 |
| `test/logic/account_sync/backup_file_test.dart` | 2 | 2 | 0 | 2 | 1 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/account_sync/login_persistence_test.dart` | 1 | 1 | 1 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/account_sync/profile_db_isolation_test.dart` | 2 | 2 | 2 | 1 | 2 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/account_sync/storage_fallback_test.dart` | 2 | 2 | 2 | 2 | 2 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/account_sync/sync_requests_test.dart` | 7 | 7 | 0 | 7 | 6 | 통과 7 · 실패 0 · skip 0 |
| `test/logic/analysis/graph_recent_30_days_test.dart` | 2 | 2 | 2 | 2 | 1 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/analysis/graph_view_canvas_fills_test.dart` | 1 | 2 | 1 | 1 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/common/app_bar_actions_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/common/coachmark_first_visit_test.dart` | 4 | 4 | 0 | 4 | 0 | 통과 4 · 실패 0 · skip 0 |
| `test/logic/common/date_time_picker_test.dart` | 3 | 3 | 0 | 3 | 0 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/common/full_menu_rows_fold_test.dart` | 1 | 4 | 1 | 1 | 0 | 통과 4 · 실패 0 · skip 0 |
| `test/logic/common/full_menu_selection_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/common/inbox_badge_test.dart` | 2 | 2 | 2 | 2 | 1 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/common/inbox_review_time_test.dart` | 1 | 1 | 0 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/common/inbox_sections_actions_test.dart` | 5 | 5 | 5 | 5 | 0 | 통과 5 · 실패 0 · skip 0 |
| `test/logic/common/input_frame_inset_and_word_wrap_test.dart` | 2 | 2 | 2 | 2 | 1 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/common/input_screen_host_test.dart` | 8 | 8 | 8 | 8 | 0 | 통과 8 · 실패 0 · skip 0 |
| `test/logic/common/main_pages_switch_test.dart` | 1 | 1 | 1 | 0 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/common/mini_tab_and_rail_selection_test.dart` | 2 | 2 | 0 | 2 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/common/no_shadow_test.dart` | 6 | 34 | 0 | 5 | 1 | 통과 34 · 실패 0 · skip 0 |
| `test/logic/common/number_field_test.dart` | 3 | 3 | 0 | 3 | 0 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/common/prime_color_single_source_test.dart` | 1 | 1 | 0 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/common/selection_style_test.dart` | 4 | 4 | 4 | 3 | 0 | 통과 4 · 실패 0 · skip 0 |
| `test/logic/common/sheet_save_buttons_fixed_test.dart` | 2 | 2 | 0 | 2 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/common/side_nav_landscape_width_and_sub_selection_test.dart` | 2 | 5 | 2 | 2 | 0 | 통과 5 · 실패 0 · skip 0 |
| `test/logic/common/text_input_composing_test.dart` | 3 | 3 | 0 | 3 | 2 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/common/theme_has_dot_colors_test.dart` | 1 | 1 | 1 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/common/time_range_input_test.dart` | 3 | 3 | 0 | 3 | 0 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/common/time_wheel_look_test.dart` | 4 | 11 | 0 | 3 | 1 | 통과 11 · 실패 0 · skip 0 |
| `test/logic/common/truncated_text_reveal_test.dart` | 5 | 5 | 0 | 5 | 0 | 통과 5 · 실패 0 · skip 0 |
| `test/logic/dashboard/reminder_card_remaining_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/dashboard/today_study_graphs_test.dart` | 5 | 8 | 0 | 5 | 2 | 통과 8 · 실패 0 · skip 0 |
| `test/logic/dashboard/today_study_levels_test.dart` | 4 | 8 | 4 | 4 | 0 | 통과 8 · 실패 0 · skip 0 |
| `test/logic/dashboard/today_study_overlap_test.dart` | 2 | 5 | 2 | 2 | 0 | 통과 5 · 실패 0 · skip 0 |
| `test/logic/dashboard/week_record_baseline_test.dart` | 1 | 8 | 0 | 1 | 0 | 통과 8 · 실패 0 · skip 0 |
| `test/logic/dashboard/week_time_graph_legend_and_analysis_test.dart` | 2 | 2 | 2 | 2 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/dashboard/week_time_graph_test.dart` | 1 | 1 | 1 | 0 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/dashboard/widget_catalog_test.dart` | 12 | 12 | 12 | 12 | 2 | 통과 12 · 실패 0 · skip 0 |
| `test/logic/dashboard/widget_settings_drag_test.dart` | 3 | 3 | 3 | 3 | 1 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/dashboard/widget_tap_targets_test.dart` | 3 | 3 | 0 | 2 | 0 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/data/migration_v18_v19_account_test.dart` | 1 | 1 | 0 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/data/migration_v3_v4_measure_test.dart` | 5 | 5 | 0 | 5 | 5 | 통과 5 · 실패 0 · skip 0 |
| `test/logic/data/new_ids_unique_test.dart` | 1 | 1 | 1 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/data/seed_integrity_test.dart` | 3 | 3 | 0 | 3 | 3 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/data/seed_once_and_reset_test.dart` | 8 | 8 | 0 | 8 | 5 | 통과 8 · 실패 0 · skip 0 |
| `test/logic/data/texts_from_data_test.dart` | 4 | 4 | 0 | 4 | 4 | 통과 4 · 실패 0 · skip 0 |
| `test/logic/onboarding/entry_and_back_test.dart` | 2 | 2 | 2 | 2 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/onboarding/exam_preview_test.dart` | 3 | 21 | 0 | 3 | 0 | 통과 21 · 실패 0 · skip 0 |
| `test/logic/onboarding/first_area_step_test.dart` | 7 | 8 | 0 | 7 | 0 | 통과 8 · 실패 0 · skip 0 |
| `test/logic/onboarding/first_run_flow_test.dart` | 4 | 4 | 0 | 4 | 0 | 통과 4 · 실패 0 · skip 0 |
| `test/logic/onboarding/measure_step_box_test.dart` | 1 | 8 | 0 | 1 | 0 | 통과 8 · 실패 0 · skip 0 |
| `test/logic/onboarding/pomodoro_cycle_bar_test.dart` | 2 | 5 | 0 | 2 | 0 | 통과 5 · 실패 0 · skip 0 |
| `test/logic/onboarding/steps_and_previews_test.dart` | 9 | 13 | 9 | 9 | 1 | 통과 13 · 실패 0 · skip 0 |
| `test/logic/onboarding/sub_input_focus_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/onboarding/sub_node_limit_test.dart` | 1 | 10 | 0 | 1 | 0 | 통과 10 · 실패 0 · skip 0 |
| `test/logic/planner/design_settings_test.dart` | 4 | 4 | 0 | 4 | 1 | 통과 4 · 실패 0 · skip 0 |
| `test/logic/planner/needs_check_auto_test.dart` | 1 | 1 | 1 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner/new_plan_amount_test.dart` | 1 | 1 | 0 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner/no_reason_add_button_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner/notes_list_handling_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner/period_arrows_change_period_test.dart` | 1 | 1 | 1 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner/plan_hours_amount_saved_test.dart` | 1 | 1 | 1 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner/plan_input_node_tree_test.dart` | 1 | 8 | 1 | 1 | 0 | 통과 8 · 실패 0 · skip 0 |
| `test/logic/planner/plan_progress_from_records_test.dart` | 1 | 1 | 1 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner/reason_cover_test.dart` | 1 | 1 | 0 | 0 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner/red_day_settings_test.dart` | 3 | 3 | 0 | 3 | 0 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/planner/sub_tab_named_planner_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner/toolbar_selection_style_test.dart` | 2 | 3 | 0 | 2 | 0 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/planner/view_and_unit_switch_test.dart` | 4 | 4 | 4 | 4 | 1 | 통과 4 · 실패 0 · skip 0 |
| `test/logic/planner_area/area_detail_placement_test.dart` | 1 | 3 | 1 | 1 | 0 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/planner_area/empty_area_and_node_detail_test.dart` | 1 | 8 | 0 | 1 | 0 | 통과 8 · 실패 0 · skip 0 |
| `test/logic/planner_area/goal_graph_area_pick_test.dart` | 3 | 3 | 3 | 3 | 1 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/planner_area/goal_graph_no_hint_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner_area/landscape_layout_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner_area/node_create_expire_delete_test.dart` | 7 | 7 | 7 | 6 | 6 | 통과 7 · 실패 0 · skip 0 |
| `test/logic/planner_area/node_hide_test.dart` | 1 | 8 | 0 | 1 | 0 | 통과 8 · 실패 0 · skip 0 |
| `test/logic/planner_area/structure_add_inline_test.dart` | 3 | 5 | 0 | 3 | 0 | 통과 5 · 실패 0 · skip 0 |
| `test/logic/planner_area/structure_reorder_drag_test.dart` | 1 | 1 | 1 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner_area/structure_roots_and_order_test.dart` | 3 | 3 | 0 | 3 | 1 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/planner_area/structure_tree_fold_test.dart` | 1 | 3 | 1 | 1 | 0 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/planner_calendar/calendar_sizes_structure_test.dart` | 1 | 8 | 0 | 1 | 0 | 통과 8 · 실패 0 · skip 0 |
| `test/logic/planner_calendar/date_popup_test.dart` | 2 | 16 | 0 | 2 | 0 | 통과 16 · 실패 0 · skip 0 |
| `test/logic/planner_calendar/day_start_axis_test.dart` | 2 | 5 | 0 | 2 | 0 | 통과 5 · 실패 0 · skip 0 |
| `test/logic/planner_calendar/holiday_marks_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner_calendar/midnight_crossing_records_test.dart` | 3 | 3 | 0 | 3 | 1 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/planner_calendar/month_view_chips_test.dart` | 2 | 2 | 1 | 2 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/planner_calendar/now_line_real_clock_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner_calendar/occupied_blocks_from_template_test.dart` | 3 | 3 | 0 | 2 | 2 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/planner_calendar/plan_record_show_toggle_test.dart` | 3 | 4 | 3 | 3 | 1 | 통과 4 · 실패 0 · skip 0 |
| `test/logic/planner_calendar/week_view_cards_test.dart` | 3 | 3 | 2 | 3 | 0 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/planner_gantt/gantt_rows_and_toggle_test.dart` | 2 | 2 | 2 | 2 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/anchor_dot_drag_test.dart` | 3 | 4 | 0 | 3 | 0 | 통과 4 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/anchor_dot_scroll_test.dart` | 3 | 4 | 3 | 3 | 0 | 통과 4 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/body_month_year_labels_numbers_only_test.dart` | 2 | 2 | 0 | 2 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/calendar_fold_button_and_unit_heads_test.dart` | 2 | 4 | 0 | 2 | 0 | 통과 4 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/cell_count_units_test.dart` | 2 | 5 | 2 | 2 | 1 | 통과 5 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/column_heads_test.dart` | 2 | 6 | 0 | 2 | 0 | 통과 6 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/column_width_buttons_test.dart` | 2 | 2 | 0 | 2 | 1 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/endless_range_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/folded_node_head_test.dart` | 2 | 2 | 0 | 2 | 1 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/head_min_three_rows_test.dart` | 5 | 5 | 0 | 5 | 3 | 통과 5 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/head_rows_and_fold_button_test.dart` | 2 | 2 | 2 | 2 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/lone_area_merge_test.dart` | 1 | 2 | 0 | 1 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/no_side_detail_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/notes_head_count_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/selected_day_fill_test.dart` | 1 | 8 | 0 | 1 | 0 | 통과 8 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/selection_ring_test.dart` | 11 | 11 | 11 | 11 | 9 | 통과 11 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/week_start_row_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/year_month_labels_test.dart` | 5 | 6 | 0 | 5 | 0 | 통과 6 · 실패 0 · skip 0 |
| `test/logic/planner_infinite/year_row_matches_today_line_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner_template/date_item_dots_test.dart` | 4 | 6 | 0 | 4 | 1 | 통과 6 · 실패 0 · skip 0 |
| `test/logic/planner_template/date_item_no_time_test.dart` | 1 | 1 | 0 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/planner_template/date_items_and_dday_test.dart` | 5 | 7 | 0 | 5 | 0 | 통과 7 · 실패 0 · skip 0 |
| `test/logic/planner_template/template_calendar_marks_test.dart` | 3 | 24 | 0 | 3 | 0 | 통과 24 · 실패 0 · skip 0 |
| `test/logic/planner_template/template_manage_test.dart` | 5 | 12 | 0 | 5 | 2 | 통과 12 · 실패 0 · skip 0 |
| `test/logic/planner_template/template_row_fold_test.dart` | 1 | 3 | 1 | 1 | 0 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/reminder/no_header_row_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/reminder/no_remaining_today_on_reminder_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/reminder/review_add_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/reminder/review_daily_test.dart` | 3 | 10 | 0 | 3 | 0 | 통과 10 · 실패 0 · skip 0 |
| `test/logic/reminder/review_interval_list_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/reminder/review_postpone_count_test.dart` | 1 | 1 | 0 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/reminder/review_weekly_test.dart` | 2 | 9 | 0 | 2 | 0 | 통과 9 · 실패 0 · skip 0 |
| `test/logic/reminder/routine_add_test.dart` | 5 | 5 | 5 | 5 | 1 | 통과 5 · 실패 0 · skip 0 |
| `test/logic/reminder/routine_day_rollover_test.dart` | 1 | 1 | 1 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/reminder/todo_add_test.dart` | 2 | 2 | 2 | 2 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/reminder/todo_done_stays_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/reminder/todo_to_plan_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/settings/color_pairs_test.dart` | 3 | 3 | 3 | 3 | 1 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/settings/day_start_change_keeps_past_test.dart` | 1 | 1 | 0 | 0 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/settings/day_start_wheel_test.dart` | 4 | 4 | 0 | 4 | 1 | 통과 4 · 실패 0 · skip 0 |
| `test/logic/settings/default_timer_mode_test.dart` | 1 | 1 | 1 | 0 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/settings/half_cell_names_and_mode_choices_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/settings/motivation_hint_test.dart` | 2 | 5 | 0 | 2 | 1 | 통과 5 · 실패 0 · skip 0 |
| `test/logic/settings/motivation_save_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/settings/motivation_text_default_test.dart` | 3 | 3 | 0 | 3 | 1 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/settings/removed_speed_chip_and_tutorial_replay_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/settings/review_intervals_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/settings/review_settings_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/settings/timer_defaults_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/settings/top_chips_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/settings/week_start_day_test.dart` | 2 | 2 | 0 | 2 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/tracker/app_clock_realtime_test.dart` | 3 | 3 | 0 | 3 | 3 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/tracker/background_elapsed_test.dart` | 3 | 3 | 3 | 3 | 3 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/tracker/cancel_button_back_icon_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/tracker/clock_fits_cell_test.dart` | 2 | 8 | 0 | 2 | 0 | 통과 8 · 실패 0 · skip 0 |
| `test/logic/tracker/crash_recovery_test.dart` | 3 | 4 | 0 | 3 | 3 | 통과 4 · 실패 0 · skip 0 |
| `test/logic/tracker/dial_stars_test.dart` | 1 | 1 | 1 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/tracker/exam_leave_block_test.dart` | 5 | 5 | 5 | 5 | 1 | 통과 5 · 실패 0 · skip 0 |
| `test/logic/tracker/exam_running_template_removed_test.dart` | 2 | 2 | 2 | 2 | 1 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/tracker/exam_skip_subject_test.dart` | 4 | 7 | 4 | 4 | 0 | 통과 7 · 실패 0 · skip 0 |
| `test/logic/tracker/exam_subject_start_times_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/tracker/exam_tab_test.dart` | 3 | 3 | 0 | 3 | 0 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/tracker/exam_template_kind_storage_test.dart` | 1 | 1 | 1 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/tracker/exam_timeline_test.dart` | 2 | 2 | 2 | 2 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/tracker/fullscreen_clock_test.dart` | 2 | 33 | 0 | 2 | 0 | 통과 33 · 실패 0 · skip 0 |
| `test/logic/tracker/fullscreen_rotate_dial_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/tracker/log_list_sort_test.dart` | 1 | 9 | 0 | 1 | 0 | 통과 9 · 실패 0 · skip 0 |
| `test/logic/tracker/measured_time_registration_test.dart` | 2 | 3 | 2 | 2 | 2 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/tracker/measurement_restore_test.dart` | 2 | 4 | 0 | 2 | 2 | 통과 4 · 실패 0 · skip 0 |
| `test/logic/tracker/measuring_target_test.dart` | 5 | 5 | 0 | 5 | 0 | 통과 5 · 실패 0 · skip 0 |
| `test/logic/tracker/monotonic_clock_test.dart` | 2 | 2 | 2 | 2 | 2 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/tracker/multi_segment_session_test.dart` | 2 | 2 | 2 | 2 | 1 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/tracker/node_segments_test.dart` | 8 | 8 | 0 | 8 | 8 | 통과 8 · 실패 0 · skip 0 |
| `test/logic/tracker/node_timer_inherit_test.dart` | 1 | 1 | 1 | 0 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/tracker/number_style_sheet_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/tracker/one_measurement_at_a_time_test.dart` | 5 | 7 | 2 | 5 | 4 | 통과 7 · 실패 0 · skip 0 |
| `test/logic/tracker/picker_new_node_test.dart` | 1 | 1 | 1 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/tracker/pomodoro_break_not_recorded_test.dart` | 3 | 3 | 2 | 3 | 3 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/tracker/pomodoro_controls_test.dart` | 3 | 6 | 3 | 3 | 0 | 통과 6 · 실패 0 · skip 0 |
| `test/logic/tracker/pomodoro_remaining_calc_test.dart` | 6 | 6 | 0 | 6 | 6 | 통과 6 · 실패 0 · skip 0 |
| `test/logic/tracker/result_sheet_buttons_test.dart` | 2 | 12 | 0 | 2 | 0 | 통과 12 · 실패 0 · skip 0 |
| `test/logic/tracker/result_sheet_inset_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/tracker/result_sheet_plans_test.dart` | 2 | 2 | 0 | 2 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/tracker/result_sheet_restore_test.dart` | 2 | 2 | 0 | 2 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/tracker/skeleton_slots_same_places_test.dart` | 1 | 3 | 0 | 1 | 0 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/tracker/stopwatch_laps_test.dart` | 3 | 3 | 3 | 3 | 0 | 통과 3 · 실패 0 · skip 0 |
| `test/logic/tracker/stopwatch_no_level_times_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/tracker/tab_lock_while_measuring_test.dart` | 1 | 1 | 1 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/tracker/tracker_break_toggle_and_combined_exam_test.dart` | 2 | 2 | 0 | 2 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/tracker/tracker_capsule_tabs_and_dial_countdown_test.dart` | 2 | 2 | 1 | 2 | 0 | 통과 2 · 실패 0 · skip 0 |
| `test/logic/tracker/tracker_safe_area_result_buttons_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| `test/logic/tracker/view_swipe_test.dart` | 6 | 6 | 6 | 6 | 2 | 통과 6 · 실패 0 · skip 0 |
| `test/pure/app_data_test.dart` | 12 | 12 | 0 | 12 | 12 | 통과 12 · 실패 0 · skip 0 |
| `test/pure/area_color_test.dart` | 2 | 2 | 0 | 2 | 2 | 통과 2 · 실패 0 · skip 0 |
| `test/pure/calendar_entries_test.dart` | 9 | 9 | 9 | 9 | 9 | 통과 9 · 실패 0 · skip 0 |
| `test/pure/calendar_label_groups_test.dart` | 4 | 4 | 0 | 4 | 4 | 통과 4 · 실패 0 · skip 0 |
| `test/pure/calendar_marks_test.dart` | 19 | 19 | 0 | 19 | 19 | 통과 19 · 실패 0 · skip 0 |
| `test/pure/day_window_test.dart` | 5 | 5 | 0 | 5 | 5 | 통과 5 · 실패 0 · skip 0 |
| `test/pure/force_layout_test.dart` | 3 | 3 | 3 | 3 | 3 | 통과 3 · 실패 0 · skip 0 |
| `test/pure/gantt_scale_test.dart` | 3 | 3 | 3 | 3 | 3 | 통과 3 · 실패 0 · skip 0 |
| `test/pure/infinite_header_test.dart` | 10 | 10 | 6 | 10 | 10 | 통과 10 · 실패 0 · skip 0 |
| `test/pure/korean_holidays_test.dart` | 5 | 26 | 0 | 5 | 5 | 통과 26 · 실패 0 · skip 0 |
| `test/pure/korean_particle_test.dart` | 2 | 2 | 2 | 2 | 2 | 통과 2 · 실패 0 · skip 0 |
| `test/pure/migration_test.dart` | 44 | 44 | 0 | 44 | 44 | 통과 44 · 실패 0 · skip 0 |
| `test/pure/node_hidden_test.dart` | 2 | 2 | 0 | 1 | 2 | 통과 2 · 실패 0 · skip 0 |
| `test/pure/node_lifecycle_test.dart` | 9 | 9 | 9 | 9 | 9 | 통과 9 · 실패 0 · skip 0 |
| `test/pure/node_tree_test.dart` | 24 | 24 | 24 | 24 | 24 | 통과 24 · 실패 0 · skip 0 |
| `test/pure/periodic_review_test.dart` | 4 | 4 | 0 | 4 | 4 | 통과 4 · 실패 0 · skip 0 |
| `test/pure/plan_hours_amount_test.dart` | 1 | 1 | 0 | 1 | 1 | 통과 1 · 실패 0 · skip 0 |
| `test/pure/red_days_test.dart` | 6 | 6 | 0 | 6 | 6 | 통과 6 · 실패 0 · skip 0 |
| `test/pure/study_date_utils_test.dart` | 2 | 2 | 2 | 2 | 2 | 통과 2 · 실패 0 · skip 0 |
| `test/pure/study_time_union_test.dart` | 7 | 7 | 7 | 7 | 7 | 통과 7 · 실패 0 · skip 0 |
| `test/pure/time_range_instants_test.dart` | 7 | 7 | 0 | 7 | 7 | 통과 7 · 실패 0 · skip 0 |
| `test/pure/time_zone_test.dart` | 3 | 3 | 0 | 3 | 3 | 통과 3 · 실패 0 · skip 0 |
| `test/pure/timer_settings_inherit_test.dart` | 2 | 2 | 2 | 2 | 2 | 통과 2 · 실패 0 · skip 0 |
| `test/pure/web_int_safety_test.dart` | 2 | 2 | 0 | 2 | 2 | 통과 2 · 실패 0 · skip 0 |
| `test/render/number_field/postpone_limit_number_fields_test.dart` | 1 | 1 | 0 | 1 | 0 | 통과 1 · 실패 0 · skip 0 |
| **합계** | **646** | **960** | **271** | **632** | **336** | 통과 960 · 실패 0 · skip 0 |

바깥쪽 결과가 없는 것 가운데 `test/pure`, `test/unit`은 화면 없이 함수만 부르는 테스트다.

## 따로 확인할 것

### expect가 없는 테스트

- `integration_test/flows_1210.dart:151` F1 첫 실행 → 나에게 맞추기 — `_expect`는 기대와 다르면 그 흐름을 "막힘"으로 `spec/flow_test_1210.jsonl`에 적고 넘어간다. 테스트는 실패하지 않는다. (통과 1)
- `integration_test/flows_1210.dart:223` F2 영역과 노드 만들기 — 기대를 확인하는 줄이 없다. 누를 것이 화면에 없으면 "막힘"으로 적고 넘어간다. (통과 1)
- `integration_test/flows_1210.dart:231` F3 계획 세우기 — `_expect`는 기대와 다르면 그 흐름을 "막힘"으로 `spec/flow_test_1210.jsonl`에 적고 넘어간다. 테스트는 실패하지 않는다. (통과 1)
- `integration_test/flows_1210.dart:269` F4 측정해서 기록 남기기 — `_expect`는 기대와 다르면 그 흐름을 "막힘"으로 `spec/flow_test_1210.jsonl`에 적고 넘어간다. 테스트는 실패하지 않는다. (통과 1)
- `integration_test/flows_1210.dart:323` F5 확인 필요 처리와 사유 — `_expect`는 기대와 다르면 그 흐름을 "막힘"으로 `spec/flow_test_1210.jsonl`에 적고 넘어간다. 테스트는 실패하지 않는다. (통과 1)
- `integration_test/flows_1210.dart:372` F6 분석과 회고 — `_expect`는 기대와 다르면 그 흐름을 "막힘"으로 `spec/flow_test_1210.jsonl`에 적고 넘어간다. 테스트는 실패하지 않는다. (통과 1)
- `integration_test/flows_1210.dart:397` F7 루틴 만들고 체크 — `_expect`는 기대와 다르면 그 흐름을 "막힘"으로 `spec/flow_test_1210.jsonl`에 적고 넘어간다. 테스트는 실패하지 않는다. (통과 1)
- `integration_test/flows_1210.dart:422` F8 복습 등록하고 미루기·완료 — `_expect`는 기대와 다르면 그 흐름을 "막힘"으로 `spec/flow_test_1210.jsonl`에 적고 넘어간다. 테스트는 실패하지 않는다. (통과 1)
- `integration_test/flows_1210.dart:462` F9 투두 만들고 기한 정하기 — `_expect`는 기대와 다르면 그 흐름을 "막힘"으로 `spec/flow_test_1210.jsonl`에 적고 넘어간다. 테스트는 실패하지 않는다. (통과 1)
- `integration_test/flows_1210.dart:507` F10 실시간이 아닌 기록 추가 — `_expect`는 기대와 다르면 그 흐름을 "막힘"으로 `spec/flow_test_1210.jsonl`에 적고 넘어간다. 테스트는 실패하지 않는다. (통과 1)
- `test/render/catalog/catalog_shots_test.dart:471` catalog shots (CATALOG_SHOTS=1일 때만) — 스크린샷을 찍는 용도다. `CATALOG_SHOTS=1`일 때만 돈다. (skip 1)
- `test/render/catalog/catalog_shots_test.dart:485` testWidgets(base, (t) async { (이름이 변수) — 스크린샷을 찍는 용도다. `CATALOG_SHOTS=1`일 때만 돈다. (안 돌림)

### 사용자 말과 어긋나 보이는 테스트

- `test/logic/onboarding/measure_step_box_test.dart:38` — 사용자 말 기록 spec/decisions.md:111은 "'지금 정하는 것' 상자 유지"인데 이 테스트는 "상자 없음"을 기대한다. 어느 쪽이 맞는지 확인이 필요하다.

### 돌리지 않은 테스트

- `integration_test/app_test.dart:9` study_tracker 통합 구동 스모크 테스트 — 기기가 있어야 도는 통합 테스트라 `flutter test`에 들지 않는다.
- `test/render/catalog/catalog_shots_test.dart:485` testWidgets(base, (t) async { (이름이 변수) — `CATALOG_SHOTS=1`일 때만 돈다.

## 근거로 든 줄

| 줄 | 그 줄에 적힌 말 |
|---|---|
| CLAUDE.md:13 (`CLAUDE.md`) | 설명은 두 곳에만 둔다. "정말 사용이 필요한 건 물음표 눌렀을 때 나오는 거, 동시에 그 페이지 처음 진입했을 때 나오는 거, 그걸로 충분하다니까" / "빈 버튼에 눌러서 시험 고르기 같은 글자 필요 없어요. 그래프 뷰 범례를 상시 설명하고 있을 필요 없어요." (사용자 말 그대로, 2026-12-09… |
| CLAUDE.md:17 (`CLAUDE.md`) | 그림자 처리하지 않는다. "카드 구역 안쪽이 회색인 건 상관이 없어. 근데 카드 구역의 선 밖에다가 왜 회색 처리를 하냐고. 그림자 처리하지 말라고 제발." (사용자 말 그대로, 2026-12-09) 같은 날 앞서 한 말: "옅은 채움도 포함이야. 회색을 왜 써 니가 멋대로."(음성 인식은 '체험') 근… |
| CLAUDE.md:23 (`CLAUDE.md`) | 고정 높이 상자 안 글자는 maxLines + ellipsis, Row 안 글자는 Flexible/Expanded로 감싼다. 글자 배율 1.3에서도 overflow가 없어야 한다. |
| CLAUDE.md:24 (`CLAUDE.md`) | 시계·원판·차트 등 화면 비율로 크기가 정해지는 요소는 고정 px 여백을 빼서 크기를 정하지 않는다. 크기는 가용 영역의 비율로 정하고, 다른 위젯이 차지하는 자리는 상수가 아니라 레이아웃(Flex, LayoutBuilder 측정 등)으로 나눈다. |
| CLAUDE.md:25 (`CLAUDE.md`) | 작업 단위가 끝날 때마다 `flutter analyze`를 통과시키고, 320/600/840/1280 폭에서 overflow가 없는지 위젯 테스트로 확인한다. |
| CLAUDE.md:26 (`CLAUDE.md`) | 단계가 끝날 때 `flutter build web`도 통과시키고, 순수 로직 테스트(`test/pure/`: 시계·마이그레이션·통계 등)는 `flutter test --platform chrome test/pure`로도 돌린다. 웹(JS)은 비트 연산이 32비트, 정수는 2^53까지만 정확하므로 `1 <… |
| CLAUDE.md:46 (`CLAUDE.md`) | 말줄임으로 잘린 글자는 길게 누르기(웹·윈도우는 마우스 올리기)로 전체를 보여 준다. |
| CLAUDE.md:48 (`CLAUDE.md`) | 칩·짧은 항목 묶음은 Wrap 대신 `ChipRow`(한 줄, 모자라면 가로 스크롤)를 쓴다. |
| CLAUDE.md:49 (`CLAUDE.md`) | 입력칸은 AppTextEditingController를 쓴다. |
| CLAUDE.md:50 (`CLAUDE.md`) | 내비게이션(하단 내비, 좌측 레일·서랍, 페이지 안 미니 탭)의 선택 표시는 모두 트래커 방식 탭과 같은 모양: 선택 항목 배경을 프라임 컬러로 채우고 아이콘·글자는 흰색. |
| CLAUDE.md:51 (`CLAUDE.md`) | 하단 내비는 `NavTabBar`(아이콘 위·이름 아래), 페이지 안 미니 탭은 `NavCapsuleBar`(본문 위에 뜬 높이 34 캡슐, 아이콘 옆 이름 한 줄)를 쓴다. |
| CLAUDE.md:52 (`CLAUDE.md`) | 같은 페이지 안의 칸·모드끼리는 공통 골격을 쓰고, 같은 역할의 요소는 같은 자리·같은 크기로 둔다(예: 트래커 `TrackerSkeleton`). |
| CLAUDE.md:53 (`CLAUDE.md`) | 버튼이 있는 창·시트는 버튼을 고정하고 내용만 스크롤한다. 내용이 길어져도 버튼이 화면 밖으로 밀리면 안 된다. |
| CLAUDE.md:54 (`CLAUDE.md`) | 본문은 화면 끝까지 그리고, 안전 영역 인셋은 누르는 요소(앱 바 버튼, 레일·서랍, 하단 내비, 떠 있는 버튼, 시트 안 버튼, 목록 마지막 여백)만 피한다. |
| CLAUDE.md:57 (`CLAUDE.md`) | 사용자 데이터(노드·계획·기록·루틴·그래프 관문과 간선·노드 연결 등)는 모두 앱 상태에 두고 SQLite(프로필별 DB의 `app_store`)에 저장한다. 화면·로직 코드는 상태에서만 읽는다. |
| CLAUDE.md:58 (`CLAUDE.md`) | 화면·로직 코드에 특정 데이터를 박지 않는다: 노드·계획 id(`'math'`, `'b7'` 등), 이름, 수치, 날짜, 예시 문장. id로 분기하는 코드(`if (id == 'mathp')`)도 금지. 규칙은 데이터(간선, 기간, 진행도)에서 일반적으로 계산한다. |
| CLAUDE.md:59 (`CLAUDE.md`) | 예시 데이터는 `assets/seed/app_state_seed.json` 한 곳에만 둔다. 프로필 DB를 처음 열 때 앱 상태가 없으면 한 번만 넣는다. 예시가 더 필요하면 이 파일에 추가한다. 출시할 때는 이 파일을 `{}`로 비운다. |
| CLAUDE.md:60 (`CLAUDE.md`) | 처음 상태(`AppState.initial()`)는 설정 기본값만 갖고 데이터는 비어 있다. 모든 화면은 데이터가 없어도 깨지지 않는다(빈 상태 overflow 테스트). |
| CLAUDE.md:61 (`CLAUDE.md`) | 기존 데이터로 계산할 수 있는 값(합계, 비율, 횟수, 완성도)은 저장하지 않고 계산한다. 계산할 데이터가 없으면 지어내지 않고 0이나 빈 상태를 보인다. |
| CLAUDE.md:63 (`CLAUDE.md`) | '오늘'과 지금 시각은 실제 시계(`AppClock`)에서 얻는다. 테스트는 `test/flutter_test_config.dart`에서 시계를 고정한다. |
| CLAUDE.md:64 (`CLAUDE.md`) | 시간 범위나 시점을 가진 데이터는 날짜와 시각을 나눠 저장하지 않는다. 시작·끝은 각각 하나의 일시(epoch ms, AppClock 기준)로 저장한다. '몇 일째(day index) + 하루 안의 분' 같은 분리 저장은 금지한다. 날짜·하루 단위 값은 저장하지 않고, 필요할 때 일시와 dayStartT… |
| CLAUDE.md:67 (`CLAUDE.md`) | 시간 범위 입력은 `DateTimeRangeFields`(시작·끝 각각 날짜 + 시각) 하나를 쓴다. |
| CLAUDE.md:68 (`CLAUDE.md`) | 저장 형식을 바꾸면 `AppState.schemaVersion`을 올리고 `app_state_migration.dart`에 옮기는 함수와 테스트를 둔다. |
| CLAUDE.md:69 (`CLAUDE.md`) | 데이터 초기화(프로필 메뉴)는 지금 프로필 DB의 앱 데이터와 스냅샷을 지운다. 로그인 계정 정보는 남기고, 예시 데이터는 다시 넣지 않는다. |
| decisions.md:30 (`spec/decisions.md`) | [말씀] 설명은 두 곳에만 둔다. "정말 사용이 필요한 건 물음표 눌렀을 때 나오는 거, 동시에 그 페이지 처음 진입했을 때 나오는 거, 그걸로 충분하다니까" / "빈 버튼에 눌러서 시험 고르기 같은 글자 필요 없어요. 그래프 뷰 범례를 상시 설명하고 있을 필요 없어요." (사용자 말 그대로, 2026-… |
| decisions.md:35 (`spec/decisions.md`) | [말씀] 그림자 처리하지 않는다. "카드 구역 안쪽이 회색인 건 상관이 없어. 근데 카드 구역의 선 밖에다가 왜 회색 처리를 하냐고. 그림자 처리하지 말라고 제발." (사용자 말 그대로, 2026-12-09) 같은 날 앞서 한 말: "옅은 채움도 포함이야. 회색을 왜 써 니가 멋대로."(음성 인식은 '체… |
| decisions.md:37 (`spec/decisions.md`) | [말씀] 그림자 예외와 처리(2026-12-09): ∞ 보기 노란 점 번짐은 지운다. ∞ 보기 머리의 고른 칸 테두리는 그림자 기능이 아니라 테두리 자체로 그린다. 시험 화면 지금 과목 점의 프라임 번짐과 포모도로 원판 아우라는 좋다(남긴다). 서랍·말풍선·작은 창·떠 있는 버튼·대화상자·메뉴·시트의 그… |
| decisions.md:39 (`spec/decisions.md`) | [말씀] 내비게이션(하단·좌측·미니 탭) 선택 표시는 프라임 컬러(#50BCDF) 배경 + 흰 글씨. (12/6) |
| decisions.md:40 (`spec/decisions.md`) | [말씀] 플래너 보기 전환 버튼과 연·월·주·일 선택도 프라임 + 흰 글씨. 보기 메뉴의 체크 표시·검정 배경은 잘못. (12/8) |
| decisions.md:42 (`spec/decisions.md`) | [말씀] 입력칸의 한글 조합 중 밑줄을 고친다. (12/8) |
| decisions.md:43 (`spec/decisions.md`) | [말씀] 시각 입력은 폰 알람처럼 스크롤 휠 [오전/오후 \| 시 \| 분], 분은 1분 단위. (12/8) |
| decisions.md:44 (`spec/decisions.md`) | [말씀] 숫자 입력도 휠(→ 2026-12-09 변경: 숫자 휠 삭제, 키보드 입력). 휠이 있는 곳에는 −/+ 버튼 없음. 휠은 0~999, 칸의 최소·최대를 벗어나면 최소·최대로 되돌림. (12/8) |
| decisions.md:45 (`spec/decisions.md`) | [말씀] 숫자를 누르면 기존 값이 든 키보드 입력이 기본. (12/8) |
| decisions.md:47 (`spec/decisions.md`) | 숫자 휠은 없애고 키보드 입력으로 한다. (→ 12/8의 "숫자 입력도 휠" 변경) |
| decisions.md:49 (`spec/decisions.md`) | [말씀] 시각 휠의 모양(2026-12-09): "시간 휠을 사용하는 공간에는 위아래를 살짝 비워둔 상태에서 시작을 하는 게 맞다 … 그런 특이한 케이스에서는 그 부분을 공간으로서 남겨놔도 크게 이상하지가 않아." "비어 있다가 값을 만지거나 돌릴 때 위아래 숫자가 나타난다. 맞아요. 그리고 그때 흐릿하… |
| decisions.md:50 (`spec/decisions.md`) | [말씀] 시각 휠의 앞뒤 숫자는 손을 떼고 휠이 멈추면 사라진다("추측이 사실입니다. 맞습니다."). "고른 값 뒤에 있는 회색 둥근 바탕 상자는 그림자와 마찬가지의 쓰레기입니다. 지우세요." (2026-12-09) |
| decisions.md:51 (`spec/decisions.md`) | [말씀] 날짜 입력은 미니 달력. (12/8) |
| decisions.md:57 (`spec/decisions.md`) | [말씀] 3/8 하루 시작 시각은 휠. (12/8) |
| decisions.md:58 (`spec/decisions.md`) | [말씀] 4/8 첫 영역: 미리보기는 입력과 바로 연동. 데이터 초기화 뒤에도 최소한 있는 데이터는 보여 준다. (12/8) |
| decisions.md:59 (`spec/decisions.md`) | [말씀] 4/8 하위 삭제는 하위 줄 끝의 x로(아래 칩 목록이 아니라). 하위를 추가해도 화면이 밀리지 않는다. (12/8) |
| decisions.md:60 (`spec/decisions.md`) | [말씀] 4/8 색: 팔레트 먼저 + 자유 색 버튼. 안 고르면 자동 배정. 하위 색은 영역과 같게도, 따로도. (12/8) |
| decisions.md:62 (`spec/decisions.md`) | [말씀] 4/8 하위는 3개까지, 다 차면 제한 안내 문구. (12/9) |
| decisions.md:63 (`spec/decisions.md`) | [말씀] 5/8 시험 미리보기는 시험 전체를 보여 준다. (12/9) |
| decisions.md:64 (`spec/decisions.md`) | [말씀] 6/8 포모도로: 파이 대신 막대로, 휴식 소개만, 한 사이클, 합친 색. 디자인 OK. (12/8~12/9) |
| decisions.md:65 (`spec/decisions.md`) | [말씀] 8/8 힌트는 "노력하기로 한 이유를 적어주세요", 예시 삭제. 빈 줄을 숨기는 것은 좋다. (12/8~12/9) |
| decisions.md:76 (`spec/decisions.md`) | [예] '오늘 공부 시간'·'확인 필요'를 누르면 각 목록으로 간다. (12/8) |
| decisions.md:78 (`spec/decisions.md`) | [말씀] '오늘 공부 시간' 그래프: 위젯을 추가해 여러 가지 해 본다. 그래프 3종 모두, 하위로 들어가는 버튼은 눈에 보이게. (12/8) |
| decisions.md:79 (`spec/decisions.md`) | [말씀] 일주일 기록: 회색 사각형을 지우고, 요일 위 선 부분에만 프라임색으로 표기. '누르면 분석으로' 삭제. (12/9) |
| decisions.md:83 (`spec/decisions.md`) | [말씀] 머리 3줄. 접힘 가로 5 × 세로 3, 주 펼침 가로 10 × 세로 3. (12/8) |
| decisions.md:84 (`spec/decisions.md`) | [말씀] 1줄 \|1·3·7\| … \|>\|(특이사항 위), 2줄 \|연\|월\|요일\|특이사항\|, 3줄 요일. 초기화 버튼 삭제. 머리에 글자를 넣지 않는다. (12/8) |
| decisions.md:85 (`spec/decisions.md`) | [말씀] 연·월·특이사항은 세로 병합. 월 글자를 달마다 반복하지 않는다. 연도는 세로, 스크롤을 따라가다 사라진다. 연 단위만 빼고 모든 단위에 적용. (12/8~12/9) |
| decisions.md:86 (`spec/decisions.md`) | [말씀] 1·3·7 버튼은 지금 코드에 있는 것 그대로이며, 고장 난 것을 고친다. (12/8~12/9) |
| decisions.md:87 (`spec/decisions.md`) | [말씀] 분류 머리는 최소 3줄. 2·3줄 전환 꺾쇠 삭제. (12/8~12/9) |
| decisions.md:88 (`spec/decisions.md`) | [말씀] 빈 칸을 만들지 말고 병합. (12/8) |
| decisions.md:89 (`spec/decisions.md`) | [말씀] 노란 점이 위쪽에서 동작하지 않는 것을 고친다. (12/9) |
| decisions.md:90 (`spec/decisions.md`) | [말씀] 고른 날은 프라임 채움. (12/9) |
| decisions.md:93 (`spec/decisions.md`) | [말씀] 주·일 보기의 '종일' 줄 삭제. (12/8) |
| decisions.md:94 (`spec/decisions.md`) | [말씀] 연·월 보기에서 날짜를 누르면 작은 창. (12/9) |
| decisions.md:95 (`spec/decisions.md`) | [말씀] 빨간 날: 기본은 토요일 파랑, 공휴일 빨강. 설정에 토·일·공휴일·대체공휴일 네 가지, 각각 [색상 \| 미표기] 방식 3단. 사용자 휴일 추가 필요. (12/8) |
| decisions.md:96 (`spec/decisions.md`) | [말씀] 탭 이름 '템플릿'. 기념일 = 반복, 이벤트 = 1회, 일정 = 반복 없음. 색은 항목마다. (12/8) |
| decisions.md:97 (`spec/decisions.md`) | [말씀] 날짜 항목은 칸 오른쪽 위 점으로, 3개까지 점, 그다음은 +. (12/8) |
| decisions.md:98 (`spec/decisions.md`) | [말씀] 시각 있는 날짜 항목은 없다. (12/9) |
| decisions.md:99 (`spec/decisions.md`) | [말씀] D-day는 양방향. 어디에 보일지는 미정. (12/8~12/9) |
| decisions.md:106 (`spec/decisions.md`) | [말씀] 간격 복습과 일일·주간 복습 둘 다 둔다. 일일은 한다. 주간은 요일을 고른다. (12/8) |
| decisions.md:107 (`spec/decisions.md`) | [말씀] 노드는 하나씩 체크. 미루기는 일일·간격만. 주간을 놓치면 '안 함'. (12/8~12/9) |
| decisions.md:110 (`spec/decisions.md`) | [말씀] 설명은 ?를 누르면 요소별 반투명 팝업 + 이전/스킵/다음. 특히 위젯 설정과 위젯을 눌렀을 때 동작. (12/8) |
| decisions.md:111 (`spec/decisions.md`) | [예] '지금 정하는 것' 상자 유지, 튜토리얼 다시 보기는 초기화하지 않음, 안내 문구 복사는 지금 안 함. (12/8) |
| decisions.md:132 (`spec/decisions.md`) | [말씀] 템플릿이 미래에만 적용되는 이유: "템플릿은 나 이때부터 혹은 미래에 이런 식으로 할 거야 라고 하는 초기 값이라 가지고 당연히 그렇게 적용이 돼야 하는 거고요. … 계획을 세운다는 건 과거의 계획을 세우는 게 아니라 항상 미래의 계획을 세우는 거잖아. 템플릿은 계획을 세우기 위한 템플릿이기 때… |
| decisions.md:136 (`spec/decisions.md`) | [말씀] 영역 우선순위: "난 저런 말 한 적 없는데 … 드래그한 순서가 아니라 드래그로 순서를 위아래로 맞출 수 있고요. 위에서부터가 우선순위를 가지는 거라고. … 드래그를 해서 위에 뒀어. 그럼 걔가 우선순위. 아래에 뒀어. 걔는 순위가 낮아." |
| 뼈대:122 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 노드는 삭제하지 않는다. 지금은 숨기고, 과거를 볼 때는 보인다. |
| 뼈대:128 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 영역(루트) 노드를 드래그로 순서를 바꾼다. 순서가 곧 우선순위이고 점수는 없다. |
| 뼈대:227 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 포모도로는 숫자 없이 원판으로만 보여준다. 카운트다운, 카운트업, 시험 타이머는 숫자로만 보여준다. |
| 뼈대:231 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 전체 화면 모드가 있다. 앱바, 내비게이션, 상태 표시줄을 덮고 타이머만 크게 보여준다. 화면을 누르면 조작 버튼과 나가기가 잠깐 나타난다. 시험 타이머에도 있다. |
| 뼈대:287 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | **한 번에 노드 하나**: 한 번에 노드 하나만 잰다. 말단뿐 아니라 중간 노드(예: 수학)도 잴 수 있다. 겹쳐 재지 않는다. 겹쳐 재면 같은 시간이 두 번 쌓여 합이 맞지 않는다. |
| 뼈대:288 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | **구간**: 재는 노드가 바뀌거나 일시정지하면 구간을 닫고 새로 연다. 기록은 구간 단위(구간 id, 세션 id, nodeId, 시작, 끝, 계획 id)다. |
| 뼈대:289 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | **상위 시간**: 상위 노드의 시간은 따로 재지 않고, 그 노드와 자손에서 잰 구간을 더한 값이다. 상위 계층 기록과 경로는 저장하지 않고 트리에서 계산한다. 하위를 재지 않은 구간(그 노드를 직접 잰 시간)은 그 노드에만 남는다. |
| 뼈대:301 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 측정 중에도 대상을 옮길 수 있다. 예) 수능 › 28학년도 수능 › 수학 › 개념 학습을 재다가 기출 풀이로 넘어간다. (이전: 측정 중에는 대상을 바꿀 수 없고 하위 계층만 더한다) |
| 뼈대:304 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 위 계층 노드(예: 수학)나 다른 영역으로 옮겨도 측정은 이어지고 결과 창은 띄우지 않는다. 상위 시간은 구간의 합이라 계층마다 끝을 따로 적지 않는다. (2026-12-07 바꿈. 이전: 새 노드의 조상인 계층은 계속 재고, 조상이 아닌 계층은 그 시점에 끝난다) |
| 뼈대:306 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 옮길 때 확인 창은 매번 띄운다. 트래커 설정에서 끌 수 있고, 끄면 '자동 저장'이다. 묻지 않고 설정한 대로 바로 적용한다. (2026-12-03 정함) |
| 뼈대:353 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | \| 시간식 \| 날짜 + 시간 양 \| 오늘 2시간 \| 시간 계획: 일정을 다시 계산 \| |
| 뼈대:359 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 기한 없는 항목은 리마인더에 있다. 매일 하는 것은 루틴, 규칙성 없는 것은 투두다. 기한을 정하는 순간 플래너의 계획이 된다. |
| 뼈대:389 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 영역 캡슐: 위쪽 영역 캡슐(트리의 루트)을 누르면 그 영역으로 바뀐다. 목표 그래프가 아직 없는 영역은 하위 노드 목록과 "구조 편집에서 노드 만들기"가 나온다. |
| 뼈대:390 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 구조 편집: 트리 목록이다. 줄 왼쪽 손잡이를 끌어 같은 부모 안에서 순서를 바꾼다(루트끼리 끌면 영역 순서). 펼침 화살표로 접고 편다. +로 그 자리에 하위 노드를 바로 만든다. "영역 추가"로 루트를 만든다. |
| 뼈대:392 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 숨기기: ⋯ 메뉴에서 숨긴다. 지운 것이 아니라 고르기 목록과 보기에서만 빠진다. |
| 뼈대:393 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 노드 상세: 노드 이름을 누르면 노드 상세가 열린다. 목표 그래프와 구조 편집 어디서든 같다. 데이터가 아직 없는 노드도 경로, 진도·목표 빈칸, 하위 목록이 나온다. |
| 뼈대:460 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | **달력 머리**: 왼쪽 달력 머리는 3줄이다. 1줄은 연 열 위에 모든 계획 열의 칸 수를 바꾸는 1·3·7 버튼, 특이사항 열 위에 주 접기·펴기 버튼(누르면 바로 반응, 주 단위가 아니면 같은 자리에 흐리게 비활성)이 있고 그 사이 칸은 비운다. 2·3줄에서 연·월·특이사항 열은 두 줄을 병합한 칸… |
| 뼈대:477 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | **칸 폭을 바꾸는 곳**: 세부 계획은 머리에서 선택한 뒤 제목 왼쪽 색 점을 누르면 그 열만 3 ↔ 7칸. 영역은 이름 왼쪽 색 점(주차 숫자와 같은 색)을 선택 없이 누를 때마다 1칸(접힘) → 3칸 → 7칸 → 1칸을 돈다(주 단위가 아니면 1 ↔ 3). 달력 머리 맨 윗줄 첫 칸의 1·3·7 버… |
| 뼈대:483 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | **특이사항 목록**: 특이사항 열 머리의 알림 아이콘을 누르면 특이사항 목록 화면으로 간다. 처리할 것(사유 필요 먼저, 그다음 확인 필요)과 특이사항(최근 것부터)이 나온다. |
| 뼈대:487 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | **연**: 12개월 작은 달력이고, 날짜 칸의 진하기가 그날 공부 시간이다. 월 이름을 누르면 월 보기로 간다. 날짜를 누르면 그날의 계획·기록·날짜 항목을 색 점 + 이름 한 줄씩 보여 주는 작은 창이 그 칸 옆에 뜨고, 창의 [일 보기]로 그날 일 보기로 간다. 창 밖을 누르면 닫힌다. (2026-… |
| 뼈대:488 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | **월**: 여러 날 계획은 띠로 이어지고, 날짜마다 공부 시간, 일정식 계획, 사유가 보인다. 확인 필요가 있는 날은 칸 테두리 색이 바뀐다. 보기 모드에서 날짜(칸 안의 띠·+N 포함)를 누르면 연과 같은 작은 창이 뜨고, 창의 [일 보기]로 그날 일 보기로 간다. (2026-12-09 수정. 이전:… |
| 뼈대:489 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | **주·일**: 24시간 시간 축이다. 점유 시간(잠, 식사, 통학)이 빗금으로 깔린다. 종일 줄은 없다: 시각 없는 계획(날짜 단위 계획)과 시간 없이 남긴 한 일은 주·일 보기에 보이지 않고 ∞·월 보기에서 본다. (2026-12-08 수정. 이전: 점유 시간(잠, 식사, 통학)이 빗금으로 깔리고, … |
| 뼈대:512 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 한국 법정 공휴일은 가져오고, 사용자 휴일(연차, 개교기념일, 축제)은 템플릿 탭의 날짜 항목으로 언제든 추가한다. (2026-12-08 수정. 이전: 한국 법정 공휴일은 가져오고, 사용자 휴일(연차, 개교기념일, 축제)은 언제든 추가한다.) |
| 뼈대:523 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 버튼: 캘린더에서 보기(그 기간의 월 보기로 간다), 편집, 끝내기. |
| 뼈대:524 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 편집: 이름, 시작·끝, 한 주(요일마다 "이름 시작–끝", 예: 수업 9–13), 메모를 고친다. 미래에만 적용된다. |
| 뼈대:525 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 끝내기: 확인 뒤 끝날을 오늘로 줄인다. 지난 기간은 그대로다. |
| 뼈대:526 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 캘린더 표시: 연·월·∞에서는 기간이 띠로, 주·일에서는 한 주 틀이 고정 일정 블록으로 보인다. |
| 뼈대:527 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 연: 달 이름 아래에 그달에 걸친 템플릿 이름표. |
| 뼈대:528 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 월: 날짜 칸 위쪽에 템플릿 띠(점선 테두리, 시작 칸과 주의 첫 칸에만 이름). |
| 뼈대:529 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | ∞: 특이사항 열 안에 템플릿마다 가는 세로 선. |
| 뼈대:530 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 주·일: 시간 축에 "수업 · 2학기"처럼 이름이 붙은 연한 색 블록. 점유 시간 빗금과 함께 깔리고, 계획·기록을 덮지 않는다. |
| 뼈대:534 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 플래너 위쪽 탭 이름은 '템플릿'이고, 안에 기간 템플릿, 날짜 항목, D-day가 있다(이전 탭 이름: 기간 템플릿). 플래너 설정에 있던 반복 일정과 D-day는 여기로 옮겼다. |
| 뼈대:536 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | D-day: 기준일과 방향을 고른다. 그날까지 남은 날(D-n) / 그날부터 지난 날(D+n) / 둘 다. 간격은 없다(날마다 센다). (2026-12-09 수정. 이전: 그날부터 지난 날(D+n, n일마다 표시)) |
| 뼈대:539 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 누르면 자세히: ∞ 보기는 특이사항 열의 그 주 칸을 누르면 그 주 항목이 "8일(화) 가족 기념일"처럼 날짜·요일·이름·색 점으로 나온다(확인 필요·사유와 같은 목록). 캘린더 보기 연·월은 날짜를 누르면 뜨는 작은 창에 그날 항목이 나온다. |
| 뼈대:540 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 빨간 날(플래너 디자인 설정): 토요일·일요일·공휴일·대체공휴일마다 기본 색 / 직접 고른 색 / 미표기를 고른다. 기본 색은 토요일 파랑, 일요일·공휴일·대체공휴일 빨강. 공휴일·대체공휴일이 요일보다 먼저다. 모든 달력이 같은 규칙으로 날짜 글자 색을 정한다. |
| 뼈대:573 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 짧은지 긴지는 자동으로 정한다. 1일이면 그날만, 2일 이상이면 플래너에서 그 구간 전체를 회색으로 덮는다. 2일 감기가 일주일 전체를 덮지는 않는다. |
| 뼈대:606 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | \| 복습 \| 간격 복습(직접 등록, 정한 간격마다), 일일 복습(매일), 주간 복습(정한 요일). OS 푸시(일일 복습은 정한 시각, 주간 복습은 정한 요일의 정한 시각. 켜기·끄기는 복습 알림 설정 하나) \| 간격·일일 복습은 미룬 것으로 센다. 사용자가 정한 간격만큼 뒤로 밀린다. 주간 복습은 미룰 … |
| 뼈대:609 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 루틴과 기한 있는 투두는 플래너에서도 다룬다. 기한 없는 투두는 리마인더에서만 추가·관리한다. 기한을 정하면 플래너의 계획이 되고, 리마인더와 플래너 양쪽에서 보이며 어느 쪽에서 기록해도 같은 기록이다. |
| 뼈대:623 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 복습은 세 종류다: 간격 복습, 일일 복습, 주간 복습. 하나를 고르는 것이 아니라 셋 다 있다. (2026-12-08 추가) |
| 뼈대:625 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 일일 복습: 매일, 그날 배운 것을 그날 복습한다. (2026-12-08 추가) 하루에 하나이고, 그날(하루 시작 시각 기준) 측정·기록한 노드 목록이 나와 노드마다 하나씩 체크한다. 모두 체크하면 성공. 알림은 설정에서 정한 시각. 리마인더 복습 칸 안에서 간격 / 일일 / 주간으로 나눠 보인다. 미루… |
| 뼈대:631 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 미루기는 횟수로 제한한다. 기본 3번 연속이고 사용자가 바꿀 수 있으며, 넘기면 만료된다. 미룰 수 있는 것은 간격 복습과 일일 복습뿐이고, 리마인더에서 바로 미룬다. 주간 복습은 미룰 수 없다. (2026-12-08 수정. 이전: 미룰 수 있는 것은 복습뿐이고, 리마인더에서 바로 미룬다.) |
| 뼈대:681 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 하루는 기본적으로 기기 시간대의 자정에 바뀐다. 사용자가 하루 시작 시각을 바꿀 수 있다. |
| 뼈대:683 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 경계를 넘는 세션은 날짜별로 나뉜다. |
| 뼈대:684 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 주 시작 요일은 설정이다(본인은 월요일). |
| 뼈대:689 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 앱이 죽으면 다시 열 때 쓰던 내용을 최대한 되살린다. 복구가 안 되면 사라진다. 트래커는 저장된 시작값으로 기록을 고치게 물어본다. |
| 뼈대:690 (`spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md`) | 백업은 사용자별 SQLite DB 내보내기와 가져오기다. 외부 형식(엑셀) 가져오기와는 별개다. |
| 연결:26 (`spec/ver.1.0.1/study_tracker 1.0.1 페이지와 연결 (최신).md`) | ### 처음 설치했을 때 |

## `integration_test/app_test.dart`

- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 9 | study_tracker 통합 구동 스모크 테스트 | 로직 |  | 근거 못 찾음 | 없음 | 없음 | 없음 | 있음 | 안 돌림 |

## `integration_test/flows_1210.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 사용 흐름 테스트(spec/night_1210.md N4). '페이지와 연결 (최신)'의 주요 동작 흐름을 빈 데이터에서 시작해 사용자가 누르는 순서대로 따라간다.  막히는 단계에서 앱을 고치지 않는다: 그 단계에서 흐름을 멈추고 이유를 결과 파일(spec/flow_test_1210.jsonl)에 적은 뒤 다음 흐름으로 간다. 그래서 테스트 자체는 실패하지 않는다(결과는 파일을 본다).  실행: flutter test test/flows/flows_1210_test.dart (integration_test/flows_1210_test.dart는 기기에서 돌리는 입구다. 기기에서는 실제 프로필 DB를 쓰게 되므로 이번 조사에서는 돌리지 않았다.)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 151 | F1 첫 실행 → 나에게 맞추기 | expect 없음 | 페이지 onboarding | 근거 못 찾음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 있음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 통과 1 |
| 223 | F2 영역과 노드 만들기 | expect 없음 | 페이지 onboarding · 페이지 specialList | 근거 못 찾음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 있음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 통과 1 |
| 231 | F3 계획 세우기 | expect 없음 | 페이지 onboarding · 페이지 specialList | 근거 못 찾음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 있음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 통과 1 |
| 269 | F4 측정해서 기록 남기기 | expect 없음 | 페이지 onboarding · 페이지 specialList | 근거 못 찾음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 있음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 통과 1 |
| 323 | F5 확인 필요 처리와 사유 | expect 없음 | 페이지 specialList | 근거 못 찾음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 있음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 통과 1 |
| 372 | F6 분석과 회고 | expect 없음 | 페이지 onboarding · 페이지 specialList | 근거 못 찾음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 있음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 통과 1 |
| 397 | F7 루틴 만들고 체크 | expect 없음 | 페이지 onboarding · 페이지 specialList | 근거 못 찾음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 있음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 통과 1 |
| 422 | F8 복습 등록하고 미루기·완료 | expect 없음 | 페이지 onboarding · 페이지 specialList | 근거 못 찾음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 있음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 통과 1 |
| 462 | F9 투두 만들고 기한 정하기 | expect 없음 | 페이지 onboarding · 페이지 specialList | 근거 못 찾음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 있음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 통과 1 |
| 507 | F10 실시간이 아닌 기록 추가 | expect 없음 | 페이지 onboarding · 페이지 specialList | 근거 못 찾음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 있음 | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 애매: expect가 아니라 파일 안 _expect로 확인함(어긋나도 실패하지 않고 막힌 단계로 적음) | 통과 1 |

## `test/logic/account_sync/backup_file_test.dart`

- 기능: 백업: 파일 내보내기·가져오기
- 옮기기 전: `test/sync_backup_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 88 | 백업: 파일로 내보내고, 고른 파일로 가져오기 내보낸 파일을 가져오면 그때 데이터로 돌아감(확인 창을 거쳐) | 로직 | 계정·동기화 › 백업: 파일 내보내기·가져오기 | 뼈대:690 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 121 | 백업: 파일로 내보내고, 고른 파일로 가져오기 백업이 아닌 파일은 거절하고 데이터는 그대로 | 로직 | 계정·동기화 › 백업: 파일 내보내기·가져오기 | 뼈대:690 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/account_sync/login_persistence_test.dart`

- 기능: 로그인 유지: 다시 켜도 그 계정과 데이터
- 옮기기 전: `test/audit_stage2_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사(spec/audit_gemini_1207.md) 2단계: 로그인·저장소 P0 재현 테스트

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 13 | #6 다시 켜도 로그인이 유지됨 로그인하고 고친 뒤 앱을 다시 켜면 그 계정과 그 데이터 | 로직 | 계정·동기화 › 로그인 유지: 다시 켜도 그 계정과 데이터 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/account_sync/profile_db_isolation_test.dart`

- 기능: 로그인·로그아웃: 프로필 DB를 서로 덮어쓰지 않음
- 옮기기 전: `test/audit_stage2_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사(spec/audit_gemini_1207.md) 2단계: 로그인·저장소 P0 재현 테스트

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 14 | #7 로그인·로그아웃이 다른 프로필 DB를 덮어쓰지 않음 게스트 → 로그인 → 고침 → 로그아웃 → 다시 로그인 | 로직 | 계정·동기화 › 로그인·로그아웃: 프로필 DB를 서로 덮어쓰지 않음 | 근거 못 찾음 | 있음 | 있음 | 있음 | 없음 | 통과 1 |
| 47 | #7 로그인·로그아웃이 다른 프로필 DB를 덮어쓰지 않음 오프라인 계정 UUID: 같은 아이디면 같고, 다른 아이디면 다름 | 로직 | 계정·동기화 › 로그인·로그아웃: 프로필 DB를 서로 덮어쓰지 않음 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/account_sync/storage_fallback_test.dart`

- 기능: 저장소: SharedPreferences 폴백(웹)
- 옮기기 전: `test/unit/storage_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사 2단계: 저장소(SqliteService)·로그인 프로필 DB

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 15 | #8 SharedPreferences 폴백(웹): 새로고침 뒤에도 내보내기·병합에 데이터 새 서비스(새로고침)로 내보내면 저장소의 칸이 모두 나옴 | 로직 | 계정·동기화 › 저장소: SharedPreferences 폴백(웹) | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 30 | #8 SharedPreferences 폴백(웹): 새로고침 뒤에도 내보내기·병합에 데이터 새로고침 뒤 게스트 → 계정 병합: 게스트 데이터가 계정 DB로 | 로직 | 계정·동기화 › 저장소: SharedPreferences 폴백(웹) | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/account_sync/sync_requests_test.dart`

- 기능: 동기화: 요청, 실패, 충돌
- 옮기기 전: `test/sync_backup_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 89 | 동기화: 실제 요청, 실패는 실패로, 충돌은 진짜 충돌일 때만 서버에 연결 못 하면 실패를 알리고 아무것도 바꾸지 않음 | 로직 | 계정·동기화 › 동기화: 요청, 실패, 충돌 | 뼈대:690 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 102 | 동기화: 실제 요청, 실패는 실패로, 충돌은 진짜 충돌일 때만 서버가 비었으면: 내려받기는 실패(없음), 올리면 판 1과 지문을 남김 | 로직 | 계정·동기화 › 동기화: 요청, 실패, 충돌 | 뼈대:690 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 120 | 동기화: 실제 요청, 실패는 실패로, 충돌은 진짜 충돌일 때만 같은 판이면 내려받아도 그대로, 창 없음 | 로직 | 계정·동기화 › 동기화: 요청, 실패, 충돌 | 뼈대:690 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 129 | 동기화: 실제 요청, 실패는 실패로, 충돌은 진짜 충돌일 때만 다른 기기만 바꿨으면 충돌 없이 서버 것으로 | 로직 | 계정·동기화 › 동기화: 요청, 실패, 충돌 | 뼈대:690 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 143 | 동기화: 실제 요청, 실패는 실패로, 충돌은 진짜 충돌일 때만 이 기기만 바꿨으면 올리기는 바로, 내려받기는 새 것 없음 | 로직 | 계정·동기화 › 동기화: 요청, 실패, 충돌 | 뼈대:690 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 156 | 동기화: 실제 요청, 실패는 실패로, 충돌은 진짜 충돌일 때만 양쪽이 다 바뀌면 충돌 → 서버 것 쓰기 / 이 기기 것 쓰기 | 로직 | 계정·동기화 › 동기화: 요청, 실패, 충돌 | 뼈대:690 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 184 | 동기화: 실제 요청, 실패는 실패로, 충돌은 진짜 충돌일 때만 화면: 충돌 아닐 때는 창 없이 한 줄, 충돌이면 창에서 고름 | 로직 | 계정·동기화 › 동기화: 요청, 실패, 충돌 | 뼈대:690 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/analysis/graph_recent_30_days_test.dart`

- 기능: 분석 그래프: '최근 30일 활동'
- 옮기기 전: `test/audit_stage6_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 10 | 그래프 '최근 30일 활동'(결정 9: 30일 공부 시간으로 색 진하기) 노드 시간은 아래 노드 기록까지 더하고, 30일 밖은 뺌 | 로직 | 분석 › 분석 그래프: '최근 30일 활동' | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 30 | 그래프 '최근 30일 활동'(결정 9: 30일 공부 시간으로 색 진하기) 칩을 고르면 가장 많이 한 노드가 가장 진하고, 상세에 30일 시간 | 로직 | 분석 › 분석 그래프: '최근 30일 활동' | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/analysis/graph_view_canvas_fills_test.dart`

- 기능: 분석 그래프 뷰: 배치
- 옮기기 전: `test/stage_d_charts_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): spec/issues_1208.md 단계 D: 대시보드·분석 공용 주간 시간 그래프, 그래프 뷰 배치

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 17 | D-2 그래프 뷰 834×1194: 캔버스가 남은 화면을 다 쓰고 점이 고르게 퍼진다 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: D-2 그래프 뷰 1280×900: 캔버스가 남은 화면을 다 쓰고 점이 고르게 퍼진다) | 그리기 | 분석 › 분석 그래프 뷰: 배치 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 2 |

## `test/logic/common/app_bar_actions_test.dart`

- 기능: 앱 바 오른쪽 버튼
- 옮기기 전: `test/notification_inbox_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 알림함·앱 바 도움말/알림·∞ 보기 처리할 것 개수 (2026-12-07 지시)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 45 | 앱 바 오른쪽: 도움말 · 알림 · 프로필 · 전체 메뉴, 본문 위 떠 있는 ?는 없음 | 로직 | 공통 › 앱 바 오른쪽 버튼 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/common/coachmark_first_visit_test.dart`

- 기능: 처음 사용 안내와 ? 도움말
- 옮기기 전: `test/coachmark_o_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 O-9: ∞ 보기 처음 사용 안내(코치마크)와 ? 도움말

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 66 | 처음 들어오면 안내, 끝까지 보면 다시 안 뜸(저장), ? → 다시 보기로 다시 뜸 | 로직 | 공통 › 처음 사용 안내와 ? 도움말 | decisions.md:110, CLAUDE.md:13 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 103 | 건너뛰면 저장되고 다시 열어도 안 뜸, 데이터 초기화하면 다시 뜸 | 로직 | 공통 › 처음 사용 안내와 ? 도움말 | decisions.md:110, CLAUDE.md:13 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 124 | 미리보기(나에게 맞추기 둘러보기) 안에서는 안 뜸 | 로직 | 공통 › 처음 사용 안내와 ? 도움말 | decisions.md:110, CLAUDE.md:13 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 134 | 데이터가 없어도: 없는 대상은 건너뛰고 오류 없음 | 로직 | 공통 › 처음 사용 안내와 ? 도움말 | decisions.md:110, CLAUDE.md:13 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/common/date_time_picker_test.dart`

- 기능: 일시 고르기 창
- 옮기기 전: `test/date_time_picker_x_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 X: 앱 전용 일시 고르기 창(주 시작 요일, 빨간 날, 다음 날 새벽 시각)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 54 | 달력은 설정의 주 시작 요일부터 | 로직 | 공통 › 일시 고르기 창 | decisions.md:51, 뼈대:684, 뼈대:540 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 72 | 빨간 날: 일요일·공휴일은 빨강, 평일은 아님 | 로직 | 공통 › 일시 고르기 창 | decisions.md:51, 뼈대:684, 뼈대:540 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 97 | 하루 시작(04:00) 뒤 자정을 넘긴 01시는 다음 날짜로 | 로직 | 공통 › 일시 고르기 창 | decisions.md:51, 뼈대:684, 뼈대:540 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/common/full_menu_rows_fold_test.dart`

- 기능: 전체 메뉴: 줄 모양, 접고 펴기
- 옮기기 전: `test/drawer_q_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 Q: ☰ 전체 메뉴의 줄 모양을 좌측 내비와 같게(같은 줄 위젯)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 82 | 320 배율 1.0: 전체 메뉴는 같은 줄 위젯, 펼치기 표시로 하위 항목을 접고 편다 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 600 배율 1.3: 전체 메뉴는 같은 줄 위젯, 펼치기 표시로 하위 항목을 접고 편다) | 로직 | 공통 › 전체 메뉴: 줄 모양, 접고 펴기 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 4 |

## `test/logic/common/full_menu_selection_test.dart`

- 기능: 전체 메뉴: 지금 화면 선택 표시
- 옮기기 전: `test/audit_stage6_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사(spec/audit_gemini_1207.md) 6단계: CLAUDE.md 규칙 위반(하드코딩 등) 재현 테스트

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 15 | 전체 메뉴의 하위 항목: 지금 화면은 프라임 배경 + 흰 글자 | 그리기 | 공통 › 전체 메뉴: 지금 화면 선택 표시 | CLAUDE.md:50 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/common/inbox_badge_test.dart`

- 기능: 알림 배지 숫자
- 옮기기 전: `test/notification_inbox_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 알림함·앱 바 도움말/알림·∞ 보기 처리할 것 개수 (2026-12-07 지시)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 51 | 배지 숫자: 100 이상은 99+ | 로직 | 공통 › 알림 배지 숫자 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 57 | 배지: 알림함 개수, 설정 스위치를 따라 바뀜 | 로직 | 공통 › 알림 배지 숫자 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/common/inbox_review_time_test.dart`

- 기능: 알림함: 복습 알림은 정한 시각부터
- 옮기기 전: `test/am2_reviews_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AM2: 복습 세 종류(간격 / 일일 / 주간). 일일 목록·체크, 주간 요일·목록, 주간 놓침 → 안 함, 미루기 가능 범위, 설정, 알림함.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 36 | 알림함: 정한 시각부터, 복습 알림을 끄면 없음 | 로직 | 공통 › 알림함: 복습 알림은 정한 시각부터 | 뼈대:623, 뼈대:625, 뼈대:631, 뼈대:606, decisions.md:106, decisions.md:107 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/common/inbox_sections_actions_test.dart`

- 기능: 알림함: 구역·순서, 처리
- 옮기기 전: `test/notification_inbox_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 알림함·앱 바 도움말/알림·∞ 보기 처리할 것 개수 (2026-12-07 지시)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 53 | 알림함: 구역·순서(사유 필요 먼저), 끈 구역은 숨김 | 둘 다 | 공통 › 알림함: 구역·순서, 처리 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 72 | 알림함: 확인 필요 했음 → 사라짐, 못 했음 → 플래너 사유 입력 | 로직 | 공통 › 알림함: 구역·순서, 처리 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 98 | 알림함: 사유 필요는 창 없이 바로 플래너 사유 입력 | 로직 | 공통 › 알림함: 구역·순서, 처리 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 111 | 알림함: 복습 완료·미루기, 루틴 체크 → 사라짐(리마인더와 같은 결과) | 로직 | 공통 › 알림함: 구역·순서, 처리 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 158 | 다 처리하면 "알림이 없어요." 배지도 없음 | 로직 | 공통 › 알림함: 구역·순서, 처리 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/common/input_frame_inset_and_word_wrap_test.dart`

- 기능: 입력 화면 공통 틀: 버튼 고정, 줄바꿈
- 옮기기 전: `test/reminder_input_u_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 U: 리마인더 추가 화면(투두·루틴·복습)과 입력 화면 공통 틀

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 18 | 공통 틀 아래 제스처 바(인셋)는 피한다 | 그리기 | 공통 › 입력 화면 공통 틀: 버튼 고정, 줄바꿈 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 30 | 공통 틀 어절 단위 줄바꿈: 어절 안 글자 사이에만 줄바꿈 금지 문자 | 로직 | 공통 › 입력 화면 공통 틀: 버튼 고정, 줄바꿈 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/common/input_screen_host_test.dart`

- 기능: 입력 화면: 연 곳으로 돌아감, 나가기 확인
- 옮기기 전: `test/input_host_y_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 Y: 입력 화면은 연 탭 안에 끼지 않는다(앱 바 제목 = 입력 이름, 하위 탭 줄 숨김), 저장·나가기면 연 곳으로, 내비로 나가면 손댄 내용만 확인.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 40 | 영역 관리에서 연 계획 입력: 제목은 앱 바에 한 번, 하위 탭 줄 숨김 | 로직 | 공통 › 입력 화면: 연 곳으로 돌아감, 나가기 확인 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 55 | 저장하면 연 곳(영역 관리)으로 | 로직 | 공통 › 입력 화면: 연 곳으로 돌아감, 나가기 확인 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 68 | 대시보드에서 연 계획 입력은 나가면 대시보드로 | 로직 | 공통 › 입력 화면: 연 곳으로 돌아감, 나가기 확인 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 82 | 손대지 않았으면 내비로 바로 나가고, 입력은 남지 않는다 | 로직 | 공통 › 입력 화면: 연 곳으로 돌아감, 나가기 확인 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 94 | 입력한 뒤 내비로 나가면 확인: 계속 작성은 그대로, 나가기는 버리고 이동 | 로직 | 공통 › 입력 화면: 연 곳으로 돌아감, 나가기 확인 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 120 | 앱 바 알림·뒤로가기도 같은 확인 | 로직 | 공통 › 입력 화면: 연 곳으로 돌아감, 나가기 확인 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 139 | 넓은 창의 좌측 내비도 같은 확인 | 로직 | 공통 › 입력 화면: 연 곳으로 돌아감, 나가기 확인 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 152 | 리마인더 투두 추가도 같은 틀: 앱 바 제목, 저장 뒤 리마인더 | 로직 | 공통 › 입력 화면: 연 곳으로 돌아감, 나가기 확인 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/common/main_pages_switch_test.dart`

- 기능: 앱 띄우기와 메인 페이지 전환
- 옮기기 전: `test/widget_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 11 | 대시보드 렌더링 및 5대 메인 페이지 전환 검증 (태블릿 레이아웃) | 로직 | 공통 › 앱 띄우기와 메인 페이지 전환 | 근거 못 찾음 | 있음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/common/mini_tab_and_rail_selection_test.dart`

- 기능: 내비게이션 선택 표시
- 옮기기 전: `test/nav_and_wrap_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 83 | 미니 탭: 캡슐, 아이콘 옆 이름 한 줄, 선택 표시 통일, 제안한 아이콘 | 그리기 | 공통 › 내비게이션 선택 표시 | CLAUDE.md:50, CLAUDE.md:51, decisions.md:39, CLAUDE.md:46 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 190 | 좌측 레일·서랍: 선택 행은 프라임 배경 + 흰 글자, 알약 없음 | 그리기 | 공통 › 내비게이션 선택 표시 | CLAUDE.md:50, CLAUDE.md:51, decisions.md:39, CLAUDE.md:46 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/common/no_shadow_test.dart`

- 기능: 그림자 없음
- 옮기기 전: `test/bh_no_shadow_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b BH: 회색 그림자 없애기. 상자 선 밖으로 번지는 그림자(Material elevation, BoxDecoration.boxShadow)가 화면에 없어야 한다. 남기는 것: 시험 화면 지금 과목 점 둘레 번짐, 포모도로 원판 아우라(이 테스트는 그 화면을 보지 않는다).

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 56 | 테마: 떠 있는 버튼·대화상자·메뉴·시트·스낵바·카드 그림자 0 | 로직 | 공통 › 그림자 없음 | CLAUDE.md:17, decisions.md:35, decisions.md:37 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 88 | 전체 메뉴 서랍: 그림자 없음, 뒤 어두운 막은 그대로 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 전체 메뉴 서랍: 그림자 없음, 뒤 어두운 막은 그대로 (1280 s=1.3)) | 그리기 | 공통 › 그림자 없음 | CLAUDE.md:17, decisions.md:35, decisions.md:37 | 없음 | 있음 | 없음 | 있음 | 통과 8 |
| 99 | ∞ 보기: 노란 점 번짐·고른 칸 고리 그림자 없음, 고리는 테두리 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: ∞ 보기: 노란 점 번짐·고른 칸 고리 그림자 없음, 고리는 테두리 (1280 s=1.3)) | 그리기 | 공통 › 그림자 없음 | CLAUDE.md:17, decisions.md:35, decisions.md:37 | 없음 | 있음 | 없음 | 있음 | 통과 8 |
| 127 | 연·월 작은 창: elevation 0 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 연·월 작은 창: elevation 0 (1280 s=1.3)) | 그리기 | 공통 › 그림자 없음 | CLAUDE.md:17, decisions.md:35, decisions.md:37 | 없음 | 있음 | 없음 | 있음 | 통과 8 |
| 142 | 대화상자·아래 시트·고르기 메뉴·스낵바: 그림자 없음 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 대화상자·아래 시트·고르기 메뉴·스낵바: 그림자 없음 (1280 s=1.3)) | 그리기 | 공통 › 그림자 없음 | CLAUDE.md:17, decisions.md:35, decisions.md:37 | 있음 | 있음 | 없음 | 있음 | 통과 8 |
| 183 | 처음 사용 안내 말풍선: elevation 0 | 그리기 | 공통 › 그림자 없음 | CLAUDE.md:17, decisions.md:35, decisions.md:37 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/common/number_field_test.dart`

- 기능: 숫자 입력칸
- 옮기기 전: `test/number_field_be_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b BE: 숫자 휠 대신 숫자 입력칸(−/+ 없음). 평소에는 값만, 누르면 지금 값이 든 숫자 키보드 입력. 0~999, 칸마다 최소·최대 밖 값은 저장할 때 되돌린다. 영역 관리 타이머 창·루틴 수량 시트.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 34 | 영역 관리 타이머 창: 숫자 입력칸, 휠·−/+ 없음, 범위 밖은 저장 때 최소·최대로 | 로직 | 공통 › 숫자 입력칸 | decisions.md:44, decisions.md:45, decisions.md:47 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 75 | 루틴 수량 시트: 숫자 입력칸으로 고쳐 저장, 휠·−/+ 없음 | 로직 | 공통 › 숫자 입력칸 | decisions.md:44, decisions.md:45, decisions.md:47 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 106 | 입력칸은 0~999, 999 넘게 적으면 999, 비우면 원래 값 | 로직 | 공통 › 숫자 입력칸 | decisions.md:44, decisions.md:45, decisions.md:47 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/common/prime_color_single_source_test.dart`

- 기능: 프라임 컬러: 한 곳에서 정의
- 옮기기 전: `test/nav_and_wrap_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 6 | 프라임 컬러는 한 곳(AppColors.primaryColor)에서 라이트·다크 공통 | 로직 | 공통 › 프라임 컬러: 한 곳에서 정의 | CLAUDE.md:50, CLAUDE.md:51, decisions.md:39, CLAUDE.md:46 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/common/selection_style_test.dart`

- 기능: 고르기 표시: 드롭다운·칩·메뉴·시트
- 옮기기 전: `test/selection_style_aj_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AJ: 앱 전체 고르기 표시는 프라임 바탕 + 흰 글자 하나. 대표로 드롭다운(계획 입력 영역·노드), 메뉴(기록 정렬), 고르기 시트(목표 그래프 영역), 칩(계획 종류), 노드 고르기 칩에서 고른 것만 그 모양이고 체크·굵은 글씨가 없는지 본다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 43 | 드롭다운: 펼친 목록의 고른 항목만 프라임 + 흰 글자, 체크·굵기 차이 없음 | 둘 다 | 공통 › 고르기 표시: 드롭다운·칩·메뉴·시트 | 근거 못 찾음 | 있음 | 있음 | 있음 | 있음 | 통과 1 |
| 72 | 칩: 고른 칩만 흰 글자, 체크 표시 없음(테마 한 곳) | 그리기 | 공통 › 고르기 표시: 드롭다운·칩·메뉴·시트 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 101 | 메뉴: 기록 정렬 펼친 목록도 같은 모양 | 그리기 | 공통 › 고르기 표시: 드롭다운·칩·메뉴·시트 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 114 | 고르기 시트: 지금 영역만 프라임 + 흰 글자, 체크 없음 | 둘 다 | 공통 › 고르기 표시: 드롭다운·칩·메뉴·시트 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/common/sheet_save_buttons_fixed_test.dart`

- 기능: 시트: 버튼은 고정
- 옮기기 전: `test/audit_stage6_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 24 | 시트 버튼은 고정(가로 폰 780×360, 글자 1.3배) 보기 만들기 저장 | 그리기 | 공통 › 시트: 버튼은 고정 | CLAUDE.md:53 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 36 | 시트 버튼은 고정(가로 폰 780×360, 글자 1.3배) 기록 고치기 저장 | 그리기 | 공통 › 시트: 버튼은 고정 | CLAUDE.md:53 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/common/side_nav_landscape_width_and_sub_selection_test.dart`

- 기능: 왼쪽 서랍·레일: 폭, 하위 메뉴 선택
- 옮기기 전: `test/side_nav_fit_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 가로 폰(heightCompact) 왼쪽 서랍: 가장 긴 줄 + 스페이스 한 칸만큼만 (2026-12-07 지시)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 116 | 가로 폰 844x390 s=1.0: 이름은 안 잘리고, 가장 긴 줄 뒤 여백이 스페이스 한 칸 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 가로 폰 740x360 s=1.3: 이름은 안 잘리고, 가장 긴 줄 뒤 여백이 스페이스 한 칸) | 그리기 | 공통 › 왼쪽 서랍·레일: 폭, 하위 메뉴 선택 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 4 |
| 155 | 하위 메뉴 선택: 글자 둘레(±6)만 칠하고 들여쓰기 빈자리는 안 칠함, 줄 전체를 눌러도 감 | 둘 다 | 공통 › 왼쪽 서랍·레일: 폭, 하위 메뉴 선택 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/common/text_input_composing_test.dart`

- 기능: 입력칸: 한글 조합 중 밑줄 없음, 모든 입력칸은 AppTextEditingController
- 옮기기 전: `test/app_text_controller_af_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AF: 한글 조합 중 밑줄 없음. 모든 입력칸은 AppTextEditingController.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 34 | 조합 중인 구간이 있어도 밑줄 없이 그린다(글자는 그대로) | 로직 | 공통 › 입력칸: 한글 조합 중 밑줄 없음, 모든 입력칸은 AppTextEditingController | CLAUDE.md:49, decisions.md:42 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 62 | 입력칸에 그려진 글자에도 밑줄 없음 | 로직 | 공통 › 입력칸: 한글 조합 중 밑줄 없음, 모든 입력칸은 AppTextEditingController | CLAUDE.md:49, decisions.md:42 | 없음 | 없음 | 있음 | 있음 | 통과 1 |
| 84 | lib의 입력칸은 모두 AppTextEditingController를 쓴다 | 로직 | 공통 › 입력칸: 한글 조합 중 밑줄 없음, 모든 입력칸은 AppTextEditingController | CLAUDE.md:49, decisions.md:42 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/common/theme_has_dot_colors_test.dart`

- 기능: 측정 중 점·∞ 노란 점 색: 테마 색
- 옮기기 전: `test/av_fixes_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 9 | 측정 중 점·∞ 기준 점 색은 테마에 있고 다크 값이 따로 있다 | 로직 | 공통 › 측정 중 점·∞ 노란 점 색: 테마 색 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/common/time_range_input_test.dart`

- 기능: 시간 범위 입력: 시작·끝 일시
- 옮기기 전: `test/datetime_unify_t_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 T-3·T-5: 시간 범위 입력은 시작·끝 일시. 끝 날짜를 다음 날로 넣어 저장한다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 30 | 기록 고치기: 끝 날짜를 다음 날로 넣어 저장 | 로직 | 공통 › 시간 범위 입력: 시작·끝 일시 | CLAUDE.md:64, CLAUDE.md:67, 뼈대:683 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 61 | 기록 고치기: 끝이 시작보다 이르거나 미래면 칸 아래 한 줄, 저장 막힘 | 로직 | 공통 › 시간 범위 입력: 시작·끝 일시 | CLAUDE.md:64, CLAUDE.md:67, 뼈대:683 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 93 | 플래너 기록 입력: 하루 시작 시각을 넘는 기록을 넣고 두 날에 나뉨 | 로직 | 공통 › 시간 범위 입력: 시작·끝 일시 | CLAUDE.md:64, CLAUDE.md:67, 뼈대:683 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/common/time_wheel_look_test.dart`

- 기능: 시각 휠: 모양과 만질 때 동작
- 옮기기 전: `test/bi_time_wheel_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b BI: 시각 휠은 평소에 값만 보이고 위아래 줄은 비어 있다. 세 칸 중 하나를 만지면 세 칸 모두 앞뒤 값이 흐리게 보이고, 도는 것은 만진 칸뿐이다. 손을 떼고 멈추면 다시 사라진다. 고른 값 뒤 둥근 바탕 상자는 없다. 높이는 세 줄(예전 96보다 낮게)이고 만지기 전후로 바뀌지 않는다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 59 | 높이는 세 줄이고 예전(96)보다 낮다 | 로직 | 공통 › 시각 휠: 모양과 만질 때 동작 | decisions.md:49, decisions.md:50 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 64 | 평소에는 값만, 만지면 세 칸 모두 앞뒤 값, 도는 것은 만진 칸뿐, 멈추면 숨김 | 로직 | 공통 › 시각 휠: 모양과 만질 때 동작 | decisions.md:49, decisions.md:50 | 있음 | 있음 | 있음 | 있음 | 통과 1 |
| 103 | 고른 값 뒤 둥근 바탕 상자 없음 | 그리기 | 공통 › 시각 휠: 모양과 만질 때 동작 | decisions.md:49, decisions.md:50 | 없음 | 없음 | 없음 | 있음 | 통과 1 |
| 118 | 설정 하루 시작 시각: 320 × 1.0 높이 고정 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 설정 하루 시작 시각: 1280 × 1.3 높이 고정) | 둘 다 | 공통 › 시각 휠: 모양과 만질 때 동작 | decisions.md:49, decisions.md:50 | 없음 | 있음 | 있음 | 있음 | 통과 8 |

## `test/logic/common/truncated_text_reveal_test.dart`

- 기능: 잘린 글자 전체 보기
- 옮기기 전: `test/nav_and_wrap_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 프라임 컬러·내비 선택 표시 통일·잘린 글자 전체 보기 검사 (2026-12-06 지시)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 48 | 잘린 글자 전체 보기 길게 누르면 전체 글자, 떼면 잠시 뒤 닫힘 | 로직 | 공통 › 잘린 글자 전체 보기 | CLAUDE.md:50, CLAUDE.md:51, decisions.md:39, CLAUDE.md:46 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 64 | 잘린 글자 전체 보기 앱이 창 안의 틀에서 옮겨지고 줄어도 말풍선은 누른 자리 바로 위 | 로직 | 공통 › 잘린 글자 전체 보기 | CLAUDE.md:50, CLAUDE.md:51, decisions.md:39, CLAUDE.md:46 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 118 | 잘린 글자 전체 보기 잘리지 않은 글자는 말풍선 없음 | 로직 | 공통 › 잘린 글자 전체 보기 | CLAUDE.md:50, CLAUDE.md:51, decisions.md:39, CLAUDE.md:46 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 127 | 잘린 글자 전체 보기 짧게 누르면 버튼은 그대로 동작하고 말풍선 없음 | 로직 | 공통 › 잘린 글자 전체 보기 | CLAUDE.md:50, CLAUDE.md:51, decisions.md:39, CLAUDE.md:46 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 135 | 잘린 글자 전체 보기 마우스를 올려 두면 전체 글자, 벗어나면 닫힘 | 로직 | 공통 › 잘린 글자 전체 보기 | CLAUDE.md:50, CLAUDE.md:51, decisions.md:39, CLAUDE.md:46 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/dashboard/reminder_card_remaining_test.dart`

- 기능: '오늘 남은 것'은 대시보드 리마인더 카드에
- 옮기기 전: `test/cleanup_j_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 J-1·J-2: 목표 그래프 아래 안내 문장 없음·2층 경로 표시, '오늘 남은 것'은 리마인더가 아니라 대시보드 리마인더 카드에.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 16 | J-2 대시보드 리마인더 카드: 오늘 남은 것 = 루틴·복습·투두 남은 수 | 로직 | 대시보드 › '오늘 남은 것'은 대시보드 리마인더 카드에 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/dashboard/today_study_graphs_test.dart`

- 기능: '오늘 공부 시간' 그래프 세 가지
- 옮기기 전: `test/today_study_graphs_an_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AN: 대시보드 '오늘 공부 시간' 그래프 세 가지(막대·도넛·시간 축). 배치, 영역 → 하위 → 위로, 빈 상태, 4가지 폭 × 글자 배율 1.3.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 64 | 칸 계산: 영역 단계, 하위 단계(부모 직접 시간은 부모 이름 칸) | 로직 | 대시보드 › '오늘 공부 시간' 그래프 세 가지 | decisions.md:78 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 89 | 세 위젯 배치, 영역 → 하위 → 위로 | 로직 | 대시보드 › '오늘 공부 시간' 그래프 세 가지 | decisions.md:78 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 125 | 그래프 면을 누르면 트래커 기록의 오늘 목록으로 | 로직 | 대시보드 › '오늘 공부 시간' 그래프 세 가지 | decisions.md:78 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 134 | 빈 상태: 0분과 빈 그래프, 칩 없음 | 로직 | 대시보드 › '오늘 공부 시간' 그래프 세 가지 | decisions.md:78 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 159 | 폭 320.0 · 글자 1.3: 넘침 없음, 1×1 안에 그래프 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 폭 1280.0 · 글자 1.3: 넘침 없음, 1×1 안에 그래프) | 그리기 | 대시보드 › '오늘 공부 시간' 그래프 세 가지 | decisions.md:78 | 없음 | 있음 | 없음 | 있음 | 통과 4 |

## `test/logic/dashboard/today_study_levels_test.dart`

- 기능: '오늘 공부 시간' 위젯: 계층별 목록
- 옮기기 전: `test/dashboard_study_levels_r_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 R: 대시보드 '오늘 공부 시간' 위젯의 계층별 목록

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 51 | 오늘 기록이 있는 노드만, 처음은 영역만 펼침, 상위 시간 = 하위 합 | 로직 | 대시보드 › '오늘 공부 시간' 위젯: 계층별 목록 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 83 | 펼쳐서 측정 중인 노드까지: 측정 중 표시, 시간이 실시간으로 늘어남 | 로직 | 대시보드 › '오늘 공부 시간' 위젯: 계층별 목록 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 112 | 만료된 노드라도 오늘 기록이 있으면 보인다 | 로직 | 대시보드 › '오늘 공부 시간' 위젯: 계층별 목록 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 139 | 320×640 배율 1.3: 목록이 길어도 위젯 크기는 그대로, 목록만 스크롤 … (같은 선언이 이름만 바꿔 5번 돈다. 마지막: 844×390 배율 1.3: 목록이 길어도 위젯 크기는 그대로, 목록만 스크롤) | 둘 다 | 대시보드 › '오늘 공부 시간' 위젯: 계층별 목록 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 5 |

## `test/logic/dashboard/today_study_overlap_test.dart`

- 기능: '오늘 공부 시간': 겹치는 기록, 일주일 기록 범례
- 옮기기 전: `test/study_time_union_aa_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 AA: 대시보드 '오늘 공부 시간'은 겹치는 기록을 한 번만 세고, '일주일 기록' 범례는 좁으면 항목 사이에서 줄을 나눠 모두 보인다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 18 | 겹치는 기록 둘: 오늘 공부 시간은 겹친 시간을 한 번만 | 로직 | 대시보드 › '오늘 공부 시간': 겹치는 기록, 일주일 기록 범례 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 51 | 320 배율 1.0: 일주일 기록 범례 항목이 모두 보인다 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 600 배율 1.3: 일주일 기록 범례 항목이 모두 보인다) | 둘 다 | 대시보드 › '오늘 공부 시간': 겹치는 기록, 일주일 기록 범례 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 4 |

## `test/logic/dashboard/week_record_baseline_test.dart`

- 기능: 일주일 기록: 고른 날은 기준선에 표시
- 옮기기 전: `test/bf_week_widget_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b BF: 대시보드 일주일 기록 — 고른 날은 회색 사각형 대신 기준선의 그 날 폭만 프라임 색, '누르면 분석으로' 삭제. 분석 '날짜별 시간'도 같은 모양(2026-12-10).

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 36 | 폭 320.0 배율 1.0: 대시보드 일주일 기록은 기준선 표시, 아래 안내 글자 없음 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 폭 1280.0 배율 1.3: 대시보드 일주일 기록은 기준선 표시, 아래 안내 글자 없음) | 그리기 | 대시보드 › 일주일 기록: 고른 날은 기준선에 표시 | decisions.md:79 | 없음 | 있음 | 없음 | 있음 | 통과 8 |

## `test/logic/dashboard/week_time_graph_legend_and_analysis_test.dart`

- 기능: 주간 시간 그래프: 범례 항목, 분석 날짜별 시간도 같은 그래프
- 옮기기 전: `test/stage_d_charts_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): spec/issues_1208.md 단계 D: 대시보드·분석 공용 주간 시간 그래프, 그래프 뷰 배치

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 26 | D-1 주간 시간 그래프 범례 항목: 색·영역 이름·그날 합계·비율(전체는 100%) | 로직 | 대시보드 › 주간 시간 그래프: 범례 항목, 분석 날짜별 시간도 같은 그래프 | 근거 못 찾음 | 없음 | 없음 | 없음 | 있음 | 통과 1 |
| 47 | D-1 주간 시간 그래프 분석 날짜별 시간도 같은 그래프 | 로직 | 대시보드 › 주간 시간 그래프: 범례 항목, 분석 날짜별 시간도 같은 그래프 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/dashboard/week_time_graph_test.dart`

- 기능: 주간 시간 그래프(대시보드·분석 공용)
- 옮기기 전: `test/stage_d_charts_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): spec/issues_1208.md 단계 D: 대시보드·분석 공용 주간 시간 그래프, 그래프 뷰 배치

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 25 | D-1 주간 시간 그래프 대시보드 일주일 기록: 공용 그래프, 범례 기본은 오늘, 요일을 누르면 그날 | 로직 | 대시보드 › 주간 시간 그래프(대시보드·분석 공용) | 근거 못 찾음 | 있음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/dashboard/widget_catalog_test.dart`

- 기능: 대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태
- 옮기기 전: `test/dashboard_widgets_s_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 S: 대시보드 위젯 카탈로그(투두·내 영역·분석 위젯, 기간·비교, 빈 상태 안내)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 55 | 설정의 배치되지 않은 위젯에 새 위젯이 분류대로 나오고 넣으면 배치된다 | 로직 | 대시보드 › 대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 89 | 일주일 기록은 분석 소속, 누르면 분석으로 | 로직 | 대시보드 › 대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 98 | 오늘의 투두: 오늘 할 투두를 보이고 위젯 안에서 체크, 누르면 리마인더 투두 | 로직 | 대시보드 › 대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 123 | 오늘의 투두: 기한이 오늘에 걸친 것은 한 뒤에도 남고, 미래 기한은 안 보임 | 로직 | 대시보드 › 대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 154 | 내 영역: 만료 안 된 영역마다 이번 주 시간·오늘 계획 수 | 로직 | 대시보드 › 대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 187 | 내 영역: 줄을 누르면 영역 관리의 그 영역 그래프 | 로직 | 대시보드 › 대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 210 | 내 영역: [영역 추가]는 구조 편집의 새 영역 칸을 열고 바로 적는다 | 로직 | 대시보드 › 대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 234 | 내 영역: [계획 추가]는 노드 고르기를 열고, 고르면 그 노드로 계획 입력 | 로직 | 대시보드 › 대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 255 | 분석 위젯: 분석과 같은 계산, 기간을 바꾸면 따라 바뀐다 | 로직 | 대시보드 › 대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 287 | 비교 대상: 지난 기간 대비를 고르면 차이 줄이 나온다 | 로직 | 대시보드 › 대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 308 | 설정에서 기간·비교 칩을 고른다 | 로직 | 대시보드 › 대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 320 | 빈 상태: 한 줄 안내만, 위젯을 누르면 그 화면으로 | 로직 | 대시보드 › 대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/dashboard/widget_settings_drag_test.dart`

- 기능: 대시보드 설정: 손잡이로 순서 바꾸기, 끌어내려 빼기
- 옮기기 전: `test/av_fixes_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AV: AL 점검에서 나온 바로 고칠 것 — 대시보드 설정 왼쪽 손잡이· 끌어내려 빼기, 계획/기록 칸 선택 표시, 상수 색을 테마로, 4/8 하위 입력칸 포커스 유지.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 46 | 대시보드 설정 기본 끌기 손잡이 없이 왼쪽 손잡이 하나, 손잡이로 순서 바꾸기 | 둘 다 | 대시보드 › 대시보드 설정: 손잡이로 순서 바꾸기, 끌어내려 빼기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 66 | 대시보드 설정 배치된 위젯을 목록 아래(배치되지 않은 구역)로 끌어내려 놓으면 빠진다 | 로직 | 대시보드 › 대시보드 설정: 손잡이로 순서 바꾸기, 끌어내려 빼기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 78 | 대시보드 설정 목록 안에서 놓으면 빠지지 않는다 | 로직 | 대시보드 › 대시보드 설정: 손잡이로 순서 바꾸기, 끌어내려 빼기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/dashboard/widget_tap_targets_test.dart`

- 기능: '오늘 공부 시간'·'확인 필요'를 누르면 가는 곳
- 옮기기 전: `test/dashboard_tap_au_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AU: '오늘 공부 시간'은 트래커 기록의 오늘(하루 시작 시각 기준) 목록으로, '확인 필요'는 확인 필요 목록(특이사항 목록)으로 바로 간다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 35 | 오늘 공부 시간 → 트래커 기록, 오늘 묶음이 맨 위 | 둘 다 | 대시보드 › '오늘 공부 시간'·'확인 필요'를 누르면 가는 곳 | decisions.md:76 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 85 | 하루 시작 시각 앞의 새벽 기록은 전날 묶음 | 로직 | 대시보드 › '오늘 공부 시간'·'확인 필요'를 누르면 가는 곳 | decisions.md:76 | 있음 | 있음 | 있음 | 있음 | 통과 1 |
| 115 | 확인 필요 → 확인 필요 목록(특이사항 목록의 처리할 것) | 로직 | 대시보드 › '오늘 공부 시간'·'확인 필요'를 누르면 가는 곳 | decisions.md:76 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/data/migration_v18_v19_account_test.dart`

- 기능: 저장 형식 v18 → v19: 계정의 서버 판·지문
- 옮기기 전: `test/sync_backup_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 86 | v18 → v19: 계정의 서버 판·지문은 비어 있고 마지막 동기화 때는 남음 | 로직 | 데이터(시드·초기화·저장 형식) › 저장 형식 v18 → v19: 계정의 서버 판·지문 | 뼈대:690 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/data/migration_v3_v4_measure_test.dart`

- 기능: 저장 형식 v3 → v4: 기록·대상·측정 중
- 옮기기 전: `test/hierarchy_timer_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 다계층 타이머 (2026-12-07 지시): 한 번에 노드 하나만 잰다. 중간 노드도 잴 수 있고, 상위 노드 시간은 따로 재지 않고 그 노드와 자손 구간의 합이다. 재는 노드가 바뀌거나 일시정지하면 구간을 닫고 새로 연다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 49 | v3 → v4 마이그레이션 기록: laneId → 같은 id 노드, area만 → 영역 루트, 세션마다 구간 하나 | 로직 | 데이터(시드·초기화·저장 형식) › 저장 형식 v3 → v4: 기록·대상·측정 중 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 65 | v3 → v4 마이그레이션 대상: area+mid → 영역 아래 그 이름 노드, laneId → 그 노드 | 로직 | 데이터(시드·초기화·저장 형식) › 저장 형식 v3 → v4: 기록·대상·측정 중 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 82 | v3 → v4 마이그레이션 측정 중이던 것: 하위 대상은 버리고 지금까지를 구간 하나로 | 로직 | 데이터(시드·초기화·저장 형식) › 저장 형식 v3 → v4: 기록·대상·측정 중 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 121 | v3 → v4 마이그레이션 다시 돌려도 같고, 불러오면 노드 경로로 보임 | 로직 | 데이터(시드·초기화·저장 형식) › 저장 형식 v3 → v4: 기록·대상·측정 중 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 134 | v3 → v4 마이그레이션 트리 계산: 노드 총 시간 = 그 노드와 자손 구간 합 | 로직 | 데이터(시드·초기화·저장 형식) › 저장 형식 v3 → v4: 기록·대상·측정 중 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/data/new_ids_unique_test.dart`

- 기능: 새 id: 연달아 만들어도 겹치지 않음
- 옮기기 전: `test/audit_stage5_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 8 | 새 id 연달아 만든 계획·기록·루틴·투두의 id가 겹치지 않음 | 로직 | 데이터(시드·초기화·저장 형식) › 새 id: 연달아 만들어도 겹치지 않음 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/data/seed_integrity_test.dart`

- 기능: 예시 데이터가 앱 데이터 규칙과 맞는지
- 옮기기 전: `test/unit/seed_integrity_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 예시 데이터(assets/seed/app_state_seed.json)가 앱의 데이터 규칙과 맞는지

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 14 | 모든 끝 노드(하위가 없는 노드)에 줄이 있음 | 로직 | 데이터(시드·초기화·저장 형식) › 예시 데이터가 앱 데이터 규칙과 맞는지 | CLAUDE.md:59 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 26 | 1층 목표 노드는 같은 이름의 트리 노드가 있으면 그 노드를 가리킴 | 로직 | 데이터(시드·초기화·저장 형식) › 예시 데이터가 앱 데이터 규칙과 맞는지 | CLAUDE.md:59 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 39 | 투두 계획은 있는 투두와 줄을 가리킴 | 로직 | 데이터(시드·초기화·저장 형식) › 예시 데이터가 앱 데이터 규칙과 맞는지 | CLAUDE.md:59 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/data/seed_once_and_reset_test.dart`

- 기능: 예시 데이터는 한 번만, 데이터 초기화
- 옮기기 전: `test/seed_and_reset_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 예시 데이터는 프로필 DB를 처음 열 때 한 번만 넣고, 데이터 초기화는 지금 프로필 DB의 앱 데이터를 지운다(계정은 남김, 예시는 다시 안 넣음).

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 64 | SqliteService: 예시 넣기·데이터 지우기 처음 열면 넣고 표시를 남김, 다시는 안 넣음 | 로직 | 데이터(시드·초기화·저장 형식) › 예시 데이터는 한 번만, 데이터 초기화 | CLAUDE.md:59, CLAUDE.md:69, CLAUDE.md:60 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 84 | SqliteService: 예시 넣기·데이터 지우기 이미 앱 상태가 있으면(예전 설치) 안 넣고 표시만 남김 | 로직 | 데이터(시드·초기화·저장 형식) › 예시 데이터는 한 번만, 데이터 초기화 | CLAUDE.md:59, CLAUDE.md:69, CLAUDE.md:60 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 99 | SqliteService: 예시 넣기·데이터 지우기 예시가 비어 있으면(출시) 앱 상태 없이 표시만 | 로직 | 데이터(시드·초기화·저장 형식) › 예시 데이터는 한 번만, 데이터 초기화 | CLAUDE.md:59, CLAUDE.md:69, CLAUDE.md:60 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 110 | SqliteService: 예시 넣기·데이터 지우기 지우면 앱 데이터는 없어지고 표시는 남아 다시 안 넣음 | 로직 | 데이터(시드·초기화·저장 형식) › 예시 데이터는 한 번만, 데이터 초기화 | CLAUDE.md:59, CLAUDE.md:69, CLAUDE.md:60 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 122 | SqliteService: 예시 넣기·데이터 지우기 프로필 DB마다 따로: 게스트에 넣어도 계정 DB는 처음이면 넣음, 지우기도 지금 DB만 | 로직 | 데이터(시드·초기화·저장 형식) › 예시 데이터는 한 번만, 데이터 초기화 | CLAUDE.md:59, CLAUDE.md:69, CLAUDE.md:60 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 139 | 앱: 처음 실행·데이터 초기화 처음 실행하면 시드 파일 데이터가 들어감 | 로직 | 데이터(시드·초기화·저장 형식) › 예시 데이터는 한 번만, 데이터 초기화 | CLAUDE.md:59, CLAUDE.md:69, CLAUDE.md:60 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 148 | 앱: 처음 실행·데이터 초기화 프로필 메뉴 데이터 초기화: 확인 창, 취소하면 그대로, 지우면 빈 앱, 다시 켜도 예시 없음 | 로직 | 데이터(시드·초기화·저장 형식) › 예시 데이터는 한 번만, 데이터 초기화 | CLAUDE.md:59, CLAUDE.md:69, CLAUDE.md:60 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 182 | 앱: 처음 실행·데이터 초기화 로그인 상태에서 초기화해도 계정은 남음 | 로직 | 데이터(시드·초기화·저장 형식) › 예시 데이터는 한 번만, 데이터 초기화 | CLAUDE.md:59, CLAUDE.md:69, CLAUDE.md:60 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/data/texts_from_data_test.dart`

- 기능: 글자·숫자는 데이터에서 계산(지어낸 값 없음)
- 옮기기 전: `test/audit_stage6_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 11 | 글자·숫자는 데이터에서 회고 "지금 기준"은 저장한 조건으로 다시 계산(지어낸 +70분 없음) | 로직 | 데이터(시드·초기화·저장 형식) › 글자·숫자는 데이터에서 계산(지어낸 값 없음) | CLAUDE.md:58, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 28 | 글자·숫자는 데이터에서 다음 주 계획 없는 영역은 계획에서 계산 | 로직 | 데이터(시드·초기화·저장 형식) › 글자·숫자는 데이터에서 계산(지어낸 값 없음) | CLAUDE.md:58, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 51 | 글자·숫자는 데이터에서 간트 범위는 계획과 오늘을 품는 주들 | 로직 | 데이터(시드·초기화·저장 형식) › 글자·숫자는 데이터에서 계산(지어낸 값 없음) | CLAUDE.md:58, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 63 | 글자·숫자는 데이터에서 동기화 줄은 마지막으로 올린 때에서 | 로직 | 데이터(시드·초기화·저장 형식) › 글자·숫자는 데이터에서 계산(지어낸 값 없음) | CLAUDE.md:58, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/onboarding/entry_and_back_test.dart`

- 기능: 나에게 맞추기: 첫 실행과 설정에서 들어올 때
- 옮기기 전: `test/settings_behavior_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 43 | 나에게 맞추기: 첫 실행이면 첫 단계에 이전이 없고 설명 건너뛰기도 없다 | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기: 첫 실행과 설정에서 들어올 때 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 54 | 나에게 맞추기: 설정에서 들어오면 첫 단계 이전으로 설정에 돌아간다 | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기: 첫 실행과 설정에서 들어올 때 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/onboarding/exam_preview_test.dart`

- 기능: 나에게 맞추기 5/8 시험 미리보기
- 옮기기 전: `test/onboarding_exam_preview_bb_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b BB: 나에게 맞추기 5/8 측정 방식의 시험 미리보기는 트래커 시험 화면(ExamTimerView)을 그대로 축소해 보인다. 템플릿이 있으면 과목 칩·시간표 줄이 보이고, 없으면 시험을 고르기 전 빈 화면. 누를 수 없다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 71 | 템플릿 있음: 시험 이름·교시, 과목 칩, 시간표 줄 (320×640 s=1.0) … (같은 선언이 이름만 바꿔 10번 돈다. 마지막: 템플릿 있음: 시험 이름·교시, 과목 칩, 시간표 줄 (844×390 s=1.3)) | 둘 다 | 나에게 맞추기·첫 실행 › 나에게 맞추기 5/8 시험 미리보기 | decisions.md:63 | 없음 | 있음 | 있음 | 있음 | 통과 10 |
| 109 | 템플릿 없음: 시험 고르기 전 빈 화면 (320×640 s=1.0) … (같은 선언이 이름만 바꿔 10번 돈다. 마지막: 템플릿 없음: 시험 고르기 전 빈 화면 (844×390 s=1.3)) | 둘 다 | 나에게 맞추기·첫 실행 › 나에게 맞추기 5/8 시험 미리보기 | decisions.md:63 | 없음 | 있음 | 있음 | 있음 | 통과 10 |
| 124 | 미리보기는 누를 수 없다: 눌러도 시험이 시작되거나 창이 뜨지 않음 | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기 5/8 시험 미리보기 | decisions.md:63 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/onboarding/first_area_step_test.dart`

- 기능: 나에게 맞추기 4/8 첫 영역 만들기
- 옮기기 전: `test/onboarding_area_ag_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AG: 나에게 맞추기 '첫 영역 만들기' — 미리보기 연동, 기존 영역 펼쳐 보기, x로 하위 빼기, 영역 색 자동 배정·고르기, 하위 색 따로/따라가기, 입력칸 자리 고정, 하위 칩 줄 없음.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 87 | 이름을 치는 즉시 미리보기에 영역 줄, 하위는 그 아래(칩 줄 없음) | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기 4/8 첫 영역 만들기 | decisions.md:58, decisions.md:59, decisions.md:60 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 103 | 기존 영역은 흐린 글자로 보이고 펼쳐 하위를 볼 수 있다(고치기 없음) | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기 4/8 첫 영역 만들기 | decisions.md:58, decisions.md:59, decisions.md:60 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 120 | 하위 줄의 x로 그 하위만 빠진다 | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기 4/8 첫 영역 만들기 | decisions.md:58, decisions.md:59, decisions.md:60 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 143 | 고르지 않으면 기존 영역과 겹치지 않는 팔레트 색, 저장된다 | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기 4/8 첫 영역 만들기 | decisions.md:58, decisions.md:59, decisions.md:60 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 160 | 하위 색: 기본은 영역 색을 따르고, 따로 고른 하위는 그대로 | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기 4/8 첫 영역 만들기 | decisions.md:58, decisions.md:59, decisions.md:60 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 194 | 자유 색: HEX로 고르면 그 색, 버튼이 골라진 모양 | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기 4/8 첫 영역 만들기 | decisions.md:58, decisions.md:59, decisions.md:60 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 209 | 하위 0·3개에서 입력칸·버튼 자리 같음(예시 데이터) … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 하위 0·3개에서 입력칸·버튼 자리 같음(빈 데이터)) | 둘 다 | 나에게 맞추기·첫 실행 › 나에게 맞추기 4/8 첫 영역 만들기 | decisions.md:58, decisions.md:59, decisions.md:60 | 애매: 빈 데이터로 도는 쪽만 첫 동작 전에 노드가 없는지 확인함 | 있음 | 애매: 빈 데이터로 도는 쪽만 상태(노드 없음)를 봄 | 있음 | 통과 2 |

## `test/logic/onboarding/first_run_flow_test.dart`

- 기능: 첫 실행: 로그인 → 나에게 맞추기 → 대시보드
- 옮기기 전: `test/first_run_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 첫 실행 흐름(페이지와 연결 '처음 설치했을 때'): 로그인 → 나에게 맞추기 → 대시보드

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 33 | 저장된 것이 없는 첫 실행: 로그인 화면이 먼저 뜬다 | 로직 | 나에게 맞추기·첫 실행 › 첫 실행: 로그인 → 나에게 맞추기 → 대시보드 | 연결:26 | 없음 | 없음 | 있음 | 있음 | 통과 1 |
| 40 | 게스트로 시작하면 나에게 맞추기로 간다 | 로직 | 나에게 맞추기·첫 실행 › 첫 실행: 로그인 → 나에게 맞추기 → 대시보드 | 연결:26 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 48 | 나에게 맞추기를 마치면 다시 가로채지 않는다 | 로직 | 나에게 맞추기·첫 실행 › 첫 실행: 로그인 → 나에게 맞추기 → 대시보드 | 연결:26 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 59 | 이미 쓰던 데이터(마침 표시가 없는 저장본)는 가로채지 않는다 | 로직 | 나에게 맞추기·첫 실행 › 첫 실행: 로그인 → 나에게 맞추기 → 대시보드 | 연결:26 | 없음 | 없음 | 있음 | 있음 | 통과 1 |

## `test/logic/onboarding/measure_step_box_test.dart`

- 기능: 나에게 맞추기 측정 방식: '지금 정하는 것' 상자
- 옮기기 전: `test/az_decisions_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AZ: 12/9 결정 모음. AZ-1 ∞ 보기 고른 날은 프라임 바탕 + 흰 글자(테두리·굵은 글씨 없음), 오늘 원은 그대로. AZ-2 연·월 보기에서 날짜를 누르면 그날 작은 창(계획·기록·날짜 항목 + [일 보기]). AZ-3 날짜 항목 시각 없음(calendar_marks 테스트·마이그레이션 테스트). AZ-6 설정 타이머 '기본 모드': 앱을 켤 때 트래커가 그 방식으로 열림. AZ-7 ∞ 보기 반 칸 모양 이름: 3칸 / 세로 / 대각. AZ-8 나에게 맞추기 측정 방식에는 '지금 정하는 것' 상자가 없다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 38 | AZ-8 측정 방식: 지금 정하는 것 상자 없음, 설명 문장은 있음 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: AZ-8 측정 방식: 지금 정하는 것 상자 없음, 설명 문장은 있음 (1280 s=1.3)) **(따로 확인할 것 참고)** | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기 측정 방식: '지금 정하는 것' 상자 | decisions.md:111 | 없음 | 있음 | 없음 | 있음 | 통과 8 |

## `test/logic/onboarding/pomodoro_cycle_bar_test.dart`

- 기능: 나에게 맞추기 포모도로 단계: 한 사이클 막대
- 옮기기 전: `test/pomodoro_cycle_ah_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AH: 나에게 맞추기 포모도로 단계의 그림은 한 사이클 가로 막대 두 줄(휴식 켬: 집중·휴식 비율, 휴식 끔: 합친 길이 한 칸을 집중 색으로). 원판은 없고, 색은 설정의 포모도로 색 쌍.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 50 | 원판 없음, 두 줄 막대, 입력을 바꾸면 비율이 바뀐다, 색은 색 쌍 | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기 포모도로 단계: 한 사이클 막대 | decisions.md:64 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 83 | 320.0 폭 · 글자 1.3: 넘치지 않음 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 1280.0 폭 · 글자 1.3: 넘치지 않음) | 그리기 | 나에게 맞추기·첫 실행 › 나에게 맞추기 포모도로 단계: 한 사이클 막대 | decisions.md:64 | 없음 | 있음 | 없음 | 있음 | 통과 4 |

## `test/logic/onboarding/steps_and_previews_test.dart`

- 기능: 나에게 맞추기: 단계, 기본값, 미리보기, 둘러보기
- 옮기기 전: `test/onboarding_o_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 O: 나에게 맞추기(예시 노드 자동 주입 없음, 기본값 미리 채움, 단계별 미리보기, 첫 영역 하위 노드, 앱 둘러보기 페이지)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 63 | O-1·O-6: 첫 영역과 적은 하위 노드만 만들고 자동 노드·줄은 없다 | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기: 단계, 기본값, 미리보기, 둘러보기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 100 | O-1: 영역 이름을 비우면 노드를 하나도 만들지 않는다 | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기: 단계, 기본값, 미리보기, 둘러보기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 109 | O-2: 입력 칸에 지금 기본값이 들어 있고 그대로 넘기면 그 값이 저장된다 | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기: 단계, 기본값, 미리보기, 둘러보기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 134 | O-3: 이유는 세 칸, 1줄은 강조·2·3줄은 연하게, 미리보기 띠에 바로 반영 | 둘 다 | 나에게 맞추기·첫 실행 › 나에게 맞추기: 단계, 기본값, 미리보기, 둘러보기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 160 | O-7: 미리보기는 누를 수 없고 값을 바꾸면 바로 바뀐다 | 둘 다 | 나에게 맞추기·첫 실행 › 나에게 맞추기: 단계, 기본값, 미리보기, 둘러보기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 185 | O-7: 주 시작 요일을 바꾸면 미리보기 주 달력 첫 칸이 바뀐다 | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기: 단계, 기본값, 미리보기, 둘러보기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 200 | O-7: 측정 방식 탭을 누르면 설명이 바뀐다 | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기: 단계, 기본값, 미리보기, 둘러보기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 218 | O-8: 둘러보기는 목록 순서대로, 점 표시, 건너뛰기는 마지막 페이지로 | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기: 단계, 기본값, 미리보기, 둘러보기 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 262 | O-7: 320×640 모든 단계에서 버튼은 화면 안에 고정 … (같은 선언이 이름만 바꿔 5번 돈다. 마지막: O-7: 844×390 모든 단계에서 버튼은 화면 안에 고정) | 그리기 | 나에게 맞추기·첫 실행 › 나에게 맞추기: 단계, 기본값, 미리보기, 둘러보기 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 5 |

## `test/logic/onboarding/sub_input_focus_test.dart`

- 기능: 나에게 맞추기 4/8: 하위 입력칸 포커스 유지
- 옮기기 전: `test/av_fixes_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AV: AL 점검에서 나온 바로 고칠 것 — 대시보드 설정 왼쪽 손잡이· 끌어내려 빼기, 계획/기록 칸 선택 표시, 상수 색을 테마로, 4/8 하위 입력칸 포커스 유지.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 20 | 나에게 맞추기 4/8: Enter로 하위를 넣은 뒤에도 입력칸 포커스 유지 | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기 4/8: 하위 입력칸 포커스 유지 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/onboarding/sub_node_limit_test.dart`

- 기능: 나에게 맞추기 4/8 하위 노드 3개까지
- 옮기기 전: `test/onboarding_kids_ay_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AY: 나에게 맞추기 4/8 하위 노드는 3개까지. 다 차면 입력칸·추가 버튼 비활성 + 회색 한 줄 안내, 하나 지우면 다시 입력할 수 있고 안내는 사라짐.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 74 | 320×700 ×1.0: 3개에서 막히고 하나 지우면 풀림 … (같은 선언이 이름만 바꿔 10번 돈다. 마지막: 844×390 ×1.3: 3개에서 막히고 하나 지우면 풀림) | 로직 | 나에게 맞추기·첫 실행 › 나에게 맞추기 4/8 하위 노드 3개까지 | decisions.md:62 | 없음 | 있음 | 없음 | 있음 | 통과 10 |

## `test/logic/planner/design_settings_test.dart`

- 기능: 플래너 디자인 설정
- 옮기기 전: `test/planner_design_l2_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 L-2: 플래너 디자인 설정(진입 버튼, 머리줄 노드 보이기, 주·하루, 빨간 날)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 31 | 진입 버튼은 오른쪽 버튼 묶음의 맨 왼쪽, 누르면 디자인 설정 | 로직 | 플래너 공통 › 플래너 디자인 설정 | 뼈대:540, 뼈대:684 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 44 | 머리줄 노드 스위치는 노드의 머리줄 보이기 값을 바꾼다(영역은 스위치 없음) | 로직 | 플래너 공통 › 플래너 디자인 설정 | 뼈대:540, 뼈대:684 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 66 | 주 시작 요일·하루 시작 시각은 앱 설정과 같은 값 | 로직 | 플래너 공통 › 플래너 디자인 설정 | 뼈대:540, 뼈대:684 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 101 | 빨간 날 토글: 저장되고 월 보기 날짜 색에 반영 | 로직 | 플래너 공통 › 플래너 디자인 설정 | 뼈대:540, 뼈대:684 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner/needs_check_auto_test.dart`

- 기능: 확인 필요: 기한 지난 계획에 자동 생성
- 옮기기 전: `test/audit_stage5_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 8 | 확인 필요 자동 생성 기한이 지났는데 기록이 없는 계획은 확인 필요가 되고, 기록이 있으면 안 됨 | 로직 | 플래너 공통 › 확인 필요: 기한 지난 계획에 자동 생성 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner/new_plan_amount_test.dart`

- 기능: 새 계획의 분량: 사용자가 넣은 값
- 옮기기 전: `test/audit_stage6_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 6 | 새 계획의 분량은 사용자가 넣은 값(없으면 0, 지어내지 않음) | 로직 | 플래너 공통 › 새 계획의 분량: 사용자가 넣은 값 | CLAUDE.md:58, CLAUDE.md:61 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner/no_reason_add_button_test.dart`

- 기능: 플래너 도구 줄: 사유 추가 버튼 없음
- 옮기기 전: `test/notification_inbox_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 알림함·앱 바 도움말/알림·∞ 보기 처리할 것 개수 (2026-12-07 지시)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 45 | 플래너 도구 줄에 따로 사유 기록 추가 버튼 없음(사유는 확인 항목에서만) | 로직 | 플래너 공통 › 플래너 도구 줄: 사유 추가 버튼 없음 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/planner/notes_list_handling_test.dart`

- 기능: 특이사항 목록: 확인 항목 처리 창
- 옮기기 전: `test/notification_inbox_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 알림함·앱 바 도움말/알림·∞ 보기 처리할 것 개수 (2026-12-07 지시)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 46 | 특이사항 목록: 확인 항목을 누르면 바로 했음이 아니라 처리 창 | 로직 | 플래너 공통 › 특이사항 목록: 확인 항목 처리 창 | 뼈대:483 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner/period_arrows_change_period_test.dart`

- 기능: 플래너 툴바: 기간 줄
- 옮기기 전: `test/planner_toolbar_h3_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 H-3: 툴바 줄에는 날짜·기간 글자가 없고, 아래 줄에 ‹ 기간 ›

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 13 | 화살표로 기간이 바뀐다 | 로직 | 플래너 공통 › 플래너 툴바: 기간 줄 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner/plan_hours_amount_saved_test.dart`

- 기능: 시간식 계획: 시간 양 저장
- 옮기기 전: `test/plan_lane_tree_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 계획 입력의 '영역·노드' 칸 옆 고르기 트리: 그 자리에서 노드를 만들고 고른다 (뼈대 설계 '대상 고르기'의 +).

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 20 | 시간식 계획의 시간 양이 저장된다 | 로직 | 플래너 공통 › 시간식 계획: 시간 양 저장 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner/plan_input_node_tree_test.dart`

- 기능: 계획 입력: 영역·노드 고르기 트리
- 옮기기 전: `test/plan_lane_tree_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 계획 입력의 '영역·노드' 칸 옆 고르기 트리: 그 자리에서 노드를 만들고 고른다 (뼈대 설계 '대상 고르기'의 +).

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 23 | 320 배율 1.0: 계획 입력에서 고르기 트리가 열리고 넘치지 않는다 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 1280 배율 1.3: 계획 입력에서 고르기 트리가 열리고 넘치지 않는다) | 그리기 | 플래너 공통 › 계획 입력: 영역·노드 고르기 트리 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 8 |

## `test/logic/planner/plan_progress_from_records_test.dart`

- 기능: 계획 진행: 이은 기록의 양으로 계산
- 옮기기 전: `test/audit_stage5_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 8 | 계획 진행 계산 계획에 이은 한 일 기록의 양(숫자, 없으면 1)이 진행에 더해짐 | 로직 | 플래너 공통 › 계획 진행: 이은 기록의 양으로 계산 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner/reason_cover_test.dart`

- 기능: 사유가 든 날 덮기
- 옮기기 전: `test/reason_cover_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 뼈대 설계 '사유': "1일이면 그날만, 2일 이상이면 플래너에서 그 구간 전체를 회색으로 덮는다. 2일 감기가 일주일 전체를 덮지는 않는다."

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 22 | 월·∞ 보기: 사유 기간의 날만 사유 색, 앞뒤 날은 그대로 | 로직 | 플래너 공통 › 사유가 든 날 덮기 | 뼈대:573 | 있음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner/red_day_settings_test.dart`

- 기능: 빨간 날 설정
- 옮기기 전: `test/red_day_marks_at_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AT-1: 빨간 날 [기본 색 \| 직접 고른 색 \| 미표기]. 선택 칸은 프라임 바탕 + 흰 글자, 직접 고른 색은 색 고르기 창(팔레트 + 자유 선택), 공휴일이 요일보다 먼저.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 47 | 네 줄 모두 세 칸, 지금 값이 프라임 바탕 | 로직 | 플래너 공통 › 빨간 날 설정 | 뼈대:540, 뼈대:512, decisions.md:95 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 71 | 직접 고른 색: 창에서 팔레트 칸을 누르면 그 색, 닫기는 그대로 | 로직 | 플래너 공통 › 빨간 날 설정 | 뼈대:540, 뼈대:512, decisions.md:95 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 91 | 달력: 토요일 공휴일은 공휴일 색, 직접 고른 색이 월 보기에 그대로 | 로직 | 플래너 공통 › 빨간 날 설정 | 뼈대:540, 뼈대:512, decisions.md:95 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner/sub_tab_named_planner_test.dart`

- 기능: 플래너: 하위 탭 이름과 화면 제목
- 옮기기 전: `test/planner_view_p_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 P: 플래너 보기 구조 — 하위 탭 이름 '플래너', [보기] 버튼(∞ / 캘린더 / 간트)과 따로인 [연 월 주 일] 단위 전환, 보기마다 단위 기억(저장), ∞ 좌측 상단은 1·3·7만, 간트 가로 축척

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 26 | 하위 탭 이름은 플래너(캘린더 아님), 화면 제목도 플래너 | 로직 | 플래너 공통 › 플래너: 하위 탭 이름과 화면 제목 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner/toolbar_selection_style_test.dart`

- 기능: 플래너 툴바: 단위 전환·보기 버튼 선택 표시
- 옮기기 전: `test/selection_style_ak_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AK: 플래너 툴바의 단위 전환·보기 버튼·보기 메뉴 선택 표시는 프라임 바탕 + 흰 글자 하나(체크 아이콘·꺾쇠 없음).

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 30 | 390.0: 단위 전환 고른 칸만 프라임 바탕 + 흰 글자 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 1280.0: 단위 전환 고른 칸만 프라임 바탕 + 흰 글자) | 그리기 | 플래너 공통 › 플래너 툴바: 단위 전환·보기 버튼 선택 표시 | decisions.md:40 | 없음 | 있음 | 없음 | 있음 | 통과 2 |
| 87 | 보기 버튼은 프라임 바탕 + 흰 글자, 꺾쇠 없음; 메뉴는 고른 항목만 프라임 | 둘 다 | 플래너 공통 › 플래너 툴바: 단위 전환·보기 버튼 선택 표시 | decisions.md:40 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner/view_and_unit_switch_test.dart`

- 기능: 플래너: 보기 전환, 단위 전환
- 옮기기 전: `test/planner_view_p_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 P: 플래너 보기 구조 — 하위 탭 이름 '플래너', [보기] 버튼(∞ / 캘린더 / 간트)과 따로인 [연 월 주 일] 단위 전환, 보기마다 단위 기억(저장), ∞ 좌측 상단은 1·3·7만, 간트 가로 축척

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 45 | 보기 버튼: 지금 보기 이름, 누르면 세 보기가 펼쳐지고 고르면 접힌다 | 로직 | 플래너 공통 › 플래너: 보기 전환, 단위 전환 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 65 | 단위 전환은 세 보기가 같이 쓰고, 보기마다 따로 기억(다시 열어도) | 로직 | 플래너 공통 › 플래너: 보기 전환, 단위 전환 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 97 | 연 → 월, 월 → 일 바로 가기는 캘린더 보기의 단위를 바꾼다 | 로직 | 플래너 공통 › 플래너: 보기 전환, 단위 전환 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 107 | 간트 축척: 단위를 바꾸면 하루 폭이 그 단위 값 | 둘 다 | 플래너 공통 › 플래너: 보기 전환, 단위 전환 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner_area/area_detail_placement_test.dart`

- 기능: 영역 관리: 노드를 누르면 본문 자리에 상세
- 옮기기 전: `test/area_management_stage_c_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): spec/issues_1208.md 단계 C: 영역 관리(오른쪽 상세 영역 삭제, 구조 편집 전체 깊이 트리, 기간 템플릿 같은 줄 디자인)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 28 | 360: 목표 그래프 옆에 늘 붙은 상세 영역이 없고, 노드를 누르면 본문 자리에 상세 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 1280: 목표 그래프 옆에 늘 붙은 상세 영역이 없고, 노드를 누르면 본문 자리에 상세) | 로직 | 플래너 영역 관리 › 영역 관리: 노드를 누르면 본문 자리에 상세 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 3 |

## `test/logic/planner_area/empty_area_and_node_detail_test.dart`

- 기능: 영역 관리: 그래프 없는 영역, 노드 상세
- 옮기기 전: `test/area_node_detail_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 뼈대 설계 '영역 관리의 조작': 그래프가 없는 영역은 하위 목록과 "구조 편집에서 노드 만들기", 노드 이름을 누르면 노드 상세(데이터가 없는 노드도 열린다).

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 41 | 320 배율 1.0: 영역이 없으면 구조 편집이 먼저, 만든 노드는 이름을 눌러 상세 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 1280 배율 1.3: 영역이 없으면 구조 편집이 먼저, 만든 노드는 이름을 눌러 상세) | 로직 | 플래너 영역 관리 › 영역 관리: 그래프 없는 영역, 노드 상세 | 뼈대:389, 뼈대:393 | 없음 | 있음 | 없음 | 있음 | 통과 8 |

## `test/logic/planner_area/goal_graph_area_pick_test.dart`

- 기능: 목표 그래프: 영역 고르기
- 옮기기 전: `test/goal_graph_area_o_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 O-4: 목표 그래프 영역 고르기(저장, 빈칸 없음), '› 1층 학습 대상' 삭제, 목표 칸과 영역의 연결(트리 노드 → 루트, 없으면 경로 글자)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 28 | 처음에는 첫 영역, 고르면 그 영역 그래프와 이름, 다시 열어도 그대로 | 로직 | 플래너 영역 관리 › 목표 그래프: 영역 고르기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 68 | 고른 영역이 만료되면 빈칸 대신 첫 영역 | 로직 | 플래너 영역 관리 › 목표 그래프: 영역 고르기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 81 | 영역 이름을 바꾸면: 트리 노드에 이어진 칸은 남고 경로 글자뿐인 칸은 빠진다 | 로직 | 플래너 영역 관리 › 목표 그래프: 영역 고르기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner_area/goal_graph_no_hint_test.dart`

- 기능: 목표 그래프: 안내 문장 없음, 2층 경로
- 옮기기 전: `test/cleanup_j_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 J-1·J-2: 목표 그래프 아래 안내 문장 없음·2층 경로 표시, '오늘 남은 것'은 리마인더가 아니라 대시보드 리마인더 카드에.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 14 | J-1 목표 그래프: 안내 문장 없음, 2층 경로는 (2층) | 로직 | 플래너 영역 관리 › 목표 그래프: 안내 문장 없음, 2층 경로 | CLAUDE.md:13, decisions.md:30 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner_area/landscape_layout_test.dart`

- 기능: 영역 관리: 가로 폰 배치
- 옮기기 전: `test/area_management_stage_c_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): spec/issues_1208.md 단계 C: 영역 관리(오른쪽 상세 영역 삭제, 구조 편집 전체 깊이 트리, 기간 템플릿 같은 줄 디자인)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 24 | 폰 가로(heightCompact): 그래프·구조 편집·템플릿 레이아웃 오류 없음 | 그리기 | 플래너 영역 관리 › 영역 관리: 가로 폰 배치 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/planner_area/node_create_expire_delete_test.dart`

- 기능: 노드 생성·만료·삭제
- 옮기기 전: `test/node_lifecycle_n_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 N: 노드 생성·만료·삭제(앱 상태·화면)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 29 | 새 노드는 만든 실제 시각을 갖고, 추정값이 아니다 | 로직 | 플래너 영역 관리 › 노드 생성·만료·삭제 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 40 | 예시의 기간 지난 노드는 켤 때 끝난 다음 날 하루 시작으로 자동 만료 | 로직 | 플래너 영역 관리 › 노드 생성·만료·삭제 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 56 | 직접 만료 → 대상 고르기에서 빠지고, 되돌리면 다시 고를 수 있음 | 로직 | 플래너 영역 관리 › 노드 생성·만료·삭제 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 73 | 측정 중인 노드가 만료되면 그 시각에 측정을 멈추고 기록으로 저장 | 로직 | 플래너 영역 관리 › 노드 생성·만료·삭제 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 93 | 삭제: 하위·계획·기록이 함께 지워지고 다른 노드 기록은 그대로 | 로직 | 플래너 영역 관리 › 노드 생성·만료·삭제 | 근거 못 찾음 | 있음 | 있음 | 있음 | 없음 | 통과 1 |
| 119 | 구조 편집 ⋯ 삭제: 개수를 적은 확인 창, 대신 만료하기 | 로직 | 플래너 영역 관리 › 노드 생성·만료·삭제 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 151 | 다시 켜도 만료 값이 남는다(저장) | 로직 | 플래너 영역 관리 › 노드 생성·만료·삭제 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner_area/node_hide_test.dart`

- 기능: 노드 숨기기·숨김 풀기
- 옮기기 전: `test/node_hide_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 뼈대 설계 "숨기기: ⋯ 메뉴에서 숨긴다. 지운 것이 아니라 고르기 목록과 보기에서만 빠진다." 구조 편집에서 숨기고, 숨긴 줄에서 다시 푼다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 25 | 320 배율 1.0: ⋯ 숨기기 → 숨김 줄 → 숨김 풀기 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 1280 배율 1.3: ⋯ 숨기기 → 숨김 줄 → 숨김 풀기) | 둘 다 | 플래너 영역 관리 › 노드 숨기기·숨김 풀기 | 뼈대:122, 뼈대:392 | 없음 | 있음 | 있음 | 있음 | 통과 8 |

## `test/logic/planner_area/structure_add_inline_test.dart`

- 기능: 구조 편집: 그 자리에서 영역·하위 추가
- 옮기기 전: `test/structure_add_o_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 O-5: 구조 편집에서 그 자리에 영역·하위 노드 추가(생성 시각 기록)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 57 | 영역 추가 → 하위 추가 → 그 아래 하위 추가, 모두 그 자리에서 | 로직 | 플래너 영역 관리 › 구조 편집: 그 자리에서 영역·하위 추가 | 뼈대:390 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 92 | 취소하거나 비워 두면 만들지 않는다 | 로직 | 플래너 영역 관리 › 구조 편집: 그 자리에서 영역·하위 추가 | 뼈대:390 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 107 | 320.0 폭 1.3배: 적는 줄과 + 버튼이 넘치지 않음 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 840.0 폭 1.3배: 적는 줄과 + 버튼이 넘치지 않음) | 그리기 | 플래너 영역 관리 › 구조 편집: 그 자리에서 영역·하위 추가 | 뼈대:390 | 없음 | 있음 | 없음 | 있음 | 통과 3 |

## `test/logic/planner_area/structure_reorder_drag_test.dart`

- 기능: 구조 편집: 끌어서 순서 바꾸기
- 옮기기 전: `test/area_management_stage_c_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): spec/issues_1208.md 단계 C: 영역 관리(오른쪽 상세 영역 삭제, 구조 편집 전체 깊이 트리, 기간 템플릿 같은 줄 디자인)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 33 | 구조 편집 끌기: 중간 노드 순서를 바꾸는 동작이 상태에 남는다 | 로직 | 플래너 영역 관리 › 구조 편집: 끌어서 순서 바꾸기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner_area/structure_roots_and_order_test.dart`

- 기능: 구조 편집: 영역(루트) 표시와 순서
- 옮기기 전: `test/audit_stage3_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사(spec/audit_gemini_1207.md) 3단계: 구조 편집·영역 우선순위 재현 테스트

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 24 | #9 구조 편집은 트리 루트를 그린다 예시 데이터에 새 영역을 더하면 구조 편집에 나옴 | 로직 | 플래너 영역 관리 › 구조 편집: 영역(루트) 표시와 순서 | 뼈대:390 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 46 | #9 구조 편집은 트리 루트를 그린다 데이터 초기화 뒤 영역을 만들면 구조 편집에 나옴 | 로직 | 플래너 영역 관리 › 구조 편집: 영역(루트) 표시와 순서 | 뼈대:390 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 57 | #9 구조 편집은 트리 루트를 그린다 드래그로 순서를 바꾸면 규칙에 루트 id로 남음 | 로직 | 플래너 영역 관리 › 구조 편집: 영역(루트) 표시와 순서 | 뼈대:128, decisions.md:136, 뼈대:390 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner_area/structure_tree_fold_test.dart`

- 기능: 구조 편집: 전체 깊이 트리, 접고 펴기
- 옮기기 전: `test/area_management_stage_c_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): spec/issues_1208.md 단계 C: 영역 관리(오른쪽 상세 영역 삭제, 구조 편집 전체 깊이 트리, 기간 템플릿 같은 줄 디자인)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 49 | 360: 구조 편집은 전체 깊이 트리, 중간 노드도 접고 편다 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 1280: 구조 편집은 전체 깊이 트리, 중간 노드도 접고 편다) | 둘 다 | 플래너 영역 관리 › 구조 편집: 전체 깊이 트리, 접고 펴기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 3 |

## `test/logic/planner_calendar/calendar_sizes_structure_test.dart`

- 기능: 캘린더·간트: 크기마다 같은 구조
- 옮기기 전: `test/calendar_redesign_f_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 F: 주·일·월·간트 다시 그리기

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 70 | F-5 크기마다 같은 구조, 오류 없음 360×780 배율 1.0 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: F-5 크기마다 같은 구조, 오류 없음 844×390 배율 1.3) | 그리기 | 플래너 캘린더 보기 › 캘린더·간트: 크기마다 같은 구조 | CLAUDE.md:25, CLAUDE.md:23 | 없음 | 있음 | 없음 | 있음 | 통과 8 |

## `test/logic/planner_calendar/date_popup_test.dart`

- 기능: 연·월 보기: 날짜를 누르면 작은 창
- 옮기기 전: `test/az_decisions_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AZ: 12/9 결정 모음. AZ-1 ∞ 보기 고른 날은 프라임 바탕 + 흰 글자(테두리·굵은 글씨 없음), 오늘 원은 그대로. AZ-2 연·월 보기에서 날짜를 누르면 그날 작은 창(계획·기록·날짜 항목 + [일 보기]). AZ-3 날짜 항목 시각 없음(calendar_marks 테스트·마이그레이션 테스트). AZ-6 설정 타이머 '기본 모드': 앱을 켤 때 트래커가 그 방식으로 열림. AZ-7 ∞ 보기 반 칸 모양 이름: 3칸 / 세로 / 대각. AZ-8 나에게 맞추기 측정 방식에는 '지금 정하는 것' 상자가 없다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 46 | AZ-2 월 보기 날짜 → 작은 창, [일 보기]로 일 보기 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: AZ-2 월 보기 날짜 → 작은 창, [일 보기]로 일 보기 (1280 s=1.3)) | 둘 다 | 플래너 캘린더 보기 › 연·월 보기: 날짜를 누르면 작은 창 | decisions.md:94, 뼈대:487, 뼈대:488 | 없음 | 있음 | 있음 | 있음 | 통과 8 |
| 98 | AZ-2 연 보기 날짜 → 작은 창, 창 밖을 누르면 닫힘 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: AZ-2 연 보기 날짜 → 작은 창, 창 밖을 누르면 닫힘 (1280 s=1.3)) | 둘 다 | 플래너 캘린더 보기 › 연·월 보기: 날짜를 누르면 작은 창 | decisions.md:94, 뼈대:487, 뼈대:488 | 없음 | 있음 | 있음 | 있음 | 통과 8 |

## `test/logic/planner_calendar/day_start_axis_test.dart`

- 기능: 주·일 보기: 세로축은 하루 시작 시각부터
- 옮기기 전: `test/calendar_day_start_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 H-2: 주·일 보기 세로축이 하루 시작 시각부터

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 43 | day · 하루 시작 04:00: 01–02시 기록 자리와 지금 선 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: week · 하루 시작 00:00: 01–02시 기록 자리와 지금 선) | 둘 다 | 플래너 캘린더 보기 › 주·일 보기: 세로축은 하루 시작 시각부터 | 뼈대:681 | 없음 | 있음 | 있음 | 있음 | 통과 4 |
| 81 | 끌어 만들기: 하루 시작 04:00이면 맨 아래 칸이 03:30–04:00 | 로직 | 플래너 캘린더 보기 › 주·일 보기: 세로축은 하루 시작 시각부터 | 뼈대:681 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/planner_calendar/holiday_marks_test.dart`

- 기능: 월 보기: 공휴일·대체공휴일 표시
- 옮기기 전: `test/holidays_l3_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 L-3: 공휴일·대체공휴일이 빨간 날 토글대로 캘린더에 보임

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 17 | 월 보기: 공휴일·대체공휴일 빨강, 대체공휴일만 끄면 원래 공휴일만 | 로직 | 플래너 캘린더 보기 › 월 보기: 공휴일·대체공휴일 표시 | 뼈대:540, 뼈대:512, decisions.md:95 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/planner_calendar/midnight_crossing_records_test.dart`

- 기능: 자정을 넘긴 기록: 일 보기와 기록 고치기
- 옮기기 전: `test/audit_stage4_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 40 | 자정을 넘긴 기록 일 보기, 하루 시작 00:00: 23:00–24:00과 다음 날 00:00–01:00으로 나뉨 | 로직 | 플래너 캘린더 보기 › 자정을 넘긴 기록: 일 보기와 기록 고치기 | 뼈대:681, CLAUDE.md:64, 뼈대:683 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 56 | 자정을 넘긴 기록 일 보기, 하루 시작 04:00: 23:00–01:00 한 덩어리(같은 하루 아래쪽) | 로직 | 플래너 캘린더 보기 › 자정을 넘긴 기록: 일 보기와 기록 고치기 | 뼈대:681, CLAUDE.md:64, 뼈대:683 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 67 | 자정을 넘긴 기록 기록 고치기: 23:30–다음 날 00:30은 1시간으로 저장 | 로직 | 플래너 캘린더 보기 › 자정을 넘긴 기록: 일 보기와 기록 고치기 | CLAUDE.md:64, 뼈대:683 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner_calendar/month_view_chips_test.dart`

- 기능: 월 보기: 칩, +N
- 옮기기 전: `test/calendar_redesign_f_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 F: 주·일·월·간트 다시 그리기

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 61 | F-3 월 보기 이은 기록은 계획 칩에 체크, 계획 없는 기록은 따로 칩 | 로직 | 플래너 캘린더 보기 › 월 보기: 칩, +N | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 104 | F-3 월 보기 넘치면 +N, 누르면 그날 작은 창 → 일 보기 | 로직 | 플래너 캘린더 보기 › 월 보기: 칩, +N | 뼈대:488 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner_calendar/now_line_real_clock_test.dart`

- 기능: 주·일 보기: 지금 시각 선
- 옮기기 전: `test/audit_stage6_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 7 | 주·일 보기의 지금 시각 선은 실제 시계를 따름 | 로직 | 플래너 캘린더 보기 › 주·일 보기: 지금 시각 선 | CLAUDE.md:63 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/planner_calendar/occupied_blocks_from_template_test.dart`

- 기능: 점유 시간: 기간 템플릿에서 읽음
- 옮기기 전: `test/audit_stage6_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 11 | 점유 시간은 기간 템플릿에서 칸 글자 "이름 시작–끝"을 읽음 | 로직 | 플래너 캘린더 보기 › 점유 시간: 기간 템플릿에서 읽음 | CLAUDE.md:58, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 18 | 점유 시간은 기간 템플릿에서 템플릿이 없으면 점유 블록 없음, 기간 안 그 요일에만 블록 | 로직 | 플래너 캘린더 보기 › 점유 시간: 기간 템플릿에서 읽음 | CLAUDE.md:58, CLAUDE.md:61 | 있음 | 있음 | 있음 | 있음 | 통과 1 |
| 51 | 점유 시간은 기간 템플릿에서 템플릿 기간 표시는 날짜에서 | 로직 | 플래너 캘린더 보기 › 점유 시간: 기간 템플릿에서 읽음 | CLAUDE.md:58, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner_calendar/plan_record_show_toggle_test.dart`

- 기능: 주·일 보기: 계획만·기록만, 카드 제목
- 옮기기 전: `test/calendar_show_z_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 Z: 주·일에서 계획만·기록만이면 남은 쪽이 열 폭 전체, 기록 카드 제목은 노드 이름

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 54 | week: 한쪽만 보이면 남은 쪽이 열 폭 전체, 배치 버튼 꺼짐 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: day: 한쪽만 보이면 남은 쪽이 열 폭 전체, 배치 버튼 꺼짐) | 둘 다 | 플래너 캘린더 보기 › 주·일 보기: 계획만·기록만, 카드 제목 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 2 |
| 98 | 기록 카드 제목은 노드 이름, 계획 카드는 계획 이름 | 로직 | 플래너 캘린더 보기 › 주·일 보기: 계획만·기록만, 카드 제목 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 116 | 노드가 없는 기록은 노드 없음 | 로직 | 플래너 캘린더 보기 › 주·일 보기: 계획만·기록만, 카드 제목 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner_calendar/week_view_cards_test.dart`

- 기능: 주 보기: 계획·기록 카드, 보기 토글
- 옮기기 전: `test/calendar_redesign_f_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 F: 주·일·월·간트 다시 그리기

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 62 | F-1 주 보기 시각 있는 계획은 그 일시의 날에 카드, 종일 줄은 없다(AT-4) | 로직 | 플래너 캘린더 보기 › 주 보기: 계획·기록 카드, 보기 토글 | 뼈대:489, decisions.md:93 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 87 | F-1 주 보기 나란히: 계획 왼쪽 반 · 기록 오른쪽 반 / 겹쳐: 겹치는 둘이 나란히 | 둘 다 | 플래너 캘린더 보기 › 주 보기: 계획·기록 카드, 보기 토글 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 114 | F-1 주 보기 보기 토글: 계획만·기록만, 둘 다 끌 수 없음, 다시 열어도 그대로 | 로직 | 플래너 캘린더 보기 › 주 보기: 계획·기록 카드, 보기 토글 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner_gantt/gantt_rows_and_toggle_test.dart`

- 기능: 간트: 영역 줄 펼치기, 보기 토글
- 옮기기 전: `test/calendar_redesign_f_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 F: 주·일·월·간트 다시 그리기

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 61 | F-4 간트 처음은 영역 줄만, 펼치면 하위, 접힘 상태는 저장 | 로직 | 플래너 간트 › 간트: 영역 줄 펼치기, 보기 토글 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 80 | F-4 간트 보기 토글: 기록만이면 계획 막대가 없다 | 로직 | 플래너 간트 › 간트: 영역 줄 펼치기, 보기 토글 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/planner_infinite/anchor_dot_drag_test.dart`

- 기능: ∞ 보기: 노란 점 끌기·자리
- 옮기기 전: `test/infinite_ba_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b BA: ∞ 보기 1·3·7 버튼은 접힘·열마다 칸 수를 모두 지우고 같은 칸 수로, 노란 점은 첫 줄까지 끌고 다시 끌 수 있고 위치는 왼쪽 고정 영역의 오른쪽 세로선 위, 접힌 노드는 1칸 열 하나(이름 칸 + 접기 버튼, 빈 칸 없음).

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 44 | BA-2 노란 점 머리 위까지 끌어 첫 줄(0)에 놓은 뒤에도 다시 끌 수 있다(마우스) | 로직 | 플래너 ∞ 보기 › ∞ 보기: 노란 점 끌기·자리 | decisions.md:86, decisions.md:89, 뼈대:477 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 63 | BA-2 노란 점 머리 툴팁은 위로 떠 본문을 덮지 않는다 | 그리기 | 플래너 ∞ 보기 › ∞ 보기: 노란 점 끌기·자리 | decisions.md:86, decisions.md:89, 뼈대:477 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 85 | BA-3 week: 노란 점 중심은 특이사항 열 오른쪽 세로선 위 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: BA-3 month: 노란 점 중심은 특이사항 열 오른쪽 세로선 위) | 그리기 | 플래너 ∞ 보기 › ∞ 보기: 노란 점 끌기·자리 | decisions.md:86, decisions.md:89, 뼈대:477 | 없음 | 있음 | 없음 | 있음 | 통과 2 |

## `test/logic/planner_infinite/anchor_dot_scroll_test.dart`

- 기능: ∞ 보기: 노란 점과 스크롤
- 옮기기 전: `test/infinite_view_stage_b_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): spec/issues_1208.md 단계 B: ∞ 보기 무한 범위·칸 수 버튼·목차 기준점(노란 점)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 42 | 노란 점: 꾹 눌러 두 칸 내리면 저장값 2, 점도 두 칸 아래 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 노란 점과 스크롤 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 59 | 노란 점: 스크롤 영역 위에서 바로 끌어도 점만 움직임(touch) … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 노란 점: 스크롤 영역 위에서 바로 끌어도 점만 움직임(mouse)) | 둘 다 | 플래너 ∞ 보기 › ∞ 보기: 노란 점과 스크롤 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 2 |
| 89 | 노란 점은 스크롤해도 같은 자리, 스크롤은 격자선에 맞춰 멈춘다 | 둘 다 | 플래너 ∞ 보기 › ∞ 보기: 노란 점과 스크롤 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner_infinite/body_month_year_labels_numbers_only_test.dart`

- 기능: ∞ 보기: 연·월·특이사항 머리 병합, 본문 라벨
- 옮기기 전: `test/infinite_head_aw_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AW: ∞ 보기 왼쪽 머리 — 연·월·특이사항 열은 2·3줄 병합 칸, 요일 열만 '요일' + 요일 이름으로 나뉜다. 본문 월·연 라벨은 머리에 단위가 있으면 숫자만.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 37 | 주 단위 본문 월 라벨에는 "월"이 없다(숫자만), 연도는 네 자리 세로 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 연·월·특이사항 머리 병합, 본문 라벨 | decisions.md:85 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 61 | 월·연 단위 본문 칸도 머리에 단위가 있으므로 숫자만 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 연·월·특이사항 머리 병합, 본문 라벨 | decisions.md:85 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner_infinite/calendar_fold_button_and_unit_heads_test.dart`

- 기능: ∞ 보기: 왼쪽 위 머리 배치
- 옮기기 전: `test/infinite_head_aq_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AQ: ∞ 보기 왼쪽 위 머리 — 1줄 [1·3·7][빈칸][달력 접기], 2줄 열 이름, 3줄 요일. 접힘 5×3, 펼침 10×3. 가로 접힘 초기화 버튼 없음.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 30 | 달력 접기 버튼은 주 단위에서만 누를 수 있다 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 왼쪽 위 머리 배치 | decisions.md:83, decisions.md:84, 뼈대:460 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 65 | 연 단위: 머리 칸이 본문 열과 맞고 열 이름이 있다 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 일 단위: 머리 칸이 본문 열과 맞고 열 이름이 있다) | 둘 다 | 플래너 ∞ 보기 › ∞ 보기: 왼쪽 위 머리 배치 | decisions.md:83, decisions.md:84, 뼈대:460 | 없음 | 있음 | 있음 | 있음 | 통과 3 |

## `test/logic/planner_infinite/cell_count_units_test.dart`

- 기능: ∞ 보기: 단위별 칸 수 버튼
- 옮기기 전: `test/infinite_view_stage_b_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 22 | 좌측 상단 칸 수 버튼은 연 단위에서도 1·3·7을 돈다 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 단위별 칸 수 버튼 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 40 | year 단위: 전체 1칸 뒤 열 하나를 3·7로 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: day 단위: 전체 1칸 뒤 열 하나를 3·7로) | 로직 | 플래너 ∞ 보기 › ∞ 보기: 단위별 칸 수 버튼 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 4 |

## `test/logic/planner_infinite/column_heads_test.dart`

- 기능: ∞ 보기: 1칸 폭 열 머리, 기간 줄
- 옮기기 전: `test/infinite_ba_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 39 | 1칸 폭 열: 머리는 색 점, 열 이름은 막대 안에 세로로 (s=1.0) … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 1칸 폭 열: 머리는 색 점, 열 이름은 막대 안에 세로로 (s=1.3)) | 둘 다 | 플래너 ∞ 보기 › ∞ 보기: 1칸 폭 열 머리, 기간 줄 | decisions.md:86, decisions.md:89, 뼈대:477 | 없음 | 있음 | 있음 | 있음 | 통과 2 |
| 90 | 기간 줄(주차·D-day)은 영역마다 한 줄: 가운데 단계에는 없음 (year) … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 기간 줄(주차·D-day)은 영역마다 한 줄: 가운데 단계에는 없음 (day)) | 로직 | 플래너 ∞ 보기 › ∞ 보기: 1칸 폭 열 머리, 기간 줄 | decisions.md:86, decisions.md:89, 뼈대:477 | 없음 | 있음 | 있음 | 있음 | 통과 4 |

## `test/logic/planner_infinite/column_width_buttons_test.dart`

- 기능: ∞ 보기: 1·3·7 버튼
- 옮기기 전: `test/infinite_ba_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 37 | BA-1 1·3·7 버튼 따로 정한 열·접힌 영역·가운데 단계까지 모두 같은 칸 수 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 1·3·7 버튼 | decisions.md:86, decisions.md:89, 뼈대:477 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 67 | BA-1 1·3·7 버튼 누를 때마다 1 → 3 → 7 → 1, 매번 모든 열이 같은 값 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 1·3·7 버튼 | decisions.md:86, decisions.md:89, 뼈대:477 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner_infinite/endless_range_test.dart`

- 기능: ∞ 보기: 범위 무한, 오늘 버튼
- 옮기기 전: `test/infinite_view_stage_b_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 28 | 끝없이 내려가도 오늘 버튼으로 돌아온다(범위 무한) | 둘 다 | 플래너 ∞ 보기 › ∞ 보기: 범위 무한, 오늘 버튼 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner_infinite/folded_node_head_test.dart`

- 기능: ∞ 보기: 접힌 노드 머리
- 옮기기 전: `test/infinite_ba_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 33 | BA-4 접힌 노드 머리 접힌 영역·가운데 단계: 1칸 열 하나, 이름 칸 아래는 접기 버튼(빈 칸 없음) | 로직 | 플래너 ∞ 보기 › ∞ 보기: 접힌 노드 머리 | decisions.md:86, decisions.md:89, 뼈대:477 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 85 | BA-4 접힌 노드 머리 화면: 다단계 영역을 접으면 1칸만 남는다(하위 열·계획 막대 없음) | 둘 다 | 플래너 ∞ 보기 › ∞ 보기: 접힌 노드 머리 | decisions.md:86, decisions.md:89, 뼈대:477 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner_infinite/head_min_three_rows_test.dart`

- 기능: ∞ 보기: 머리는 최소 3줄
- 옮기기 전: `test/infinite_head_min3_bc_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b BC: ∞ 보기 머리는 최소 3줄. 영역이 없거나 얕아도 3줄이고 왼쪽 머리는 언제나 3줄 배치(1줄 버튼 / 2줄 '요일' / 3줄 요일 이름). 깊은 영역이 있으면 분류 머리가 그 단계 수만큼 높아지고, 왼쪽은 2줄이 늘어난다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 76 | 모델 영역이 없으면 3행 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 머리는 최소 3줄 | decisions.md:87 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 81 | 모델 영역만 있거나(1단계) 영역 + 대상(2단계)이어도 3행 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 머리는 최소 3줄 | decisions.md:87 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 106 | 모델 4단계 영역이면 4행 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 머리는 최소 3줄 | decisions.md:87 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 117 | 빈 상태: 머리 3줄, 왼쪽은 1줄·2줄 요일·3줄 요일 이름 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 머리는 최소 3줄 | decisions.md:87 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 127 | 얕은 영역만: 머리 3줄 그대로 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 머리는 최소 3줄 | decisions.md:87 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner_infinite/head_rows_and_fold_button_test.dart`

- 기능: ∞ 보기: 머리줄은 트리에서
- 옮기기 전: `test/infinite_header_l1_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 L-1: ∞ 보기 머리줄을 트리에서 계산(접기 버튼·행 수·K-1 왼쪽 위)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 33 | 노드를 보이면 행이 늘고 왼쪽 위 윗줄은 맨 위에 고정(K-1) | 둘 다 | 플래너 ∞ 보기 › ∞ 보기: 머리줄은 트리에서 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 70 | 접기 버튼: 누르면 하위가 한 열로 접히고 저장, 다시 누르면 풀림 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 머리줄은 트리에서 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner_infinite/lone_area_merge_test.dart`

- 기능: ∞ 보기: 하위 없는 영역 칸 병합
- 옮기기 전: `test/infinite_lone_area_ar_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AR: ∞ 보기 분류 머리에서 아래 단계가 없는 영역은 빈 칸 없이 영역 칸이 맨 아래 행까지 병합되고, 그 영역의 계획은 그 열에 그려진다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 45 | 하위 없는 영역: 빈 줄 칸 없이 영역 칸 병합(3행) … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 하위 없는 영역: 빈 줄 칸 없이 영역 칸 병합(4행 이상)) | 둘 다 | 플래너 ∞ 보기 › ∞ 보기: 하위 없는 영역 칸 병합 | decisions.md:88 | 없음 | 있음 | 있음 | 있음 | 통과 2 |

## `test/logic/planner_infinite/no_side_detail_test.dart`

- 기능: ∞ 보기: 오른쪽 상세 영역 없음
- 옮기기 전: `test/infinite_view_stage_b_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 22 | 큰 화면에서도 오른쪽 상세 영역이 없다(B-4) | 로직 | 플래너 ∞ 보기 › ∞ 보기: 오른쪽 상세 영역 없음 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/planner_infinite/notes_head_count_test.dart`

- 기능: ∞ 보기 특이사항 머리: 처리할 것 개수
- 옮기기 전: `test/notification_inbox_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 알림함·앱 바 도움말/알림·∞ 보기 처리할 것 개수 (2026-12-07 지시)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 47 | ∞ 보기 특이사항 머리: 처리할 것 개수(진한 회색), 0이면 숫자 없음 | 둘 다 | 플래너 ∞ 보기 › ∞ 보기 특이사항 머리: 처리할 것 개수 | 뼈대:483 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner_infinite/selected_day_fill_test.dart`

- 기능: ∞ 보기: 고른 날 표시
- 옮기기 전: `test/az_decisions_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AZ: 12/9 결정 모음. AZ-1 ∞ 보기 고른 날은 프라임 바탕 + 흰 글자(테두리·굵은 글씨 없음), 오늘 원은 그대로. AZ-2 연·월 보기에서 날짜를 누르면 그날 작은 창(계획·기록·날짜 항목 + [일 보기]). AZ-3 날짜 항목 시각 없음(calendar_marks 테스트·마이그레이션 테스트). AZ-6 설정 타이머 '기본 모드': 앱을 켤 때 트래커가 그 방식으로 열림. AZ-7 ∞ 보기 반 칸 모양 이름: 3칸 / 세로 / 대각. AZ-8 나에게 맞추기 측정 방식에는 '지금 정하는 것' 상자가 없다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 48 | AZ-1 ∞ 고른 날: 프라임 바탕 + 흰 글자, 굵게 안 함 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: AZ-1 ∞ 고른 날: 프라임 바탕 + 흰 글자, 굵게 안 함 (1280 s=1.3)) | 둘 다 | 플래너 ∞ 보기 › ∞ 보기: 고른 날 표시 | decisions.md:90 | 없음 | 있음 | 있음 | 있음 | 통과 8 |

## `test/logic/planner_infinite/selection_ring_test.dart`

- 기능: ∞ 보기: 선택 테두리
- 옮기기 전: `test/selection_ring_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): ∞ 보기 선택 테두리 검사 (rework_plan 2장): 범위 안쪽 칸 경계에는 선이 없고 바깥 경계와 오목 모서리에만 선이 있는지. 골든 대신 칸마다 들고 있는 "그릴 변·메울 모서리" 값과 칸 위치로 검사한다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 128 | 판정(목업 paint의 out·cav) 범위 밖 칸은 테두리 없음 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 선택 테두리 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 133 | 판정(목업 paint의 out·cav) 이웃이 범위 밖인 변만 그림 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 선택 테두리 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 142 | 판정(목업 paint의 out·cav) 범위 안쪽 칸끼리의 경계에는 선이 없음 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 선택 테두리 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 153 | 판정(목업 paint의 out·cav) 오목 모서리만 메움(양옆 안, 대각선 밖) | 로직 | 플래너 ∞ 보기 › ∞ 보기: 선택 테두리 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 165 | 판정(목업 paint의 out·cav) 주 접힘(월·일 두 칸): 서로가 좌우 이웃, 대각선 없어 모서리 메움 없음 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 선택 테두리 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 186 | 판정(목업 paint의 out·cav) 월·연 줄: 하루가 아닌 기간 칸도 겹치면 범위 안 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 선택 테두리 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 224 | 화면 영역 머리를 고르면 범위 바깥 테두리 하나(칸마다 네모 아님) | 그리기 | 플래너 ∞ 보기 › ∞ 보기: 선택 테두리 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 244 | 화면 계획 막대를 고르면 영역·줄 테두리 둘 다 바깥만 | 그리기 | 플래너 ∞ 보기 › ∞ 보기: 선택 테두리 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 271 | 화면 그리는 위치: 영역은 칸 바깥 격자선, 줄은 영역 선 바로 안에 붙음(틈 없음) | 로직 | 플래너 ∞ 보기 › ∞ 보기: 선택 테두리 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 292 | 화면 영역 선이 없는 변: 줄 선이 칸 가장자리(0)에 붙음 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 선택 테두리 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 306 | 화면 영역 선과 줄 선 사이 틈 없음: 영역 안쪽 끝 = 줄 바깥 끝 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 선택 테두리 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner_infinite/week_start_row_test.dart`

- 기능: ∞ 보기: 주 시작 요일
- 옮기기 전: `test/audit_stage4_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 14 | ∞ 보기 주 시작 요일 주 시작을 일요일로 하면 1행이 일요일부터, 머리 요일도 일부터 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 주 시작 요일 | 뼈대:684 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/planner_infinite/year_month_labels_test.dart`

- 기능: ∞ 보기: 왼쪽 달력 연·월 라벨
- 옮기기 전: `test/infinite_labels_ai_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AI: ∞ 보기 왼쪽 달력 연·월 라벨(뼈대 설계 (최신) 456행)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 67 | 주 단위: 달마다 월 칸 하나(그 달에 시작하는 주 수만큼), 연도는 세로 4글자 | 둘 다 | 플래너 ∞ 보기 › ∞ 보기: 왼쪽 달력 연·월 라벨 | decisions.md:85 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 116 | 스크롤: 라벨은 묶음 안에서 화면 위에 붙었다가 묶음 끝에서 밀려난다 | 둘 다 | 플래너 ∞ 보기 › ∞ 보기: 왼쪽 달력 연·월 라벨 | decisions.md:85 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 157 | 주 시작 요일을 바꾸면 묶음이 바뀐다 | 둘 다 | 플래너 ∞ 보기 › ∞ 보기: 왼쪽 달력 연·월 라벨 | decisions.md:85 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 178 | day 단위도 같은 규칙: 연도 세로, 묶음 하나 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: month 단위도 같은 규칙: 연도 세로, 묶음 하나) | 둘 다 | 플래너 ∞ 보기 › ∞ 보기: 왼쪽 달력 연·월 라벨 | decisions.md:85 | 없음 | 있음 | 있음 | 있음 | 통과 2 |
| 201 | 달력을 접어도 같은 규칙 | 로직 | 플래너 ∞ 보기 › ∞ 보기: 왼쪽 달력 연·월 라벨 | decisions.md:85 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner_infinite/year_row_matches_today_line_test.dart`

- 기능: ∞ 보기: 연 단위 배치
- 옮기기 전: `test/infinite_view_stage_b_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 25 | 연 단위: 왼쪽 연도 줄과 본문 오늘 선이 같은 줄에 있다 | 둘 다 | 플래너 ∞ 보기 › ∞ 보기: 연 단위 배치 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner_template/date_item_dots_test.dart`

- 기능: 날짜 항목: 달력 날짜 칸의 점
- 옮기기 전: `test/date_item_dots_at_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AT-3: 날짜 항목은 달력 날짜 칸 오른쪽 위 색 점(첫 항목이 맨 오른쪽, 세 개까지 점, 네 개 이상이면 점 2 + '+'), 날짜 글자 색은 그대로. ∞ 보기 특이사항 열의 그 주 칸을 누르면 그 주 항목이 목록으로 나온다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 76 | 자리: 3개까지 점, 4개 이상이면 점 2 + (+) | 로직 | 플래너 템플릿 › 날짜 항목: 달력 날짜 칸의 점 | decisions.md:97, 뼈대:539 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 85 | ∞ 보기: 항목 1개 → 오른쪽부터 첫 항목, 크기는 칸 비율 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: ∞ 보기: 항목 4개 → 오른쪽부터 첫 항목, 크기는 칸 비율) | 둘 다 | 플래너 템플릿 › 날짜 항목: 달력 날짜 칸의 점 | decisions.md:97, 뼈대:539 | 없음 | 있음 | 있음 | 있음 | 통과 3 |
| 132 | 연·월·주·일 보기에도 점 | 로직 | 플래너 템플릿 › 날짜 항목: 달력 날짜 칸의 점 | decisions.md:97, 뼈대:539 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 153 | ∞ 특이사항 열: 그 주 칸을 누르면 그 주 항목 목록 | 로직 | 플래너 템플릿 › 날짜 항목: 달력 날짜 칸의 점 | decisions.md:97, 뼈대:539 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner_template/date_item_no_time_test.dart`

- 기능: 날짜 항목: 시각 종류 없음
- 옮기기 전: `test/az_decisions_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 5 | AZ-3 날짜 항목에는 시각 종류가 없다(저장 형식: days·repeat만) | 로직 | 플래너 템플릿 › 날짜 항목: 시각 종류 없음 | decisions.md:98 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner_template/date_items_and_dday_test.dart`

- 기능: 템플릿 탭: 날짜 항목·D-day 넣기·고치기·지우기
- 옮기기 전: `test/calendar_marks_l4_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 L-4 → issues_1208b AT-2: 템플릿 탭에서 날짜 항목·D-day를 넣고 고치고 지운다. 플래너 디자인 설정에는 더 없다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 54 | 세 구역의 추가 버튼은 같은 위젯·왼쪽 끝·높이 (320.0) … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 세 구역의 추가 버튼은 같은 위젯·왼쪽 끝·높이 (1280.0)) | 그리기 | 플래너 템플릿 › 템플릿 탭: 날짜 항목·D-day 넣기·고치기·지우기 | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 있음 | 없음 | 있음 | 통과 3 |
| 85 | D-day: 기본은 남은 날, 지난 날·둘 다로 바꿀 수 있다 | 로직 | 플래너 템플릿 › 템플릿 탭: 날짜 항목·D-day 넣기·고치기·지우기 | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 118 | 날짜 항목 n일마다: 기준일부터 간격(일)마다, 숫자만 받는다 | 로직 | 플래너 템플릿 › 템플릿 탭: 날짜 항목·D-day 넣기·고치기·지우기 | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 159 | 날짜 항목: 하루(색 자동) → 기간 → 반복 → 시각, 지우기는 확인 뒤 | 로직 | 플래너 템플릿 › 템플릿 탭: 날짜 항목·D-day 넣기·고치기·지우기 | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 234 | 색을 고르면 그 색 | 로직 | 플래너 템플릿 › 템플릿 탭: 날짜 항목·D-day 넣기·고치기·지우기 | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/planner_template/template_calendar_marks_test.dart`

- 기능: 기간 템플릿의 캘린더 표시
- 옮기기 전: `test/period_template_calendar_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 뼈대 설계 '기간 템플릿 관리와 캘린더 표시': 연은 달 이름 아래 이름표, 월은 날짜 칸 위쪽 띠(시작 칸과 주의 첫 칸에만 이름), ∞는 특이사항 열 안 세로 선, 주·일은 "수업 · 2학기"처럼 이름이 붙은 블록.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 40 | 320 배율 1.0: 월 보기 띠 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 1280 배율 1.3: 월 보기 띠) | 둘 다 | 플래너 템플릿 › 기간 템플릿의 캘린더 표시 | 뼈대:526, 뼈대:527, 뼈대:528, 뼈대:529, 뼈대:530 | 없음 | 있음 | 있음 | 있음 | 통과 8 |
| 97 | 320 배율 1.0: 연 보기 이름표 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 1280 배율 1.3: 연 보기 이름표) | 둘 다 | 플래너 템플릿 › 기간 템플릿의 캘린더 표시 | 뼈대:526, 뼈대:527, 뼈대:528, 뼈대:529, 뼈대:530 | 없음 | 있음 | 있음 | 있음 | 통과 8 |
| 113 | 320 배율 1.0: ∞ 보기 세로 선, 주 보기 블록 이름 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 1280 배율 1.3: ∞ 보기 세로 선, 주 보기 블록 이름) | 둘 다 | 플래너 템플릿 › 기간 템플릿의 캘린더 표시 | 뼈대:526, 뼈대:527, 뼈대:528, 뼈대:529, 뼈대:530 | 없음 | 있음 | 있음 | 있음 | 통과 8 |

## `test/logic/planner_template/template_manage_test.dart`

- 기능: 기간 템플릿 관리: 캘린더에서 보기·편집·끝내기
- 옮기기 전: `test/period_template_manage_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 뼈대 설계 '기간 템플릿 관리': 템플릿마다 캘린더에서 보기, 편집, 끝내기

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 30 | 320 배율 1.0: 버튼 셋이 넘치지 않고 편집이 채워진 입력 화면을 연다 … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 1280 배율 1.3: 버튼 셋이 넘치지 않고 편집이 채워진 입력 화면을 연다) | 둘 다 | 플래너 템플릿 › 기간 템플릿 관리: 캘린더에서 보기·편집·끝내기 | 뼈대:523, 뼈대:524, 뼈대:525, decisions.md:132 | 없음 | 있음 | 있음 | 있음 | 통과 8 |
| 59 | 캘린더에서 보기: 그 기간 첫날이 든 월 보기로 간다 | 로직 | 플래너 템플릿 › 기간 템플릿 관리: 캘린더에서 보기·편집·끝내기 | 뼈대:523, 뼈대:524, 뼈대:525, decisions.md:132 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 70 | 끝내기: 끝날만 당겨지고 목록에 남는다. 범위 밖 날은 바꾸지 않는다 | 로직 | 플래너 템플릿 › 기간 템플릿 관리: 캘린더에서 보기·편집·끝내기 | 뼈대:523, 뼈대:524, 뼈대:525, decisions.md:132 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 93 | 편집은 미래에만: 시작한 템플릿의 한 주 틀을 바꾸면 어제까지는 옛 틀, 오늘부터 새 템플릿 | 로직 | 플래너 템플릿 › 기간 템플릿 관리: 캘린더에서 보기·편집·끝내기 | 뼈대:523, 뼈대:524, 뼈대:525, decisions.md:132 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 136 | 편집은 미래에만: 틀이 그대로면 나누지 않고, 끝날은 어제보다 앞으로 당겨지지 않는다. 시작 전 템플릿은 통째로 | 로직 | 플래너 템플릿 › 기간 템플릿 관리: 캘린더에서 보기·편집·끝내기 | 뼈대:523, 뼈대:524, 뼈대:525, decisions.md:132 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/planner_template/template_row_fold_test.dart`

- 기능: 기간 템플릿 목록: 트리와 같은 줄, 접기
- 옮기기 전: `test/area_management_stage_c_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): spec/issues_1208.md 단계 C: 영역 관리(오른쪽 상세 영역 삭제, 구조 편집 전체 깊이 트리, 기간 템플릿 같은 줄 디자인)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 30 | 360: 기간 템플릿은 트리와 같은 줄, 접으면 한 주가 숨는다 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 1280: 기간 템플릿은 트리와 같은 줄, 접으면 한 주가 숨는다) | 로직 | 플래너 템플릿 › 기간 템플릿 목록: 트리와 같은 줄, 접기 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 3 |

## `test/logic/reminder/no_header_row_test.dart`

- 기능: 리마인더: 본문 위 날짜·설정 줄 없음
- 옮기기 전: `test/reminder_header_v_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 V: 리마인더 본문 위 [날짜 \| 톱니] 줄 삭제(모든 하위 화면)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 17 | 리마인더 모든 하위 화면에 날짜·설정 버튼 없음 | 로직 | 리마인더 › 리마인더: 본문 위 날짜·설정 줄 없음 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/reminder/no_remaining_today_on_reminder_test.dart`

- 기능: 리마인더 화면에는 '오늘 남은 것'이 없다
- 옮기기 전: `test/cleanup_j_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 J-1·J-2: 목표 그래프 아래 안내 문장 없음·2층 경로 표시, '오늘 남은 것'은 리마인더가 아니라 대시보드 리마인더 카드에.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 15 | J-2 리마인더 화면에는 오늘 남은 것이 없다 | 로직 | 리마인더 › 리마인더 화면에는 '오늘 남은 것'이 없다 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/reminder/review_add_test.dart`

- 기능: 리마인더 추가: 복습
- 옮기기 전: `test/reminder_input_u_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 U: 리마인더 추가 화면(투두·루틴·복습)과 입력 화면 공통 틀

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 44 | 복습 간격 칩 없음, 설정 간격을 그대로, 노드는 아무 깊이 | 로직 | 리마인더 › 리마인더 추가: 복습 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/reminder/review_daily_test.dart`

- 기능: 일일 복습: 오늘 기록한 노드 목록, 체크, 미루기
- 옮기기 전: `test/am2_reviews_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AM2: 복습 세 종류(간격 / 일일 / 주간). 일일 목록·체크, 주간 요일·목록, 주간 놓침 → 안 함, 미루기 가능 범위, 설정, 알림함.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 67 | 일일: 오늘 기록한 노드 목록, 하나씩 체크, 다 하면 성공 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 일일: 오늘 기록한 노드 목록, 하나씩 체크, 다 하면 성공 (1280 s=1.3)) | 둘 다 | 리마인더 › 일일 복습: 오늘 기록한 노드 목록, 체크, 미루기 | 뼈대:623, 뼈대:625, 뼈대:631, 뼈대:606, decisions.md:106, decisions.md:107 | 없음 | 있음 | 있음 | 있음 | 통과 8 |
| 108 | 미루기: 일일만, 미룬 날로 옮겨지고 제한을 넘기면 만료 | 로직 | 리마인더 › 일일 복습: 오늘 기록한 노드 목록, 체크, 미루기 | 뼈대:623, 뼈대:625, 뼈대:631, 뼈대:606, decisions.md:106, decisions.md:107 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 137 | 놓친 일일 복습은 미룬 것으로 센다 | 로직 | 리마인더 › 일일 복습: 오늘 기록한 노드 목록, 체크, 미루기 | 뼈대:623, 뼈대:625, 뼈대:631, 뼈대:606, decisions.md:106, decisions.md:107 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/reminder/review_interval_list_test.dart`

- 기능: 간격 복습 목록: 성공·진행 중·만료
- 옮기기 전: `test/am2_reviews_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AM2: 복습 세 종류(간격 / 일일 / 주간). 일일 목록·체크, 주간 요일·목록, 주간 놓침 → 안 함, 미루기 가능 범위, 설정, 알림함.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 19 | 간격: 성공·진행 중·만료 모두 목록에, 오늘 할 것이 없으면 다 했어요 | 로직 | 리마인더 › 간격 복습 목록: 성공·진행 중·만료 | 뼈대:623, 뼈대:625, 뼈대:631, 뼈대:606, decisions.md:106, decisions.md:107 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/reminder/review_postpone_count_test.dart`

- 기능: 복습 미루기: 미룬 횟수
- 옮기기 전: `test/audit_stage5_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 7 | 복습 미루기 어제 놓친 복습을 미루면 미룸은 한 번만 늘어남 | 로직 | 리마인더 › 복습 미루기: 미룬 횟수 | 뼈대:631 | 애매: 날을 넘기는 준비(시간 흐르게 하기) 뒤, 미루기 전에 시작 상태를 확인함 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/reminder/review_weekly_test.dart`

- 기능: 주간 복습: 정한 요일, 놓치면 안 함
- 옮기기 전: `test/am2_reviews_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AM2: 복습 세 종류(간격 / 일일 / 주간). 일일 목록·체크, 주간 요일·목록, 주간 놓침 → 안 함, 미루기 가능 범위, 설정, 알림함.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 61 | 주간: 정한 요일부터 보이고 미루기 없음 (320 s=1.0) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 주간: 정한 요일부터 보이고 미루기 없음 (1280 s=1.3)) | 둘 다 | 리마인더 › 주간 복습: 정한 요일, 놓치면 안 함 | 뼈대:623, 뼈대:625, 뼈대:631, 뼈대:606, decisions.md:106, decisions.md:107 | 없음 | 있음 | 있음 | 있음 | 통과 8 |
| 95 | 주간: 그 주가 지나도록 다 안 하면 안 함으로 남음 | 로직 | 리마인더 › 주간 복습: 정한 요일, 놓치면 안 함 | 뼈대:623, 뼈대:625, 뼈대:631, 뼈대:606, decisions.md:106, decisions.md:107 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/reminder/routine_add_test.dart`

- 기능: 리마인더 추가: 루틴
- 옮기기 전: `test/reminder_input_u_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 U: 리마인더 추가 화면(투두·루틴·복습)과 입력 화면 공통 틀

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 66 | 루틴 수량 목표: 라벨은 짧게, 비우면 단위 막힘, 넣으면 단위 기본값 | 둘 다 | 리마인더 › 리마인더 추가: 루틴 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 88 | 루틴 수량을 비우면 단위는 저장하지 않음 | 로직 | 리마인더 › 리마인더 추가: 루틴 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 97 | 루틴 요일 7칸은 좁은 폰에서도 한 줄에 모두, 폭이 같음 | 그리기 | 리마인더 › 리마인더 추가: 루틴 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 110 | 루틴 요일: 프리셋은 요일을 한 번에, 직접 바꾸면 프리셋 선택이 풀림 | 둘 다 | 리마인더 › 리마인더 추가: 루틴 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 146 | 루틴 연결할 노드 | 로직 | 리마인더 › 리마인더 추가: 루틴 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/reminder/routine_day_rollover_test.dart`

- 기능: 루틴: 날짜가 넘어가면 체크가 풀림
- 옮기기 전: `test/audit_stage5_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 8 | 루틴 날짜 넘김 오늘 했음 표시는 다음 날 풀리고 알림함에 다시 뜸 | 로직 | 리마인더 › 루틴: 날짜가 넘어가면 체크가 풀림 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/reminder/todo_add_test.dart`

- 기능: 리마인더 추가: 투두
- 옮기기 전: `test/reminder_input_u_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 U: 리마인더 추가 화면(투두·루틴·복습)과 입력 화면 공통 틀

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 68 | 투두 이름만이면 기한 없는 투두, 노드는 고르면 저장 | 로직 | 리마인더 › 리마인더 추가: 투두 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 81 | 투두 기한을 넣으면 노드가 있어야 저장, 저장하면 바로 플래너 계획(일시) | 로직 | 리마인더 › 리마인더 추가: 투두 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/reminder/todo_done_stays_test.dart`

- 기능: 끝낸 투두는 목록에 남는다
- 옮기기 전: `test/am2_reviews_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AM2: 복습 세 종류(간격 / 일일 / 주간). 일일 목록·체크, 주간 요일·목록, 주간 놓침 → 안 함, 미루기 가능 범위, 설정, 알림함.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 17 | 끝낸 투두도 목록에 남는다(숨기기 버튼 없음) | 로직 | 리마인더 › 끝낸 투두는 목록에 남는다 | 뼈대:623, 뼈대:625, 뼈대:631, 뼈대:606, decisions.md:106, decisions.md:107 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/reminder/todo_to_plan_test.dart`

- 기능: 투두 기한 → 플래너 계획
- 옮기기 전: `test/audit_stage5_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사(spec/audit_gemini_1207.md) 5단계: 데이터 정합성 재현 테스트

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 15 | 투두 ↔ 플래너 계획 기한 창에서 명칭·기간·노드로 계획을 만들고, 완료는 양쪽이 같음 | 로직 | 리마인더 › 투두 기한 → 플래너 계획 | 뼈대:609, 뼈대:359 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/settings/color_pairs_test.dart`

- 기능: 설정·트래커: 포모도로 색 쌍
- 옮기기 전: `test/settings_behavior_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 58 | 색 쌍: + 로 추가하면 선택, 기본 쌍은 × 없음, 직접 만든 쌍은 눌러 고치고 ×로 삭제 | 로직 | 설정 › 설정·트래커: 포모도로 색 쌍 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 120 | 색 계산: 휴식=서브, 2바퀴째·아우라는 흰색을 섞은 값, 기본 휴식 색 | 로직 | 설정 › 설정·트래커: 포모도로 색 쌍 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 148 | 트래커: 포모도로에서 팔레트로 색 시트, 누르면 적용·닫힘(측정 중 포함) | 로직 | 설정 › 설정·트래커: 포모도로 색 쌍 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/settings/day_start_change_keeps_past_test.dart`

- 기능: 하루 시작 시각을 바꿔도 지난 기록의 날짜는 그대로
- 옮기기 전: `test/audit_stage4_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 19 | 하루 시작 시각을 바꿔도 지난 기록의 날짜는 그대로 04:00일 때 02:30에 잰 기록은 어제, 00:00으로 바꾼 뒤에도 어제 | 로직 | 설정 › 하루 시작 시각을 바꿔도 지난 기록의 날짜는 그대로 | 뼈대:681 | 있음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/settings/day_start_wheel_test.dart`

- 기능: 하루 시작 시각 휠
- 옮기기 전: `test/wheel_ae_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AE: 시각 입력을 휠로. 하루 시작 시각은 나에게 맞추기·설정· 플래너 설정 세 곳이 같은 휠로 같은 값을 읽고 쓰고, 분은 1분 단위.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 61 | 플래너 설정: 휠을 끌어 04:00 → 04:37, 저장(이력 한 번) | 로직 | 설정 › 하루 시작 시각 휠 | decisions.md:43, decisions.md:57 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 74 | 끝에서 처음으로 이어서 돈다(59분 다음 00분) | 로직 | 설정 › 하루 시작 시각 휠 | decisions.md:43, decisions.md:57 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 85 | 키보드 입력: 오후·시·분, 범위 밖 분은 59로 | 로직 | 설정 › 하루 시작 시각 휠 | decisions.md:43, decisions.md:57 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 100 | 세 곳이 같은 하루 시작 시각을 보인다 | 로직 | 설정 › 하루 시작 시각 휠 | decisions.md:43, decisions.md:57 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/settings/default_timer_mode_test.dart`

- 기능: 설정: 반 칸 모양 이름, 타이머 기본 모드
- 옮기기 전: `test/az_decisions_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 7 | AZ-6 기본 모드: 카운트업으로 두면 다시 켤 때 스톱워치 칸 | 로직 | 설정 › 설정: 반 칸 모양 이름, 타이머 기본 모드 | 근거 못 찾음 | 있음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/settings/half_cell_names_and_mode_choices_test.dart`

- 기능: 설정: 반 칸 모양 이름, 기본 모드 고르기
- 옮기기 전: `test/az_decisions_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AZ: 12/9 결정 모음. AZ-1 ∞ 보기 고른 날은 프라임 바탕 + 흰 글자(테두리·굵은 글씨 없음), 오늘 원은 그대로. AZ-2 연·월 보기에서 날짜를 누르면 그날 작은 창(계획·기록·날짜 항목 + [일 보기]). AZ-3 날짜 항목 시각 없음(calendar_marks 테스트·마이그레이션 테스트). AZ-6 설정 타이머 '기본 모드': 앱을 켤 때 트래커가 그 방식으로 열림. AZ-7 ∞ 보기 반 칸 모양 이름: 3칸 / 세로 / 대각. AZ-8 나에게 맞추기 측정 방식에는 '지금 정하는 것' 상자가 없다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 21 | AZ-7·AZ-6 설정: 반 칸 모양 이름, 기본 모드 고르기 | 로직 | 설정 › 설정: 반 칸 모양 이름, 기본 모드 고르기 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/settings/motivation_hint_test.dart`

- 기능: 동기부여 문구 입력칸 힌트
- 옮기기 전: `test/motivation_hint_ax_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AX: 동기부여 문구 입력칸(설정·나에게 맞추기 8/8) 힌트는 같은 회색 한 줄 "노력하기로 한 이유를 적어주세요". '예:' 힌트 없음.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 23 | 힌트 문장은 하나, 예시·인용 없음 | 로직 | 설정 › 동기부여 문구 입력칸 힌트 | decisions.md:65 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 35 | 320: 설정·나에게 맞추기 8/8 힌트가 같은 한 줄 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 1280: 설정·나에게 맞추기 8/8 힌트가 같은 한 줄) | 그리기 | 설정 › 동기부여 문구 입력칸 힌트 | decisions.md:65 | 없음 | 있음 | 없음 | 있음 | 통과 4 |

## `test/logic/settings/motivation_save_test.dart`

- 기능: 설정: 동기부여 문구 저장
- 옮기기 전: `test/settings_behavior_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 50 | 동기부여 문구는 저장을 눌러야 반영되고 4번째 줄은 들어가지 않는다 | 로직 | 설정 › 설정: 동기부여 문구 저장 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/settings/motivation_text_default_test.dart`

- 기능: 동기부여 문구: 기본은 빈 값
- 옮기기 전: `test/motivation_empty_ap_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AP: 동기부여 문구 기본값은 빈 값. 비어 있으면 대시보드 띠가 없고, 문구를 넣으면 보인다. 입력칸에는 '예: …' 힌트만.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 19 | 처음 상태의 문구는 빈 값, 띠 보이기는 켜짐 | 로직 | 설정 › 동기부여 문구: 기본은 빈 값 | decisions.md:65 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 25 | 처음에는 대시보드 띠 없음, 문구를 넣으면 보이고 비우면 다시 없음 | 로직 | 설정 › 동기부여 문구: 기본은 빈 값 | decisions.md:65 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 44 | 나에게 맞추기 마지막 단계: 줄마다 힌트, 비우면 미리보기 띠 없음 | 로직 | 설정 › 동기부여 문구: 기본은 빈 값 | decisions.md:65 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/settings/removed_speed_chip_and_tutorial_replay_test.dart`

- 기능: 설정: 타이머 배속 칩·튜토리얼 다시 보기 항목 없음
- 옮기기 전: `test/settings_behavior_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 43 | 타이머 배속 전환 칩과 튜토리얼 다시 보기 항목이 없다 | 로직 | 설정 › 설정: 타이머 배속 칩·튜토리얼 다시 보기 항목 없음 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/settings/review_intervals_test.dart`

- 기능: 설정: 복습 간격, 미루기 제한
- 옮기기 전: `test/settings_behavior_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 55 | 복습 간격: 숫자 입력 + 추가, 다 지우면 안내 문구, 간격 없이 복습 등록 | 로직 | 설정 › 설정: 복습 간격, 미루기 제한 | decisions.md:44, decisions.md:47 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/settings/review_settings_test.dart`

- 기능: 복습 설정: 주간 요일, 알림 시각
- 옮기기 전: `test/am2_reviews_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AM2: 복습 세 종류(간격 / 일일 / 주간). 일일 목록·체크, 주간 요일·목록, 주간 놓침 → 안 함, 미루기 가능 범위, 설정, 알림함.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 19 | 설정: 주간 복습 요일·일일·주간 알림 시각, 다시 켜도 남음 | 로직 | 설정 › 복습 설정: 주간 요일, 알림 시각 | 뼈대:623, 뼈대:625, 뼈대:631, 뼈대:606, decisions.md:106, decisions.md:107 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/settings/timer_defaults_test.dart`

- 기능: 설정: 타이머 기본값 입력
- 옮기기 전: `test/settings_behavior_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 64 | 타이머 기본값: 숫자 입력칸, 휠·−/+ 없음, 범위 밖은 최소·최대로 | 둘 다 | 설정 › 설정: 타이머 기본값 입력 | decisions.md:44, decisions.md:47 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/settings/top_chips_test.dart`

- 기능: 설정 상단 칩
- 옮기기 전: `test/settings_behavior_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 설정·나에게 맞추기 동작 검사 (2026-12-06 사용자 지시 반영분)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 51 | 설정 상단 칩: 들어가면 폭 전체에 펼치고, 모자라면 한 줄 가로 스크롤 | 그리기 | 설정 › 설정 상단 칩 | CLAUDE.md:48 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/settings/week_start_day_test.dart`

- 기능: 주 시작 요일 설정
- 옮기기 전: `test/audit_stage4_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 19 | 주 시작 요일·나에게 맞추기 일요일 시작: 주 보기와 통계의 이번 주가 일요일부터 | 로직 | 설정 › 주 시작 요일 설정 | 뼈대:684 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 34 | 주 시작 요일·나에게 맞추기 나에게 맞추기에서 고른 값으로 설정을 열어도 멈추지 않음 | 로직 | 설정 › 주 시작 요일 설정 | 뼈대:684 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/tracker/app_clock_realtime_test.dart`

- 기능: 앱 시계: 쉬는 동안에도 실제 시계를 따름
- 옮기기 전: `test/audit_stage1_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 11 | #1 쉬는 동안에도 앱 시계는 실제 시계대로 측정 없이 2분 켜 두면 지금이 2분 흐름 | 로직 | 트래커 › 앱 시계: 쉬는 동안에도 실제 시계를 따름 | CLAUDE.md:63 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 21 | #1 쉬는 동안에도 앱 시계는 실제 시계대로 켜 두고 12분 뒤 시작하면 시작 시각이 지금 | 로직 | 트래커 › 앱 시계: 쉬는 동안에도 실제 시계를 따름 | CLAUDE.md:63 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 31 | #1 쉬는 동안에도 앱 시계는 실제 시계대로 10분 일시정지 뒤 다시 시작: 쉰 10분은 측정에서 빠짐 | 로직 | 트래커 › 앱 시계: 쉬는 동안에도 실제 시계를 따름 | 뼈대:288, CLAUDE.md:63 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/tracker/background_elapsed_test.dart`

- 기능: 측정: 백그라운드에 있던 시간 반영
- 옮기기 전: `test/measurement_rules_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 95 | 백그라운드: 쉬는 동안의 시간이 반영됨 스톱워치 30분: 복귀 즉시 1800초 | 로직 | 트래커 › 측정: 백그라운드에 있던 시간 반영 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 106 | 백그라운드: 쉬는 동안의 시간이 반영됨 시험: 경계를 두 번 지나도 각 단계는 경계 시각에 시작 | 로직 | 트래커 › 측정: 백그라운드에 있던 시간 반영 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 129 | 백그라운드: 쉬는 동안의 시간이 반영됨 시험: 끝날 시각을 지나 돌아오면 결과 창, 끝은 마지막 경계 시각 | 로직 | 트래커 › 측정: 백그라운드에 있던 시간 반영 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/tracker/cancel_button_back_icon_test.dart`

- 기능: 트래커: 취소 버튼은 뒤로가기 아이콘
- 옮기기 전: `test/tracker_skeleton_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 53 | 2026-12-08 트래커 취소 버튼은 뒤로가기 아이콘 | 로직 | 트래커 › 트래커: 취소 버튼은 뒤로가기 아이콘 | CLAUDE.md:52, CLAUDE.md:53, CLAUDE.md:54 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/tracker/clock_fits_cell_test.dart`

- 기능: 시험 원·포모도로 원판: 칸 안에 그림
- 옮기기 전: `test/clock_fit_ac_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 AC: 시험 원·포모도로 원판은 선 두께·눈금·아우라까지 칸 안에 그린다(칸 밖으로 나가면 쪽 넘기기 칸에 평평하게 잘린다).

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 79 | 시험 원(선 두께 포함)은 칸 안: Size(300.0, 300.0) … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 시험 원(선 두께 포함)은 칸 안: Size(800.0, 500.0)) | 그리기 | 트래커 › 시험 원·포모도로 원판: 칸 안에 그림 | CLAUDE.md:24 | 없음 | 없음 | 없음 | 있음 | 통과 4 |
| 95 | 포모도로 원판(눈금·아우라 포함)은 칸 안: Size(300.0, 300.0) … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 포모도로 원판(눈금·아우라 포함)은 칸 안: Size(800.0, 500.0)) | 그리기 | 트래커 › 시험 원·포모도로 원판: 칸 안에 그림 | CLAUDE.md:24 | 없음 | 없음 | 없음 | 있음 | 통과 4 |

## `test/logic/tracker/crash_recovery_test.dart`

- 기능: 측정: 앱이 죽은 뒤 다시 열 때 복구
- 옮기기 전: `test/audit_stage4_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 26 | 앱이 죽으면 다시 열 때 기록을 고치게 물어봄 앱이 죽고 3시간 뒤 열기 / 앱이 죽으면 다시 열 때 기록을 고치게 물어봄 기기를 다시 켠 뒤 열기 | 로직 | 트래커 › 측정: 앱이 죽은 뒤 다시 열 때 복구 | 뼈대:689 | 판정 없음(judgments.json 에 없음) | 판정 없음(judgments.json 에 없음) | 판정 없음(judgments.json 에 없음) | 판정 없음(judgments.json 에 없음) | 통과 2 |
| 55 | 앱이 죽으면 다시 열 때 기록을 고치게 물어봄 일시정지한 측정은 그대로 이어짐 | 로직 | 트래커 › 측정: 앱이 죽은 뒤 다시 열 때 복구 | 뼈대:689 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 71 | 앱이 죽으면 다시 열 때 기록을 고치게 물어봄 시험 중 앱이 죽음: 지금 과목이 앱이 죽은 기록 | 로직 | 트래커 › 측정: 앱이 죽은 뒤 다시 열 때 복구 | 뼈대:689 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/tracker/dial_stars_test.dart`

- 기능: 포모도로 원판: 별과 눈금
- 옮기기 전: `test/tracker_controls_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 5 | 원판: 별은 눈금 자리 위, 별 바깥 끝 = 눈금 바깥 끝, 칸 맞춤이면 눈금 지름 = 칸 | 로직 | 트래커 › 포모도로 원판: 별과 눈금 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/tracker/exam_leave_block_test.dart`

- 기능: 시험 중: 트래커 밖으로 나가지 않음
- 옮기기 전: `test/leave_block_j5_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 J-5: 시험 중에는 내비게이션(하단 내비·레일·서랍·전체 메뉴)과 뒤로가기로 트래커 밖에 나가지 않는다. 앱 바·화면 안 바로가기는 열려 있다. 포모도로·스톱워치는 나가도 측정이 이어지고, 돌아오면 측정 칸이 열린다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 36 | 시험 중 하단 내비 → 트래커 그대로, 스낵바 | 로직 | 트래커 › 시험 중: 트래커 밖으로 나가지 않음 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 47 | 시험 중 notifier로 옮겨도 막힌다(전체 메뉴·딥 이동 공통) | 로직 | 트래커 › 시험 중: 트래커 밖으로 나가지 않음 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 59 | 시험 중 뒤로가기 → 그대로, 스낵바 | 로직 | 트래커 › 시험 중: 트래커 밖으로 나가지 않음 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 70 | 시험 중에도 열리는 것: 알림·프로필·타이머 설정 페이지, 기록의 플래너 바로가기 | 로직 | 트래커 › 시험 중: 트래커 밖으로 나가지 않음 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 96 | 포모도로 중 하단 내비 → 옮겨지고, 돌아오면 측정이 이어짐 | 로직 | 트래커 › 시험 중: 트래커 밖으로 나가지 않음 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/tracker/exam_running_template_removed_test.dart`

- 기능: 시험: 진행 중 템플릿이 없어져도 이어짐
- 옮기기 전: `test/audit_stage4_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 16 | 진행 중 시험의 템플릿이 없어져도 진행 중 시험은 시작할 때의 템플릿으로 감(목록에 없어도) | 로직 | 트래커 › 시험: 진행 중 템플릿이 없어져도 이어짐 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 37 | 진행 중 시험의 템플릿이 없어져도 시험 전체 화면이 그려지고 끝까지 감 | 로직 | 트래커 › 시험: 진행 중 템플릿이 없어져도 이어짐 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/tracker/exam_skip_subject_test.dart`

- 기능: 시험: 과목 넘기기 확인, 가운데 버튼
- 옮기기 전: `test/exam_skip_j3_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 J-3·J-4: 시험 과목 넘기기는 확인 창을 거친다(전체화면도 같은 창). 가운데 큰 버튼은 일시정지 모양(동작은 이 과목 끝내기).

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 46 | 일반 화면: 넘기기 → 취소면 단계 그대로 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 전체화면: 넘기기 → 취소면 단계 그대로) | 로직 | 트래커 › 시험: 과목 넘기기 확인, 가운데 버튼 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 2 |
| 63 | 일반 화면: 넘기기 → 넘기기면 다음 단계 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: 전체화면: 넘기기 → 넘기기면 다음 단계) | 로직 | 트래커 › 시험: 과목 넘기기 확인, 가운데 버튼 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 2 |
| 75 | 마지막 과목은 시험을 마칠지 묻는다 | 로직 | 트래커 › 시험: 과목 넘기기 확인, 가운데 버튼 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 90 | J-4 일반 화면: 과목 중 가운데 버튼은 일시정지 모양 … (같은 선언이 이름만 바꿔 2번 돈다. 마지막: J-4 전체화면: 과목 중 가운데 버튼은 일시정지 모양) | 로직 | 트래커 › 시험: 과목 넘기기 확인, 가운데 버튼 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 2 |

## `test/logic/tracker/exam_subject_start_times_test.dart`

- 기능: 시험: 과목마다 실제 시작 시각으로 기록
- 옮기기 전: `test/audit_stage1_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사(spec/audit_gemini_1207.md) 1단계: 시간·측정 기록 P0 재현 테스트

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 17 | #4 시험 과목마다 실제 시작 시각 끝까지 치른 시험: 과목 기록이 단계 시작 시각에, 세션 머리는 전체 범위 | 로직 | 트래커 › 시험: 과목마다 실제 시작 시각으로 기록 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/tracker/exam_tab_test.dart`

- 기능: 시험 칸: 취소, 앱 바, 템플릿 고르기
- 옮기기 전: `test/tracker_skeleton_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 52 | 시험 칸 취소: 확인 창에서 버리면 기록·결과 창 없이 끝 | 로직 | 트래커 › 시험 칸: 취소, 앱 바, 템플릿 고르기 | CLAUDE.md:52, CLAUDE.md:53, CLAUDE.md:54 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 74 | 시험 칸 시험 중에도 앱 바는 트래커, 뒤로가기 없음 | 로직 | 트래커 › 시험 칸: 취소, 앱 바, 템플릿 고르기 | CLAUDE.md:52, CLAUDE.md:53, CLAUDE.md:54 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 84 | 시험 칸 템플릿 고르기: 종합과 과목별 사이에 구분선과 제목, 고르면 시작 | 둘 다 | 트래커 › 시험 칸: 취소, 앱 바, 템플릿 고르기 | CLAUDE.md:52, CLAUDE.md:53, CLAUDE.md:54 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/tracker/exam_template_kind_storage_test.dart`

- 기능: 시험 템플릿 종류: 저장 값
- 옮기기 전: `test/measurement_rules_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 측정은 한 번에 하나 · 복원 · 백그라운드(2026-12-07 지시) - 세 칸 각각 측정 중: 나머지 두 칸으로 못 감, 기록은 열리고 돌아오면 측정 칸 - 측정 중 다른 측정 시작(시험·대시보드 습관·다른 타이머) 막힘, 원래 측정 그대로 - 저장 → 다시 열기: 측정과 측정 칸 복원(시험은 단계·랩까지) - 백그라운드: 쉬는 동안의 시간이 그대로 반영, 시험은 경계 시각으로 따라잡음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 18 | 시험 템플릿 종류: 저장 값은 예전 문자열 그대로 | 로직 | 트래커 › 시험 템플릿 종류: 저장 값 | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/tracker/exam_timeline_test.dart`

- 기능: 시험: 타임라인 표시 여부
- 옮기기 전: `test/exam_timeline_h4_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 H-4: 과목이 하나뿐인 시험은 타임라인을 그리지 않는다

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 29 | 과목 하나(쉬는 시간 포함 복합이어도): 타임라인 없음 | 로직 | 트래커 › 시험: 타임라인 표시 여부 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 43 | 과목 둘 이상: 타임라인 있음 | 로직 | 트래커 › 시험: 타임라인 표시 여부 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/tracker/fullscreen_clock_test.dart`

- 기능: 전체화면 시계: 크기 비율, 버튼 숨김
- 옮기기 전: `test/fullscreen_clock_ratio_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): spec/issues_1208.md G: 전체화면 시계는 화면 짧은 변 × 비율 하나(세로·가로·회전 같음)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 63 | 폰 세로 dial: 짧은 변의 0.85 … (같은 선언이 이름만 바꿔 32번 돈다. 마지막: 태블릿 가로 exam 회전: 짧은 변의 0.85) | 그리기 | 트래커 › 전체화면 시계: 크기 비율, 버튼 숨김 | CLAUDE.md:24, 뼈대:231 | 없음 | 있음 | 없음 | 있음 | 통과 32 |
| 83 | 버튼은 시계 위에 떠 있고 자동으로 숨었다가 탭하면 다시 보인다 | 로직 | 트래커 › 전체화면 시계: 크기 비율, 버튼 숨김 | CLAUDE.md:24, 뼈대:231 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/tracker/fullscreen_rotate_dial_test.dart`

- 기능: 전체화면 타이머: 돌리면 원판 크기를 다시 맞춤
- 옮기기 전: `test/audit_stage6_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 9 | 전체화면 타이머를 돌리면 원판 크기를 돌린 뒤의 칸에 맞춤(세로 폰을 눕힘) | 그리기 | 트래커 › 전체화면 타이머: 돌리면 원판 크기를 다시 맞춤 | CLAUDE.md:24 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/tracker/log_list_sort_test.dart`

- 기능: 트래커 기록: 노드별 합계·시간순, 정렬
- 옮기기 전: `test/tracker_skeleton_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 트래커 정리 묶음(2026-12-07 지시) - 기록 노드별 합계·시간순: 기록 0/1/30개 × 정렬, 마우스 이동에도 오류 없음 - 셸: 본문은 화면 끝까지, 인셋은 누르는 요소만 피함 - 공통 골격: 세 칸의 대상 칸·옵션 줄·조작 버튼 위치·크기 같음, 시계가 본문 높이를 채움 - 결과 창: 가운데 팝업, 버튼 고정(과목 6개·구간 50개), 시험 취소는 기록 없이

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 99 | 트래커 기록: 노드별 합계·시간순, 기록 0/1/30개, 정렬, 마우스 이동 기록 0개 · 시간순 최근 순 → 노드별 합계(많은 순·적은 순) … (같은 선언이 이름만 바꿔 9번 돈다. 마지막: 트래커 기록: 노드별 합계·시간순, 기록 0/1/30개, 정렬, 마우스 이동 기록 30개 · 시간순 긴 순 → 노드별 합계(많은 순·적은 순)) | 로직 | 트래커 › 트래커 기록: 노드별 합계·시간순, 정렬 | CLAUDE.md:52, CLAUDE.md:53, CLAUDE.md:54 | 없음 | 있음 | 없음 | 있음 | 통과 9 |

## `test/logic/tracker/measured_time_registration_test.dart`

- 기능: 측정 시간: 등록 여부와 상관없이 한 번만
- 옮기기 전: `test/audit_stage1_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 15 | #2 측정 시간은 등록 여부와 상관없이 정확히 한 번 플래너에 등록 / #2 측정 시간은 등록 여부와 상관없이 정확히 한 번 등록 없이 넘기기 | 로직 | 트래커 › 측정 시간: 등록 여부와 상관없이 한 번만 | 근거 못 찾음 | 판정 없음(judgments.json 에 없음) | 판정 없음(judgments.json 에 없음) | 판정 없음(judgments.json 에 없음) | 판정 없음(judgments.json 에 없음) | 통과 2 |
| 54 | #2 측정 시간은 등록 여부와 상관없이 정확히 한 번 나중에 영역을 붙여 등록해도 시간이 그대로 | 로직 | 트래커 › 측정 시간: 등록 여부와 상관없이 한 번만 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/tracker/measurement_restore_test.dart`

- 기능: 측정: 저장 → 다시 열기 복원
- 옮기기 전: `test/measurement_rules_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 측정은 한 번에 하나 · 복원 · 백그라운드(2026-12-07 지시) - 세 칸 각각 측정 중: 나머지 두 칸으로 못 감, 기록은 열리고 돌아오면 측정 칸 - 측정 중 다른 측정 시작(시험·대시보드 습관·다른 타이머) 막힘, 원래 측정 그대로 - 저장 → 다시 열기: 측정과 측정 칸 복원(시험은 단계·랩까지) - 백그라운드: 쉬는 동안의 시간이 그대로 반영, 시험은 경계 시각으로 따라잡음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 95 | 저장 → 다시 열기: 측정과 측정 칸 복원 포모도로 / 저장 → 다시 열기: 측정과 측정 칸 복원 스톱워치 / 저장 → 다시 열기: 측정과 측정 칸 복원 시험 | 로직 | 트래커 › 측정: 저장 → 다시 열기 복원 | 뼈대:689 | 판정 없음(judgments.json 에 없음) | 판정 없음(judgments.json 에 없음) | 판정 없음(judgments.json 에 없음) | 판정 없음(judgments.json 에 없음) | 통과 3 |
| 117 | 저장 → 다시 열기: 측정과 측정 칸 복원 측정이 없는 저장본을 합치면 남아 있던 측정이 지워짐 | 로직 | 트래커 › 측정: 저장 → 다시 열기 복원 | 뼈대:689 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/tracker/measuring_target_test.dart`

- 기능: 측정 화면: 대상 칸, 옮기기, 고르기 창
- 옮기기 전: `test/hierarchy_timer_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 61 | 화면 측정 중에도 트래커에 계층별 시간 표시 없음, 시계·버튼 위치 그대로 | 로직 | 트래커 › 측정 화면: 대상 칸, 옮기기, 고르기 창 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 78 | 화면 측정 중 대상 칸: 지금 노드 자리에서 열고, 지금 → 앞으로 확인 후 옮김 | 로직 | 트래커 › 측정 화면: 대상 칸, 옮기기, 고르기 창 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 108 | 화면 설정에서 확인 창을 끄면 고르는 즉시 옮김(뼈대 설계: 끄면 묻지 않고 바로 적용) | 로직 | 트래커 › 측정 화면: 대상 칸, 옮기기, 고르기 창 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 134 | 화면 고르기 창 계획 연결 단계: 계획 막대만, 하드코딩된 오늘 할 일은 없음 | 로직 | 트래커 › 측정 화면: 대상 칸, 옮기기, 고르기 창 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 153 | 화면 고르기 창: 하위 칩(하위 개수)로 내려가 중간 노드 확정 | 로직 | 트래커 › 측정 화면: 대상 칸, 옮기기, 고르기 창 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/tracker/monotonic_clock_test.dart`

- 기능: 측정: 기기 시각을 바꿔도 경과는 그대로
- 옮기기 전: `test/audit_stage4_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 25 | 단조 시계: 기기 시각을 바꿔도 경과는 그대로 측정 중 기기 시각을 1시간 뒤로: 15분은 15분, 끝은 지금 벽시계 | 로직 | 트래커 › 측정: 기기 시각을 바꿔도 경과는 그대로 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 44 | 단조 시계: 기기 시각을 바꿔도 경과는 그대로 일시정지 중 시각을 뒤로 돌려도 쉰 시간이 음수가 되지 않음 | 로직 | 트래커 › 측정: 기기 시각을 바꿔도 경과는 그대로 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/tracker/multi_segment_session_test.dart`

- 기능: 측정: 여러 구간 세션의 계획·등록
- 옮기기 전: `test/audit_stage4_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 19 | 여러 구간 세션 측정 중 계획을 옮기면 구간마다 그 계획의 제목 | 로직 | 트래커 › 측정: 여러 구간 세션의 계획·등록 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 40 | 여러 구간 세션 마지막 구간만 대상이 없어도 플래너에 등록할 수 있음(앞 구간만 등록) | 로직 | 트래커 › 측정: 여러 구간 세션의 계획·등록 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/tracker/node_segments_test.dart`

- 기능: 측정: 한 번에 노드 하나, 구간, 상위 시간
- 옮기기 전: `test/hierarchy_timer_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 62 | 측정·구간 중간 노드(수학)를 잼: 기록 구간 하나가 그 노드 | 로직 | 트래커 › 측정: 한 번에 노드 하나, 구간, 상위 시간 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 81 | 측정·구간 노드를 바꾸면 구간이 끊기고 바로 이어짐, 상위 계층 기록은 저장 안 함 | 로직 | 트래커 › 측정: 한 번에 노드 하나, 구간, 상위 시간 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 108 | 측정·구간 이 계층만 멈추면 재는 노드를 부모로 옮겨 계속 잼 | 로직 | 트래커 › 측정: 한 번에 노드 하나, 구간, 상위 시간 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 123 | 측정·구간 위 계층을 멈추면 그 아래까지 빠지고, 루트를 멈추면 측정 끝 | 로직 | 트래커 › 측정: 한 번에 노드 하나, 구간, 상위 시간 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 138 | 측정·구간 상위 합산 = 자손 구간 합(계층별 시간) | 로직 | 트래커 › 측정: 한 번에 노드 하나, 구간, 상위 시간 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 168 | 측정·구간 일시정지는 구간을 닫고, 다시 시작하면 같은 노드로 새 구간 | 로직 | 트래커 › 측정: 한 번에 노드 하나, 구간, 상위 시간 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 187 | 측정·구간 측정 중 노드를 옮겨도 집중·휴식 시간은 시작할 때 값 | 로직 | 트래커 › 측정: 한 번에 노드 하나, 구간, 상위 시간 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 198 | 측정·구간 결과 창에서 대상을 고르면: 여러 노드를 쟀으면 노드 없던 구간에만 | 로직 | 트래커 › 측정: 한 번에 노드 하나, 구간, 상위 시간 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/tracker/node_timer_inherit_test.dart`

- 기능: 포모도로 시간: 중간 노드 값을 아래 대상이 물려받음
- 옮기기 전: `test/audit_stage5_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사(spec/audit_gemini_1207.md) 5단계: 데이터 정합성 재현 테스트

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 17 | 중간 노드 포모도로 시간 구조 편집에 중간 노드 줄이 있고, 정한 값을 그 아래 대상이 물려받음 | 로직 | 트래커 › 포모도로 시간: 중간 노드 값을 아래 대상이 물려받음 | 근거 못 찾음 | 있음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/tracker/number_style_sheet_test.dart`

- 기능: 숫자 표시 시트: 가로 폰
- 옮기기 전: `test/tracker_controls_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 트래커 조작 버튼·결과 창 중 칸 전환·가로 폰 시트(2026-12-07 지시) - 버튼: [취소][시작·일시정지][정지], 취소·정지는 측정 중에만. 취소는 확인 창 뒤 버림. - 측정 결과 창이 떠 있으면 트래커 칸을 바꾸지 못함(모든 칸 같은 규칙). - 스톱워치 시계와 구간 목록 사이에 계층별 시간 없음, 미니 탭 캡슐에 그림자 없음.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 54 | 가로 폰 숫자 표시 시트: 견본 세 개가 가로 한 줄 | 그리기 | 트래커 › 숫자 표시 시트: 가로 폰 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/tracker/one_measurement_at_a_time_test.dart`

- 기능: 측정: 한 번에 하나, 측정 중 칸 이동
- 옮기기 전: `test/measurement_rules_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 90 | 측정 중에는 그 칸에만 머묾 포모도로 측정 중: 다른 두 칸 막힘, 기록은 열리고 돌아오면 측정 칸 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 측정 중에는 그 칸에만 머묾 시험 측정 중: 다른 두 칸 막힘, 기록은 열리고 돌아오면 측정 칸) | 로직 | 트래커 › 측정: 한 번에 하나, 측정 중 칸 이동 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 3 |
| 123 | 측정 중에는 그 칸에만 머묾 측정이 없으면 기록에서 돌아갈 때 마지막으로 보던 칸 | 로직 | 트래커 › 측정: 한 번에 하나, 측정 중 칸 이동 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 133 | 측정 중 다른 측정 시작 막힘 일반 타이머 측정 중: 시험 시작 막힘, 측정 그대로 | 로직 | 트래커 › 측정: 한 번에 하나, 측정 중 칸 이동 | 뼈대:287 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 145 | 측정 중 다른 측정 시작 막힘 결과 창이 떠 있으면 새 측정도 막힘 | 로직 | 트래커 › 측정: 한 번에 하나, 측정 중 칸 이동 | 뼈대:287 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 158 | 측정 중 다른 측정 시작 막힘 일반 타이머와 시험이 동시에 있는 상태는 만들 수 없음(assert) | 로직 | 트래커 › 측정: 한 번에 하나, 측정 중 칸 이동 | 뼈대:287 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/tracker/picker_new_node_test.dart`

- 기능: 대상 고르기 창: + 로 새 노드
- 옮기기 전: `test/audit_stage5_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 7 | 고르기 창 새 노드 깊은 노드에서 + 로 만들면 그 노드 바로 아래 | 로직 | 트래커 › 대상 고르기 창: + 로 새 노드 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/tracker/pomodoro_break_not_recorded_test.dart`

- 기능: 포모도로: 휴식은 기록하지 않음
- 옮기기 전: `test/audit_stage1_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 11 | #3 포모도로 사이클의 휴식은 기록하지 않음 집중 25 → 휴식 5 → 집중 2분에 멈춤: 구간 두 개, 합 27분 | 로직 | 트래커 › 포모도로: 휴식은 기록하지 않음 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 35 | #3 포모도로 사이클의 휴식은 기록하지 않음 휴식 중에 일시정지해도 휴식은 빠짐 | 로직 | 트래커 › 포모도로: 휴식은 기록하지 않음 | 뼈대:288 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 56 | #3 포모도로 사이클의 휴식은 기록하지 않음 휴식 끔은 휴식이 없어 구간 하나 | 로직 | 트래커 › 포모도로: 휴식은 기록하지 않음 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/logic/tracker/pomodoro_controls_test.dart`

- 기능: 포모도로 조작 버튼: 취소·시작·정지
- 옮기기 전: `test/tracker_controls_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 트래커 조작 버튼·결과 창 중 칸 전환·가로 폰 시트(2026-12-07 지시) - 버튼: [취소][시작·일시정지][정지], 취소·정지는 측정 중에만. 취소는 확인 창 뒤 버림. - 측정 결과 창이 떠 있으면 트래커 칸을 바꾸지 못함(모든 칸 같은 규칙). - 스톱워치 시계와 구간 목록 사이에 계층별 시간 없음, 미니 탭 캡슐에 그림자 없음.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 79 | 순서: 취소 · 시작 · 정지, 측정 전에는 취소·정지 꺼짐 | 로직 | 트래커 › 포모도로 조작 버튼: 취소·시작·정지 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 2 |
| 102 | 취소: 확인 창에서 계속 측정이면 그대로, 버리기면 기록·결과 창 없이 끝 | 로직 | 트래커 › 포모도로 조작 버튼: 취소·시작·정지 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 2 |
| 129 | 정지: 결과 창이 뜨고, 떠 있는 동안 다른 칸(시험·기록 포함)으로 못 감 | 로직 | 트래커 › 포모도로 조작 버튼: 취소·시작·정지 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 2 |

## `test/logic/tracker/pomodoro_remaining_calc_test.dart`

- 기능: 포모도로 칸: 남은 시간 계산
- 옮기기 전: `test/tracker_tabs_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 28 | 포모도로 칸 계산: 원판과 카운트다운은 같은 규격 휴식 켬: 집중 중에는 집중 남은 시간 | 로직 | 트래커 › 포모도로 칸: 남은 시간 계산 | 뼈대:227 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 35 | 포모도로 칸 계산: 원판과 카운트다운은 같은 규격 휴식 켬: 휴식 중에는 휴식 남은 시간 | 로직 | 트래커 › 포모도로 칸: 남은 시간 계산 | 뼈대:227 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 41 | 포모도로 칸 계산: 원판과 카운트다운은 같은 규격 휴식 켬: 다음 사이클 집중으로 돌아옴 | 로직 | 트래커 › 포모도로 칸: 남은 시간 계산 | 뼈대:227 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 47 | 포모도로 칸 계산: 원판과 카운트다운은 같은 규격 휴식 끔: 지금 바퀴(집중+휴식 30분)의 남은 시간 | 로직 | 트래커 › 포모도로 칸: 남은 시간 계산 | 뼈대:227 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 53 | 포모도로 칸 계산: 원판과 카운트다운은 같은 규격 시작 전에는 집중 길이(휴식 켬) / 바퀴 길이(휴식 끔) | 로직 | 트래커 › 포모도로 칸: 남은 시간 계산 | 뼈대:227 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 58 | 포모도로 칸 계산: 원판과 카운트다운은 같은 규격 스톱워치는 지난 시간 | 로직 | 트래커 › 포모도로 칸: 남은 시간 계산 | 뼈대:227 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/logic/tracker/result_sheet_buttons_test.dart`

- 기능: 측정 결과 창: 버튼이 보임
- 옮기기 전: `test/tracker_skeleton_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 82 | 결과 창: 버튼이 보이고 overflow 없음 780x360: 시험 과목 6개(바로 멈춤) … (같은 선언이 이름만 바꿔 8번 돈다. 마지막: 결과 창: 버튼이 보이고 overflow 없음 320x640: 시험 과목 6개(모두 끝까지 씀)) | 그리기 | 트래커 › 측정 결과 창: 버튼이 보임 | CLAUDE.md:52, CLAUDE.md:53, CLAUDE.md:54 | 없음 | 있음 | 없음 | 있음 | 통과 8 |
| 111 | 결과 창: 버튼이 보이고 overflow 없음 780x360: 스톱워치 구간 50개 … (같은 선언이 이름만 바꿔 4번 돈다. 마지막: 결과 창: 버튼이 보이고 overflow 없음 320x640: 스톱워치 구간 50개) | 그리기 | 트래커 › 측정 결과 창: 버튼이 보임 | CLAUDE.md:52, CLAUDE.md:53, CLAUDE.md:54 | 없음 | 있음 | 없음 | 있음 | 통과 4 |

## `test/logic/tracker/result_sheet_inset_test.dart`

- 기능: 측정 결과 창: 버튼은 아래 인셋 밖
- 옮기기 전: `test/audit_stage6_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 7 | 측정 결과 창 버튼은 아래 인셋(홈 표시줄) 밖 | 그리기 | 트래커 › 측정 결과 창: 버튼은 아래 인셋 밖 | CLAUDE.md:53, CLAUDE.md:54 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/tracker/result_sheet_plans_test.dart`

- 기능: 측정 결과 창: 계획 체크, 계층별 시간
- 옮기기 전: `test/hierarchy_timer_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 62 | 화면 결과 창: 계획 없는 대상이면 계획 체크가 안 뜨고, 고를 때 연결한 계획만 기록에 | 로직 | 트래커 › 측정 결과 창: 계획 체크, 계층별 시간 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 94 | 화면 결과 창 계층별 시간, 기록 탭은 세션 머리 줄 아래 구간 | 로직 | 트래커 › 측정 결과 창: 계획 체크, 계층별 시간 | 뼈대:287, 뼈대:288, 뼈대:289, 뼈대:301, 뼈대:304, 뼈대:306 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/tracker/result_sheet_restore_test.dart`

- 기능: 측정 결과 창: 앱을 다시 열면 다시 뜸
- 옮기기 전: `test/audit_stage1_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 12 | #5 결과 창은 저장되고 다시 열면 다시 뜸 시험이 끝나 결과 창이 뜬 채 앱이 꺼짐 → 다시 열면 결과 창, 저장하면 기록 | 로직 | 트래커 › 측정 결과 창: 앱을 다시 열면 다시 뜸 | 뼈대:689 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 47 | #5 결과 창은 저장되고 다시 열면 다시 뜸 일반 측정 결과 창(구간·구간 이름 포함)도 다시 열면 그대로 | 로직 | 트래커 › 측정 결과 창: 앱을 다시 열면 다시 뜸 | 뼈대:689 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/tracker/skeleton_slots_same_places_test.dart`

- 기능: 트래커 공통 골격: 세 칸의 자리
- 옮기기 전: `test/tracker_skeleton_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 62 | 공통 골격: 세 칸의 자리 같음 780x360: 대상·옵션·조작·시계 칸 위치·크기 같음 … (같은 선언이 이름만 바꿔 3번 돈다. 마지막: 공통 골격: 세 칸의 자리 같음 390x844: 대상·옵션·조작·시계 칸 위치·크기 같음) | 그리기 | 트래커 › 트래커 공통 골격: 세 칸의 자리 | CLAUDE.md:52, CLAUDE.md:53, CLAUDE.md:54 | 없음 | 있음 | 없음 | 있음 | 통과 3 |

## `test/logic/tracker/stopwatch_laps_test.dart`

- 기능: 스톱워치: 구간 기록·목록
- 옮기기 전: `test/tracker_tabs_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 45 | 스톱워치 세로: 숫자 → 버튼 → 구간 기록 → 구간 목록(남는 높이) | 그리기 | 트래커 › 스톱워치: 구간 기록·목록 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |
| 73 | 스톱워치 구간 55개: 최신이 맨 아래, 목록 안에서만 스크롤, 숫자·버튼 그대로 | 둘 다 | 트래커 › 스톱워치: 구간 기록·목록 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 131 | 스톱워치: 구간 기록·이름, 결과 창에서 고치고 기록에 저장 | 로직 | 트래커 › 스톱워치: 구간 기록·목록 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/tracker/stopwatch_no_level_times_test.dart`

- 기능: 스톱워치: 계층별 시간 없음
- 옮기기 전: `test/tracker_controls_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 트래커 조작 버튼·결과 창 중 칸 전환·가로 폰 시트(2026-12-07 지시) - 버튼: [취소][시작·일시정지][정지], 취소·정지는 측정 중에만. 취소는 확인 창 뒤 버림. - 측정 결과 창이 떠 있으면 트래커 칸을 바꾸지 못함(모든 칸 같은 규칙). - 스톱워치 시계와 구간 목록 사이에 계층별 시간 없음, 미니 탭 캡슐에 그림자 없음.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 55 | 스톱워치: 측정 중에도 시계와 구간 목록 사이에 계층별 시간 없음 | 로직 | 트래커 › 스톱워치: 계층별 시간 없음 | 근거 못 찾음 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/tracker/tab_lock_while_measuring_test.dart`

- 기능: 측정 중: 다른 측정 칸으로 못 감
- 옮기기 전: `test/tracker_tabs_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 51 | 측정 중에는 다른 측정 칸(스톱워치·시험)으로 못 감, 기록은 감 | 로직 | 트래커 › 측정 중: 다른 측정 칸으로 못 감 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/tracker/tracker_break_toggle_and_combined_exam_test.dart`

- 기능: 트래커 화면 배치: 시계 크기, 목차줄, 휴식 토글, 복합 시험
- 옮기기 전: `test/tracker_skeleton_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 55 | 2026-12-08 트래커 포모도로 휴식 토글: 켬·끔, 측정 중에는 안 바뀜 | 둘 다 | 트래커 › 트래커 화면 배치: 시계 크기, 목차줄, 휴식 토글, 복합 시험 | CLAUDE.md:52, CLAUDE.md:53, CLAUDE.md:54 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 86 | 2026-12-08 트래커 복합 시험: 타임라인(지금 단계 강조)·전체 진행, 막대 = 숫자 폭, 원으로 넘김 | 둘 다 | 트래커 › 트래커 화면 배치: 시계 크기, 목차줄, 휴식 토글, 복합 시험 | CLAUDE.md:52, CLAUDE.md:53, CLAUDE.md:54 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/tracker/tracker_capsule_tabs_and_dial_countdown_test.dart`

- 기능: 트래커 칸과 보기 캡슐
- 옮기기 전: `test/tracker_tabs_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 52 | 위 캡슐은 포모도로 \| 스톱워치 \| 시험 \| 기록 | 로직 | 트래커 › 트래커 칸과 보기 캡슐 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 65 | 포모도로 칸: 측정 중 원판 ↔ 카운트다운, 측정은 그대로 | 로직 | 트래커 › 트래커 칸과 보기 캡슐 | 뼈대:227 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/logic/tracker/tracker_safe_area_result_buttons_test.dart`

- 기능: 트래커: 안전 영역
- 옮기기 전: `test/tracker_skeleton_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 57 | 안전 영역: 아래 인셋 21·왼쪽 인셋 47 780x360: 결과 창 버튼은 아래 인셋 밖 | 그리기 | 트래커 › 트래커: 안전 영역 | CLAUDE.md:52, CLAUDE.md:53, CLAUDE.md:54 | 없음 | 있음 | 없음 | 있음 | 통과 1 |

## `test/logic/tracker/view_swipe_test.dart`

- 기능: 트래커 보기 스와이프
- 옮기기 전: `test/tracker_tabs_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 트래커 칸 포모도로 \| 스톱워치 \| 시험 \| 기록 (2026-12-07 지시) - 포모도로 칸: 원판 \| 카운트다운은 같은 측정·같은 시간 규격의 보기라 측정 중에도 바뀐다. - 스톱워치 칸: 구간 기록은 측정 데이터로 남고, 무엇이었는지 적을 수 있다. - 측정 중에는 다른 타이머 칸으로 못 간다(시험·기록은 간다).

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 60 | 보기 스와이프: 시계는 PageView, 캡슐과 양방향 느린 드래그: 손가락을 따라 움직이고, 놓으면 넘어감(측정 중, 버튼 제자리) | 둘 다 | 트래커 › 트래커 보기 스와이프 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 124 | 보기 스와이프: 시계는 PageView, 캡슐과 양방향 빠른 플링: 짧게 튕겨도 넘어가고, 끝에서는 멈춤 | 로직 | 트래커 › 트래커 보기 스와이프 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 138 | 보기 스와이프: 시계는 PageView, 캡슐과 양방향 트랙패드: 네이티브(PanZoom) 드래그 | 로직 | 트래커 › 트래커 보기 스와이프 | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 152 | 보기 스와이프: 시계는 PageView, 캡슐과 양방향 트랙패드: 웹 휠 신호(PointerScrollEvent), 관성은 한 쪽으로 끝 | 로직 | 트래커 › 트래커 보기 스와이프 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 190 | 보기 스와이프: 시계는 PageView, 캡슐과 양방향 보기 캡슐: 누르면 그 쪽으로 넘어가고, 천천히 끌어도 옮겨짐 | 로직 | 트래커 › 트래커 보기 스와이프 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
| 223 | 스톱워치는 스와이프해도 보기 그대로 | 로직 | 트래커 › 트래커 보기 스와이프 | 근거 못 찾음 | 없음 | 있음 | 있음 | 있음 | 통과 1 |

## `test/pure/app_data_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 데이터 하드코딩 삭제: 목표 그래프·노드 연결·영역 색은 상태(저장)에서, 통계 숫자는 기록에서 계산한다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 51 | 저장: 목표 그래프·노드 연결·영역 색 관문·간선·연결·루트 색이 저장 후 다시 불러와도 같음 | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:57, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 92 | 저장: 목표 그래프·노드 연결·영역 색 v4 → v5: 관문·간선·연결이 없으면 빈 값, 있으면 그대로 | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:57, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 107 | 저장: 목표 그래프·노드 연결·영역 색 영역 색: 루트 노드의 색, 없으면 기본 색 | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:57, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 127 | 목표 그래프 잠금은 상태의 간선을 따른다 선행 노드를 끝내야 열림, 간선을 지우면 잠금도 없어짐 | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:57, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 144 | 목표 그래프 잠금은 상태의 간선을 따른다 관문: 필요한 개수를 채워야 열림. 연관 간선과 다른 층은 잠금에 안 씀 | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:57, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 184 | 통계는 기록에서 계산 데이터가 없으면 0 | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:57, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 192 | 통계는 기록에서 계산 기간 시간: 플래너 기록 + 측정(등록 여부 상관없이 한 번, 시험 제외) | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:57, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 237 | 통계는 기록에서 계산 계획 대비: 기간 안 확인 항목 중 했음 | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:57, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 259 | 통계는 기록에서 계산 루틴 달성: 오늘 앞 6일 중 해당 없는 날(평일 루틴의 주말·만들기 전)은 빼고 셈 | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:57, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 276 | 통계는 기록에서 계산 새 루틴(오늘 만듦)의 지난 6일은 모두 해당 없음, 했음은 그날만 | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:57, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 288 | 통계는 기록에서 계산 수량: 다른 날 센 수량은 오늘 0, 목표에 닿으면 그날 했음 | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:57, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 299 | 통계는 기록에서 계산 노드를 잰 세션 수: 구간이 여럿이어도 세션 하나는 한 번, 기간 밖은 뺌 | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:57, CLAUDE.md:61 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/area_color_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AG: 영역 색 자동 배정

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 8 | 쓰이지 않은 첫 팔레트 색(대소문자 무시) | 로직 | area_color.dart | decisions.md:60 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 14 | 모두 쓰였으면 가장 적게 쓰인 색(같으면 앞쪽) | 로직 | area_color.dart | decisions.md:60 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/calendar_entries_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 F: 주·일·월·간트 보기 항목(계산만)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 84 | 하루 항목 계획·기록을 모으고 시각 순, 종일은 뒤 | 로직 | app_state.dart · calendar_entries.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 96 | 하루 항목 하루 시작 시각을 넘는 계획·기록은 걸친 날마다 그날 몫만(T-4) | 로직 | app_state.dart · calendar_entries.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 123 | 하루 항목 보기 토글: 계획만 / 기록만 | 로직 | app_state.dart · calendar_entries.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 135 | 하루 항목 측정 기록은 하루 창에 걸친 부분만 | 로직 | app_state.dart · calendar_entries.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 155 | 월 칩: 계획에 이은 기록은 계획 칩에 합침, 계획 없는 기록은 따로 | 로직 | app_state.dart · calendar_entries.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 170 | 겹치는 항목은 나란히: 이어 겹치는 묶음끼리 칸 수를 나눔 | 로직 | app_state.dart · calendar_entries.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 187 | 간트 처음은 영역 줄만(접힘), 펼치면 하위 | 로직 | app_state.dart · calendar_entries.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 204 | 간트 접힌 줄은 하위 계획·기록까지, 펼친 줄은 자기 것만 | 로직 | app_state.dart · calendar_entries.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 216 | 간트 트랙 나누기: 겹치는 기간은 다른 트랙 | 로직 | app_state.dart · calendar_entries.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/calendar_label_groups_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AI: ∞ 보기 왼쪽 달력 연·월 라벨 묶음과 sticky 위치

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 7 | 같은 열쇠가 이어지는 줄이 한 묶음, 양 끝은 범위 끝까지 늘림 | 로직 | calendar_label_groups.dart · study_date_utils.dart | decisions.md:85 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 18 | 주 단위 월 묶음은 줄 첫날(주 첫 요일)이 속한 달 | 로직 | calendar_label_groups.dart · study_date_utils.dart | decisions.md:85 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 38 | 라벨은 묶음 안에서 화면 위에 붙고, 묶음 끝에서 밀려 올라간다 | 로직 | calendar_label_groups.dart · study_date_utils.dart | decisions.md:85 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 51 | 묶음이 라벨보다 짧으면 아래에 붙고 위가 잘린다 | 로직 | calendar_label_groups.dart · study_date_utils.dart | decisions.md:85 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/calendar_marks_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 L-4, issues_1208b AT-2: 반복 규칙·날짜 항목·D-day(순수)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 18 | 반복 일정 매년(월·일) | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 23 | 반복 일정 매월(일): 31일은 31일이 있는 달에만, 미루지 않음 | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 28 | 반복 일정 특정 달들(1·7월 25일), 주말이어도 그대로 | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 34 | 반복 일정 규칙형: 3월부터 3개월마다 = 분기 마지막 달 | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 50 | 반복 일정 상대 날짜: 매월 마지막 날·마지막 날 2일 전(윤년 2월) | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 61 | 반복 일정 매년 2월 29일은 윤년에만 | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 71 | 날짜 항목 하루·기간 | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 85 | 날짜 항목 반복 + 기간: 매년 5월 20일부터 3일 | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 96 | 날짜 항목 저장·불러오기(두 가지 때) | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 110 | D-day 남은 날: 기준일 D-day, 전에는 날마다 D-n, 후는 없음 | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 118 | D-day 지난 날: 후 D+n만 | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 126 | D-day 둘 다 | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 144 | 날짜 항목 n일마다 기준일, 기준일 + n, + 2n …에만 들고 기준일 전에는 없다 | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 154 | 날짜 항목 n일마다 길이 2일이면 드는 날과 그다음 날 | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 162 | 날짜 항목 n일마다 저장했다 읽어도 같다 | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 167 | 37 → 38: D-day의 간격(step)을 뺀다 | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 180 | v25 → 지금은 빈 목록 | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 187 | v34 → v35: 반복 일정 → 반복 날짜 항목(색 자동, 서로 다름), D-day 두 방향 | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 234 | v35 → v36: 시각 있던 날짜 항목은 날짜만 남긴다(하루 시작 시각 기준) | 로직 | app_state.dart · app_state_migration.dart · calendar_marks.dart | 뼈대:534, 뼈대:536, decisions.md:96, decisions.md:98, decisions.md:99 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/day_window_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 H-2: 하루 = 하루 시작 시각부터 다음 날 같은 시각까지

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 10 | 시계 분 구간 길이: 끝이 이르면 자정을 넘긴 것 | 로직 | day_window.dart · study_date_utils.dart | 뼈대:681 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 17 | 하루 시작 04:00: 04시가 맨 위, 자정 뒤 01시는 아래쪽 | 로직 | day_window.dart · study_date_utils.dart | 뼈대:681 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 34 | 글자: 하루 시작 00:00이면 창 끝은 24:00, 04:00이면 04:00 | 로직 | day_window.dart · study_date_utils.dart | 뼈대:681 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 41 | 순간 구간: 창은 그날 04:00 ~ 다음 날 04:00 | 로직 | day_window.dart · study_date_utils.dart | 뼈대:681 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 53 | 순간이 든 창과 dayIndexFromEpochMs(하루 시작)가 같은 날 | 로직 | day_window.dart · study_date_utils.dart | 뼈대:681 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/force_layout_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 분석 그래프 뷰 힘 기반 배치(issues_1208 D-2): 겹치지 않음·영역 안·정해진 결과

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 22 | 모두 한 점에서 시작해도 상자(점+이름)가 겹치지 않고 영역 안 | 로직 | force_layout.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 47 | 선으로 이은 것끼리 가깝다(부모와 자식 거리 < 아무 둘 평균 거리) | 로직 | force_layout.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 73 | 같은 입력이면 같은 결과, 빈 입력은 빈 결과 | 로직 | force_layout.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/gantt_scale_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 P: 간트 가로 축척(연·월·주·일) — 날짜축 범위, 머리 칸·묶음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 14 | 하루 폭은 일 → 연으로 갈수록 좁다 | 로직 | calendar_entries.dart · study_date_utils.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 22 | 날짜축 범위는 단위 경계로 넓힌다 | 로직 | calendar_entries.dart · study_date_utils.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 41 | 머리 칸: 빈틈·겹침 없이 범위를 덮고 단위 한 칸씩 | 로직 | calendar_entries.dart · study_date_utils.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/infinite_header_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 L-1: ∞ 보기 머리줄을 트리에서 계산

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 31 | 행 수 = 영역 행 + 보이는 노드가 가장 많은 경로 | 로직 | infinite_header.dart · node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 36 | 줄은 가장 깊은 보이는 노드, 맨 아래 행까지 늘어남. 중간은 아래 열을 걸침 | 로직 | infinite_header.dart · node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 58 | 숨긴 노드는 칸이 없고 자식이 보이는 조상 바로 아래 행에 | 로직 | infinite_header.dart · node_tree.dart | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 73 | 줄보다 깊은 노드의 계획은 그 줄에 | 로직 | infinite_header.dart · node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 79 | 접으면 하위까지 1칸 열 하나(막대 없음), 행 수는 그대로 | 로직 | infinite_header.dart · node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 106 | 보이는 하위가 없는 영역은 영역 칸이 맨 아래까지 병합(빈 줄 칸 없음) | 로직 | infinite_header.dart · node_tree.dart | decisions.md:88 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 120 | 얕은 영역만 있어도 3행, 하위 없는 영역은 한 칸 | 로직 | infinite_header.dart · node_tree.dart | decisions.md:87 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 134 | 하위를 모두 숨긴 영역도 한 칸, 숨긴 하위 계획은 영역 열로 | 로직 | infinite_header.dart · node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 149 | 가운데 단계가 비면 아래 줄 칸이 그 행까지 병합(빈 칸 없음) | 로직 | infinite_header.dart · node_tree.dart | decisions.md:88 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 164 | 노드가 없으면 빈 머리줄 3행(오류 없음) | 로직 | infinite_header.dart · node_tree.dart | decisions.md:87 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/korean_holidays_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 L-3: 한국 공휴일·대체공휴일 계산을 실제 날짜와 비교(순수)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 82 | 음력 공휴일(설날·부처님오신날·추석 당일) 2015 … (같은 선언이 이름만 바꿔 16번 돈다. 마지막: 음력 공휴일(설날·부처님오신날·추석 당일) 2030) | 로직 | korean_holidays.dart · red_days.dart · study_date_utils.dart | 뼈대:540, 뼈대:512, decisions.md:95 | 없음 | 없음 | 있음 | 없음 | 통과 16 |
| 236 | 한 해 전체(공휴일 + 대체공휴일*), 임시공휴일 제외 2017 … (같은 선언이 이름만 바꿔 7번 돈다. 마지막: 한 해 전체(공휴일 + 대체공휴일*), 임시공휴일 제외 2026) | 로직 | korean_holidays.dart · red_days.dart · study_date_utils.dart | 뼈대:540, 뼈대:512, decisions.md:95 | 없음 | 없음 | 있음 | 없음 | 통과 7 |
| 240 | 공휴일과 대체공휴일은 구분된 값 | 로직 | korean_holidays.dart · red_days.dart · study_date_utils.dart | 뼈대:540, 뼈대:512, decisions.md:95 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 247 | 대체공휴일 시행 전에는 대체 없음(2020 개천절 토요일, 2022 성탄절 일요일) | 로직 | korean_holidays.dart · red_days.dart · study_date_utils.dart | 뼈대:540, 뼈대:512, decisions.md:95 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 252 | 먼 해도 계산된다(범위 제한 없음): 설날은 1월 21일~2월 20일 | 로직 | korean_holidays.dart · red_days.dart · study_date_utils.dart | 뼈대:540, 뼈대:512, decisions.md:95 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/korean_particle_test.dart`

- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 5 | 을/를 | 로직 | korean_particle.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 14 | 로/으로 | 로직 | korean_particle.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/migration_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 저장 형식 v1 → v2 (1층 노드 트리) 마이그레이션 (rework_plan 3장 1번)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 77 | v1 → v2 최신 버전, 줄에서 area·path·parts를 지움(parts는 v23에서 트리로) | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 87 | v1 → v2 줄 path로 트리를 만듦: 영역 루트, 중간 노드 하나로 합침, 줄 id 그대로 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 100 | v1 → v2 줄 순서가 노드 순서, 숨긴 줄은 숨긴 노드, 기간은 없음 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 107 | v1 → v2 모르는 필드와 다른 데이터는 그대로 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 113 | v1 → v2 계획이 가리키는 줄은 모두 트리 노드로 존재 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 119 | v1 → v2 다시 돌려도 같음 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 126 | v1 → v2 입력 JSON은 건드리지 않음 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 134 | 불러오면 줄의 영역·경로를 트리에서 계산 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 143 | 저장하면 v2: nodes가 있고 줄에는 area·path가 없음 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 155 | SQLite onUpgrade: 저장된 앱 상태를 읽어 옮겨 다시 씀 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 171 | SQLite onUpgrade: 저장된 것이 없으면 아무것도 안 씀 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 188 | v2 → v3: 트래커 칸 포모도로 \| 스톱워치 \| 시험 \| 기록 카운트다운은 포모도로 칸의 카운트다운 보기, countdownMinutes는 버림 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 196 | v2 → v3: 트래커 칸 포모도로 \| 스톱워치 \| 시험 \| 기록 포모도로·카운트업은 원판 보기 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 201 | v2 → v3: 트래커 칸 포모도로 \| 스톱워치 \| 시험 \| 기록 저장된 측정에 종류: 카운트업이면 스톱워치, 아니면 포모도로 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 214 | v2 → v3: 트래커 칸 포모도로 \| 스톱워치 \| 시험 \| 기록 불러오면 보기가 들어오고 다시 돌려도 같음 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 226 | v2 → v3: 트래커 칸 포모도로 \| 스톱워치 \| 시험 \| 기록 측정·구간 JSON 왕복 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 240 | 예시 데이터: 계획·기록·측정이 가리키는 줄은 모두 있음(bio→bio27, lin 없음) | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 261 | v5 → v6: 오늘 측정 패널 접힘 상태 삭제 trackerPanelCollapsed 키를 버리고 버전을 올림, 두 번 불러도 같음 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 273 | v5 → v6: 오늘 측정 패널 접힘 상태 삭제 저장 JSON에 trackerPanelCollapsed가 없음 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 279 | v6 → v7: 버전만 올림(예전 저장본에는 진행 중 시험이 없음), 두 번 불러도 같음 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 287 | v7 → v8: 버전만 올림(진행 중 시험의 끝난 과목 시작 시각은 비워 둠), 두 번 불러도 같음 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 310 | v8 → v9: 버전만 올림(예전 저장본에는 결과 창이 없음), 두 번 불러도 같음 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 317 | v9 → v10: 영역 우선순위·영역 타이머를 이름 대신 루트 id로, 없는 이름은 버림 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 366 | v10 → v11: 측정 시계·앱이 죽은 기록 고치기는 없으면 빈 값 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 378 | v11 → v12: 주 시작 요일 글자 → 번호, 하루 시작 시각은 고를 수 있는 값으로 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 395 | v12 → v13: 하루 시작 시각 이력은 비어 있음, 저장 후 다시 읽어도 같음 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 411 | v13 → v14: 진행 중 시험에 템플릿 복사본, 템플릿이 없으면 시험을 비움 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 455 | v3 → v4: 측정 중이던 것의 일시정지 시간은 구간에 넣지 않음 일시정지 중: 닫힌 구간 길이 = 잰 시간(60초) | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 464 | v3 → v4: 측정 중이던 것의 일시정지 시간은 구간에 넣지 않음 재던 중: 열린 구간이 잰 시간만큼(지금 − 일시정지 합) | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 475 | 저장본의 재는 대상이 비어 있으면 합친 뒤에도 비어 있음 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 484 | v14 → v15: 줄·영역의 직접 고친 타이머를 노드로 옮기고 예전 키는 지움 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 531 | v15 → v16: 루틴 done·history6Days를 지금을 오늘로 보고 날짜로 옮김 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 558 | v16 → v17: 투두 기한을 계획(todoId)으로, 계획 없는 기한은 첫 줄에 만듦 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 597 | v17 → v18: 템플릿 기간 글자를 날짜·메모로 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 648 | v19 → v20: 포모도로 모드를 휴식 토글로(무중단 → 끔, 사이클·없음 → 켬) | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 664 | v20 → v21: 주 단위 7칸 열(wideSevenLanes)을 열별 칸 수 7로, 나머지는 기본 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 693 | v21 → v22: 계획 시각은 없음(null), 보기 설정은 기본값 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 744 | v32 → v33: 줄 색이 영역 색과 같으면 따라가는 줄, 다르면 따로 정한 줄 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 795 | v31 → v32: 루틴 요일 규칙을 요일 집합으로, 저장·불러오기 그대로 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 827 | v30 → v31: 대시보드 비교 대상은 비어 있고 저장·불러오기 그대로 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 840 | v29 → v30: 플래너 보기·보기마다 단위, 고정한 첫 화면 이름 옮김, 저장·불러오기 그대로 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 879 | v28 → v29: 본 안내는 비어 있고 저장·불러오기 그대로 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 892 | v27 → v28: 목표 그래프 영역은 비어 있고(첫 영역을 고름) 저장·불러오기 그대로 | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 906 | v22 → v23: 줄 parts를 트리로(줄·중간 노드는 머리줄에 보이기, 다른 이름은 줄인 이름) | 로직 | app_clock.dart · app_state.dart · app_state_migration.dart | CLAUDE.md:68 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/node_hidden_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 뼈대 설계 "노드는 삭제하지 않는다. 지금은 숨기고, 과거를 볼 때는 보인다", "숨기기: 지운 것이 아니라 고르기 목록과 보기에서만 빠진다".

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 10 | v38 → v39: hidden: true는 만든 시각의 hiddenAtMs로, 나머지는 그대로 | 로직 | app_state.dart · app_state_migration.dart · infinite_header.dart | 뼈대:122, 뼈대:392 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 35 | 숨긴 노드와 그 하위: 고르기에서 빠지고, 숨긴 날까지만 보인다 | 로직 | app_state.dart · app_state_migration.dart · infinite_header.dart | 뼈대:122, 뼈대:392 | 있음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/pure/node_lifecycle_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 N: 노드 생성·만료 시각 규칙(순수)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 36 | 자동 만료 끝난 다음 날 하루 시작 시각에 만료(물려받은 기간도), 그 전엔 살아 있음 | 로직 | app_state_migration.dart · node_lifecycle.dart · node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 53 | 자동 만료 바뀐 게 없으면 같은 목록을 돌려준다 | 로직 | app_state_migration.dart · node_lifecycle.dart · node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 58 | 자동 만료 기간을 늘리면 자동 만료가 풀린다 | 로직 | app_state_migration.dart · node_lifecycle.dart · node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 71 | 직접 만료·되돌리기 상위를 만료하면 살아 있는 하위도 같은 시각, 이미 만료된 하위는 그대로 | 로직 | app_state_migration.dart · node_lifecycle.dart · node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 85 | 직접 만료·되돌리기 되돌리면 함께 만료된 하위도 살고, 기간이 지난 하위는 자동 만료 그대로 | 로직 | app_state_migration.dart · node_lifecycle.dart · node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 97 | 직접 만료·되돌리기 자동 만료는 되돌리기 대신 기간을 늘려야 함 | 로직 | app_state_migration.dart · node_lifecycle.dart · node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 103 | 직접 만료·되돌리기 직접 만료한 상위 아래에 새로 붙은 노드도 함께 만료 | 로직 | app_state_migration.dart · node_lifecycle.dart · node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 112 | 저장·불러오기: 생성·만료 값이 그대로 | 로직 | app_state_migration.dart · node_lifecycle.dart · node_tree.dart | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 125 | v23 → v24: 생성 시각 추정 = 가장 이른 기록(자손 포함)·기간 시작·지금 중 가장 이른 값 | 로직 | app_state_migration.dart · node_lifecycle.dart · node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/node_tree_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 1층 노드 트리: 기간 물려받기, 상위 넘김 처리, 하위 밖 경고 (rework_plan 3장 1번)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 35 | 조회 하위는 순서대로, 숨긴 것은 빼고 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 52 | 조회 경로·루트·하위 여부 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 63 | 조회 깊이 제한 없음 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 78 | 기간 물려받기 자기 기간이 있으면 자기 것 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 83 | 기간 물려받기 없으면 가장 가까운 기간 있는 상위 것(중간 노드 건너뜀) | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 88 | 기간 물려받기 상위 어디에도 없으면 무기한(null) | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 93 | 기간 물려받기 상위 기간은 바로 위 노드가 따르는 기간 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 100 | 기간 물려받기 자기 기간을 지우면 다시 물려받음 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 108 | 상위 기간 넘김 안쪽이면 그대로 적용 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 115 | 상위 기간 넘김 넘으면 적용하지 않고 물어봄(상위 기간과 고른 기간을 알려 줌) | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 125 | 상위 기간 넘김 끝만 넘어도 물어봄 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 132 | 상위 기간 넘김 상위에 기간이 없으면 무엇이든 적용 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 137 | 상위 기간 넘김 상위까지 늘리기: 기간 있는 상위만 넓어지고 이 노드에 고른 기간 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 146 | 상위 기간 넘김 상위까지 늘리기: 한쪽만 넘으면 그쪽만 넓어짐 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 151 | 상위 기간 넘김 상위 기간 안으로 맞추기 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 157 | 상위 기간 넘김 고른 기간이 통째로 밖이어도 상위 안으로 들어옴 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 166 | 구조 바꾸기(구조 편집) 같은 부모 안 순서 바꾸기: 뒤로·앞으로, 다른 부모는 그대로 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 178 | 구조 바꾸기(구조 편집) 중간 노드를 다른 부모 아래 끝으로: 하위도 따라온다 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 188 | 구조 바꾸기(구조 편집) 옮길 수 없는 까닭 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 222 | 하위 밖 경고 자기 기간 밖의 하위 노드를 알려 줌 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 228 | 하위 밖 경고 모두 안쪽이거나 자기 기간이 없으면 경고 없음 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 237 | 예시 트리(목업) 줄은 모두 같은 id의 트리 노드를 가리킴 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 243 | 예시 트리(목업) 27·28학년도 수능 기간, 줄은 학년도 기간을 물려받음 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 253 | 부모가 서로를 가리키는(고리) 저장본에서도 하위 찾기가 끝남 | 로직 | node_tree.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/periodic_review_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208b AM2: 일일·주간 복습 저장 형식(v36 → v37), 시작 날, 미루기 규칙

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 9 | v36 → v37: 옮길 값은 없고 새 칸은 기본값, 시작 날은 처음 읽는 날 | 로직 | app_state.dart · app_state_migration.dart · periodic_review.dart | 뼈대:623, 뼈대:625, 뼈대:631, 뼈대:606, decisions.md:106, decisions.md:107 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 32 | 체크·미루기 기록은 저장했다 읽어도 같다 | 로직 | app_state.dart · app_state_migration.dart · periodic_review.dart | 뼈대:623, 뼈대:625, 뼈대:631, 뼈대:606, decisions.md:106, decisions.md:107 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 60 | 미루기 한 번: 횟수 +1, 제한 안이면 간격만큼 뒤로, 넘기면 만료 | 로직 | app_state.dart · app_state_migration.dart · periodic_review.dart | 뼈대:623, 뼈대:625, 뼈대:631, 뼈대:606, decisions.md:106, decisions.md:107 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 73 | 주간 복습 요일이 주에서 놓이는 날(주 시작 요일 기준) | 로직 | app_state.dart · app_state_migration.dart · periodic_review.dart | 뼈대:623, 뼈대:625, 뼈대:631, 뼈대:606, decisions.md:106, decisions.md:107 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/plan_hours_amount_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 시간식 계획의 '시간 양'이 분량으로 저장된다(뼈대 설계 '계획 종류': 날짜 + 시간 양)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 6 | 정수 시간은 시간 단위, 소수 시간은 분, 숫자가 없으면 분량 없음 | 로직 | plan_hours.dart | 뼈대:353 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/red_days_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 L-2, issues_1208b AT-1: 날짜 글자 표시 규칙(순수)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 13 | 기본: 일요일·공휴일·대체공휴일만 기본 색, 토요일 미표기 | 로직 | app_state_migration.dart · red_days.dart · study_date_utils.dart | 뼈대:540, 뼈대:512, decisions.md:95 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 22 | 우선순위: 공휴일·대체공휴일 > 토·일 | 로직 | app_state_migration.dart · red_days.dart · study_date_utils.dart | 뼈대:540, 뼈대:512, decisions.md:95 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 36 | 요일 머리는 요일 표시만 | 로직 | app_state_migration.dart · red_days.dart · study_date_utils.dart | 뼈대:540, 뼈대:512, decisions.md:95 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 43 | 저장·불러오기 | 로직 | app_state_migration.dart · red_days.dart · study_date_utils.dart | 뼈대:540, 뼈대:512, decisions.md:95 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 48 | v24 → 지금: 기본값(토요일 미표기, 나머지 기본 색) | 로직 | app_state_migration.dart · red_days.dart · study_date_utils.dart | 뼈대:540, 뼈대:512, decisions.md:95 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 56 | v33 → v34: 켜짐 → 기본 색, 꺼짐 → 미표기 | 로직 | app_state_migration.dart · red_days.dart · study_date_utils.dart | 뼈대:540, 뼈대:512, decisions.md:95 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/study_date_utils_test.dart`

- 기능: 날짜 인덱스·하루 시작 경계 계산
- 옮기기 전: `test/pure/timer_and_date_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 9 | StudyDateUtils (ver.1.0.1) 2026-12-01 기준 인덱스 701 및 요일 계산 검증 | 로직 | study_date_utils.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 17 | StudyDateUtils (ver.1.0.1) 하루 시작 시각(04:00) 경계에 따른 날짜 분리 검증 | 로직 | study_date_utils.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/study_time_union_test.dart`

- 기능: 공부 시간 합계: 기간 안으로 자르고 겹치는 시간은 한 번
- 옮기기 전: `test/pure/study_time_union_aa_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 AA: 공부 시간 합계는 기간 창 안으로 자르고 겹치는 시간은 한 번

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 36 | 같은 노드의 겹치는 기록 둘은 한 번만(10:00–11:00, 10:30–11:30 = 90분) | 로직 | app_state.dart · app_stats.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 50 | 다른 노드끼리 겹치면 노드마다는 제 시간, 위 노드·전체는 한 번 | 로직 | app_state.dart · app_stats.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 72 | 전날 23:00 → 오늘 06:00 기록(하루 시작 04:00)은 오늘 2시간, 전날 5시간 | 로직 | app_state.dart · app_stats.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 81 | 측정 중인 구간과 저장된 구간이 겹치면 한 번(측정 중 포함 합계) | 로직 | app_state.dart · app_stats.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 98 | 겹치는 기록이 아무리 많아도 하루 합계는 하루 창 길이를 넘지 않는다 | 로직 | app_state.dart · app_stats.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 119 | coveredMinutes: 붙은 구간·떨어진 구간·빈 목록 | 로직 | app_state.dart · app_stats.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 135 | 계층 시간(levelTimes): 노드 안·상위에서 겹치는 시간은 한 번(issues_1208b AN) | 로직 | app_state.dart · app_stats.dart · day_window.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/time_range_instants_test.dart`

- 기능: 시간 범위는 시작·끝 일시로 저장하고 날은 계산
- 옮기기 전: `test/pure/datetime_unify_t_test.dart`
- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): issues_1208 T: 시간 범위는 시작·끝 일시로 저장하고 날은 계산한다(순수)

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 28 | v26 → v27 변환 일정식: 그날 하루 창 기준(하루 시작보다 이른 시각은 다음 날 새벽) | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:64, CLAUDE.md:67, 뼈대:683 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 85 | v26 → v27 변환 그날 쓰던 하루 시작 시각으로(예전 값 기록) | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:64, CLAUDE.md:67, 뼈대:683 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 115 | v26 → v27 변환 기록: 시간 기록은 일시, "한 일"과 길이 0인 기록은 날만 | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:64, CLAUDE.md:67, 뼈대:683 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 156 | v26 → v27 변환 기간 계획 시각: 하루짜리는 일시, 여러 날은 종일(날 유지) | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:64, CLAUDE.md:67, 뼈대:683 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 209 | 날은 일시와 하루 시작 시각으로 계산 하루 시작 04:00: 03:00 기록은 전날 | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:64, CLAUDE.md:67, 뼈대:683 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 221 | 날은 일시와 하루 시작 시각으로 계산 하루를 넘는 기록은 걸친 날마다 그날 몫(분석 날짜별 시간) | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:64, CLAUDE.md:67, 뼈대:683 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 240 | 날은 일시와 하루 시작 시각으로 계산 하루를 넘는 계획의 날, 하루 시작을 바꾸면 다시 계산 | 로직 | app_state.dart · app_state_migration.dart · app_stats.dart | CLAUDE.md:64, CLAUDE.md:67, 뼈대:683 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/time_zone_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 감사 P1: 시간대는 UTC+9 고정이 아니라 기기 시간대

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 14 | 뉴욕(UTC−5): 11월 30일 19:41 | 로직 | app_clock.dart · study_date_utils.dart | 뼈대:681 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 24 | 서울(UTC+9): 12월 1일 09:41, 하루 시작 04:00이면 같은 날 | 로직 | app_clock.dart · study_date_utils.dart | 뼈대:681 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 32 | 날짜·분 → 순간 → 날짜·분이 그대로(일광 절약 시간 경계 포함) | 로직 | app_clock.dart · study_date_utils.dart | 뼈대:681 | 없음 | 있음 | 있음 | 없음 | 통과 1 |

## `test/pure/timer_settings_inherit_test.dart`

- 기능: 타이머 설정 상속, 한 바퀴 길이
- 옮기기 전: `test/pure/timer_and_date_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 30 | TimerService (ver.1.0.1 노드 상속 및 포모도로 규칙) 노드 -> 가장 가까운 부모(중간 노드 포함) -> 설정 기본값 순서로 상속한다 | 로직 | domain_models.dart · node_tree.dart · timer_service.dart | 근거 못 찾음 | 없음 | 있음 | 있음 | 없음 | 통과 1 |
| 58 | TimerService (ver.1.0.1 노드 상속 및 포모도로 규칙) 휴식 끔의 한 바퀴는 집중+휴식의 합(30분)이며 십자별은 최대 24개까지 증가한다 | 로직 | domain_models.dart · node_tree.dart · timer_service.dart | 근거 못 찾음 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/pure/web_int_safety_test.dart`

- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): 웹(JS)에서 정수가 VM과 달라지는 곳: 비트 연산은 32비트, 정수는 2^53까지만 정확하다. VM과 Chrome 양쪽에서 같은 결과를 내는지 본다.

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 9 | 단조 시계: 만들 때 터지지 않고, 실행 식별값은 16바이트 16진수 | 로직 | boot_id.dart · fingerprint.dart · monotonic_clock.dart | CLAUDE.md:26 | 없음 | 없음 | 있음 | 없음 | 통과 1 |
| 15 | 지문: 32비트 FNV-1a가 VM·웹에서 같은 값 | 로직 | boot_id.dart · fingerprint.dart · monotonic_clock.dart | CLAUDE.md:26 | 없음 | 없음 | 있음 | 없음 | 통과 1 |

## `test/render/number_field/postpone_limit_number_fields_test.dart`

- 기능: 설정: 복습 간격, 미루기 제한
- 옮기기 전: `test/settings_behavior_test.dart`
- 머리말 없음

| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |
|---|---|---|---|---|---|---|---|---|---|
| 63 | 미루기 제한 횟수·미루는 간격: 숫자 입력칸, 범위 밖은 최대로 | 둘 다 | 설정: 복습 간격, 미루기 제한 | decisions.md:44, decisions.md:47 | 없음 | 있음 | 있음 | 있음 | 통과 1 |
