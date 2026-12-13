# 테스트 파일 분리(spec/tests/queue_1213b.md).
#   python3 split.py map   <repo> spec/tests/tools/decls_before_split.json   → spec/tests/split_map_1213.md, split_map_1213.json
#     (queue_1213c 에서 자리·이름을 고친 것은 renames_1213c.json 을 읽어 반영한다)
#   python3 split.py apply <repo> <dump.json>   → 표대로 새 파일을 만들고 옛 파일을 지운다
# dump.json 은 gen_docs.py 가 내는 선언 목록(파일, 줄, 이름, 분류, 구성 요소, 근거).
import json, os, re, sys, collections

mode, repo, dump = sys.argv[1:4]
APP = f'{repo}/frontend/study_tracker'
T = json.load(open(dump))
_rn = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'renames_1213c.json')
RN = json.load(open(_rn)) if os.path.exists(_rn) else dict(moves={}, by_decl={})
TITLE_FIX = RN.get('titles', {})

# 옛 파일 → [(새 파일(폴더/이름), 기능 한 줄, 옛 줄 목록 또는 None=나머지 전부)]
# 폴더는 test/logic/ 아래. 분류가 "그리기"인 선언은 같은 이름으로 test/render/<구성 요소>/ 로 간다.
SPEC = {
    'am2_reviews': [
        ('reminder/review_daily', '일일 복습: 오늘 기록한 노드 목록, 체크, 미루기', [66, 208, 237]),
        ('reminder/review_weekly', '주간 복습: 정한 요일, 놓치면 안 함', [105, 187]),
        ('reminder/todo_done_stays', '끝낸 투두는 목록에 남는다', [139]),
        ('reminder/review_interval_list', '간격 복습 목록: 성공·진행 중·만료', [155]),
        ('settings/review_settings', '복습 설정: 주간 요일, 알림 시각', [269]),
        ('common/inbox_review_time', '알림함: 복습 알림은 정한 시각부터', [297]),
    ],
    'app_text_controller_af': [('common/text_input_composing', '입력칸: 한글 조합 중 밑줄 없음, 모든 입력칸은 AppTextEditingController', None)],
    'area_management_stage_c': [
        ('planner_area/area_detail_placement', '영역 관리: 노드를 누르면 본문 자리에 상세', [44]),
        ('planner_area/structure_tree_fold', '구조 편집: 전체 깊이 트리, 접고 펴기', [60]),
        ('planner_template/template_row_fold', '기간 템플릿 목록: 트리와 같은 줄, 접기', [98]),
        ('planner_area/structure_reorder_drag', '구조 편집: 끌어서 순서 바꾸기', [116]),
        ('planner_area/landscape_layout', '영역 관리: 가로 폰 배치', [130]),
    ],
    'area_node_detail': [('planner_area/empty_area_and_node_detail', '영역 관리: 그래프 없는 영역, 노드 상세', None)],
    'audit_stage1': [
        ('tracker/app_clock_realtime', '앱 시계: 쉬는 동안에도 실제 시계를 따름', [18, 28, 38]),
        ('tracker/pomodoro_break_not_recorded', '포모도로: 휴식은 기록하지 않음', [55, 79, 100]),
        ('tracker/exam_subject_start_times', '시험: 과목마다 실제 시작 시각으로 기록', [121]),
        ('tracker/result_sheet_restore', '측정 결과 창: 앱을 다시 열면 다시 뜸', [156, 191]),
        ('tracker/measured_time_registration', '측정 시간: 등록 여부와 상관없이 한 번만', [216, 255]),
    ],
    'audit_stage2': [
        ('account_sync/profile_db_isolation', '로그인·로그아웃: 프로필 DB를 서로 덮어쓰지 않음', [9, 42]),
        ('account_sync/login_persistence', '로그인 유지: 다시 켜도 그 계정과 데이터', [55]),
    ],
    'audit_stage3': [('planner_area/structure_roots_and_order', '구조 편집: 영역(루트) 표시와 순서', None)],
    'audit_stage4': [
        ('tracker/monotonic_clock', '측정: 기기 시각을 바꿔도 경과는 그대로', [28, 47]),
        ('tracker/crash_recovery', '측정: 앱이 죽은 뒤 다시 열 때 복구', [63, 92, 108]),
        ('planner_calendar/midnight_crossing_records', '자정을 넘긴 기록: 일 보기와 기록 고치기', [152, 168, 179]),
        ('settings/week_start_day', '주 시작 요일 설정', [206, 221]),
        ('settings/day_start_change_keeps_past', '하루 시작 시각을 바꿔도 지난 기록의 날짜는 그대로', [262]),
        ('tracker/multi_segment_session', '측정: 여러 구간 세션의 계획·등록', [292, 313]),
        ('tracker/exam_running_template_removed', '시험: 진행 중 템플릿이 없어져도 이어짐', [344, 365]),
        ('planner_infinite/week_start_row', '∞ 보기: 주 시작 요일', [383]),
    ],
    'audit_stage5': [
        ('tracker/node_timer_inherit', '포모도로 시간: 중간 노드 값을 아래 대상이 물려받음', [14]),
        ('tracker/picker_new_node', '대상 고르기 창: + 로 새 노드', [52]),
        ('reminder/routine_day_rollover', '루틴: 날짜가 넘어가면 체크가 풀림', [75]),
        ('reminder/review_postpone_count', '복습 미루기: 미룬 횟수', [93]),
        ('reminder/todo_to_plan', '투두 기한 → 플래너 계획', [117]),
        ('planner/plan_progress_from_records', '계획 진행: 이은 기록의 양으로 계산', [174]),
        ('data/new_ids_unique', '새 id: 연달아 만들어도 겹치지 않음', [203]),
        ('planner/needs_check_auto', '확인 필요: 기한 지난 계획에 자동 생성', [231]),
    ],
    'audit_stage6': [
        ('planner_calendar/occupied_blocks_from_template', '점유 시간: 기간 템플릿에서 읽음', [24, 31, 64]),
        ('planner_calendar/now_line_real_clock', '주·일 보기: 지금 시각 선', [78]),
        ('data/texts_from_data', '글자·숫자는 데이터에서 계산(지어낸 값 없음)', [94, 111, 134, 146]),
        ('planner/new_plan_amount', '새 계획의 분량: 사용자가 넣은 값', [157]),
        ('common/snackbar_one_line', '스낵바: 한 줄 말줄임', [184]),
        ('tracker/fullscreen_rotate_dial', '전체화면 타이머: 돌리면 원판 크기를 다시 맞춤', [199]),
        ('common/sheet_buttons_fixed', '시트: 버튼은 고정', [241, 248, 255, 267]),
        ('common/safe_area_edges', '안전 영역: 본문은 끝까지, 누르는 요소만 인셋을 피함', [321, 337]),
        ('tracker/result_sheet_inset', '측정 결과 창: 버튼은 아래 인셋 밖', [343]),
        ('common/full_menu_selection', '전체 메뉴: 지금 화면 선택 표시', [362]),
        ('analysis/graph_recent_30_days', "분석 그래프: '최근 30일 활동'", [383, 403]),
    ],
    'av_fixes': [
        ('dashboard/widget_settings_drag', '대시보드 설정: 손잡이로 순서 바꾸기, 끌어내려 빼기', [45, 65, 77]),
        ('planner_calendar/plan_record_toggle_style', '캘린더 계획/기록 칸: 켜진 칸 표시', [86]),
        ('common/theme_dot_colors', '측정 중 점·∞ 노란 점 색: 테마 색', [110, 122, 148]),
        ('onboarding/sub_input_focus', '나에게 맞추기 4/8: 하위 입력칸 포커스 유지', [166]),
    ],
    'az_decisions': [
        ('planner_infinite/selected_day_fill', '∞ 보기: 고른 날 표시', [48]),
        ('planner_calendar/date_popup', '연·월 보기: 날짜를 누르면 작은 창', [76, 128]),
        ('onboarding/measure_step_box', "나에게 맞추기 측정 방식: '지금 정하는 것' 상자", [156]),
        ('settings/default_timer_mode', '설정: 반 칸 모양 이름, 타이머 기본 모드', [178, 200]),
        ('planner_template/date_item_no_time', '날짜 항목: 시각 종류 없음', [218]),
    ],
    'bf_week_widget': [('dashboard/week_record_baseline', '일주일 기록: 고른 날은 기준선에 표시', None)],
    'bh_no_shadow': [('common/no_shadow', '그림자 없음', None)],
    'bi_time_wheel': [('common/time_wheel_look', '시각 휠: 모양과 만질 때 동작', None)],
    'calendar_day_start': [('planner_calendar/day_start_axis', '주·일 보기: 세로축은 하루 시작 시각부터', None)],
    'calendar_marks_l4': [('planner_template/date_items_and_dday', '템플릿 탭: 날짜 항목·D-day 넣기·고치기·지우기', None)],
    'calendar_redesign_f': [
        ('planner_calendar/week_view_cards', '주 보기: 계획·기록 카드, 보기 토글', [64, 89, 116]),
        ('planner_calendar/month_view_chips', '월 보기: 칩, +N', [154, 197]),
        ('planner_gantt/gantt_rows_and_toggle', '간트: 영역 줄 펼치기, 보기 토글', [220, 239]),
        ('planner_calendar/calendar_sizes_structure', '캘린더·간트: 크기마다 같은 구조', [262]),
    ],
    'calendar_show_z': [('planner_calendar/plan_record_show_toggle', '주·일 보기: 계획만·기록만, 카드 제목', None)],
    'catalog/catalog_shots': [('catalog/catalog_shots', '화면 스크린샷 모음(CATALOG_SHOTS=1일 때만)', None)],
    'cleanup_j': [
        ('planner_area/goal_graph_no_hint', '목표 그래프: 안내 문장 없음, 2층 경로', [11]),
        ('dashboard/reminder_card_remaining', "'오늘 남은 것'은 대시보드 리마인더 카드에", [37, 45]),
    ],
    'clock_fit_ac': [('tracker/clock_fits_cell', '시험 원·포모도로 원판: 칸 안에 그림', None)],
    'coachmark_frame': [('common/coachmark_in_frame', '처음 사용 안내: 틀 안에서도 강조 자리', None)],
    'coachmark_o': [('common/coachmark_first_visit', '처음 사용 안내와 ? 도움말', None)],
    'dashboard_study_levels_r': [('dashboard/today_study_levels', "'오늘 공부 시간' 위젯: 계층별 목록", None)],
    'dashboard_tap_au': [('dashboard/widget_tap_targets', "'오늘 공부 시간'·'확인 필요'를 누르면 가는 곳", None)],
    'dashboard_widgets_s': [('dashboard/widget_catalog', '대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태', None)],
    'date_item_dots_at': [('planner_template/date_item_dots', '날짜 항목: 달력 날짜 칸의 점', None)],
    'date_time_picker_x': [('common/date_time_picker', '일시 고르기 창', None)],
    'datetime_unify_t': [('common/time_range_input', '시간 범위 입력: 시작·끝 일시', None)],
    'drawer_q': [('common/full_menu_rows', '전체 메뉴: 줄 모양, 접고 펴기', None)],
    'exam_skip_j3': [('tracker/exam_skip_subject', '시험: 과목 넘기기 확인, 가운데 버튼', None)],
    'exam_timeline_h4': [('tracker/exam_timeline', '시험: 타임라인 표시 여부', None)],
    'first_run': [('onboarding/first_run_flow', '첫 실행: 로그인 → 나에게 맞추기 → 대시보드', None)],
    'fullscreen_clock_ratio': [('tracker/fullscreen_clock', '전체화면 시계: 크기 비율, 버튼 숨김', None)],
    'goal_graph_area_o': [('planner_area/goal_graph_area_pick', '목표 그래프: 영역 고르기', None)],
    'hierarchy_timer': [
        ('tracker/node_segments', '측정: 한 번에 노드 하나, 구간, 상위 시간', [71, 90, 117, 132, 147, 177, 196, 207]),
        ('tracker/measuring_target', '측정 화면: 대상 칸, 옮기기, 고르기 창', [229, 246, 276, 302, 321]),
        ('tracker/result_sheet_plans', '측정 결과 창: 계획 체크, 계층별 시간', [350, 382]),
        ('data/migration_v3_v4_measure', '저장 형식 v3 → v4: 기록·대상·측정 중', [440, 456, 473, 512, 525]),
    ],
    'holidays_l3': [('planner_calendar/holiday_marks', '월 보기: 공휴일·대체공휴일 표시', None)],
    'infinite_ba': [
        ('planner_infinite/column_heads', '∞ 보기: 1칸 폭 열 머리, 기간 줄', [57, 108]),
        ('planner_infinite/column_width_buttons', '∞ 보기: 1·3·7 버튼', [139, 169]),
        ('planner_infinite/anchor_dot_drag', '∞ 보기: 노란 점 끌기·자리', [189, 208, 230]),
        ('planner_infinite/folded_node_head', '∞ 보기: 접힌 노드 머리', [252, 304]),
    ],
    'infinite_head_aq': [('planner_infinite/left_head_layout', '∞ 보기: 왼쪽 위 머리 배치', None)],
    'infinite_head_aw': [('planner_infinite/left_head_merge', '∞ 보기: 연·월·특이사항 머리 병합, 본문 라벨', None)],
    'infinite_head_min3_bc': [('planner_infinite/head_min_three_rows', '∞ 보기: 머리는 최소 3줄', None)],
    'infinite_header_l1': [('planner_infinite/head_from_tree', '∞ 보기: 머리줄은 트리에서', None)],
    'infinite_labels_ai': [('planner_infinite/year_month_labels', '∞ 보기: 왼쪽 달력 연·월 라벨', None)],
    'infinite_lone_area_ar': [('planner_infinite/lone_area_merge', '∞ 보기: 하위 없는 영역 칸 병합', None)],
    'infinite_view_stage_b': [
        ('planner_infinite/no_side_detail', '∞ 보기: 오른쪽 상세 영역 없음', [38]),
        ('planner_infinite/anchor_dot_scroll', '∞ 보기: 노란 점과 스크롤', [48, 65, 95]),
        ('planner_infinite/endless_range', '∞ 보기: 범위 무한, 오늘 버튼', [117]),
        ('planner_infinite/cell_count_units', '∞ 보기: 단위별 칸 수 버튼', [137, 155]),
        ('planner_infinite/year_unit_layout', '∞ 보기: 연 단위 배치', [181, 205]),
    ],
    'input_host_y': [('common/input_screen_host', '입력 화면: 연 곳으로 돌아감, 나가기 확인', None)],
    'layout_overflow': [('overflow/layout_overflow', '화면별 overflow·두 줄 글자 검사', None)],
    'leave_block_j5': [('tracker/exam_leave_block', '시험 중: 트래커 밖으로 나가지 않음', None)],
    'measurement_rules': [
        ('tracker/one_measurement_at_a_time', '측정: 한 번에 하나, 측정 중 칸 이동', [120, 153, 163, 175, 188]),
        ('tracker/measurement_restore', '측정: 저장 → 다시 열기 복원', [218, 240]),
        ('tracker/background_elapsed', '측정: 백그라운드에 있던 시간 반영', [251, 262, 285]),
        ('tracker/exam_template_kind_storage', '시험 템플릿 종류: 저장 값', [305]),
    ],
    'motivation_empty_ap': [('settings/motivation_text_default', '동기부여 문구: 기본은 빈 값', None)],
    'motivation_hint_ax': [('settings/motivation_hint', '동기부여 문구 입력칸 힌트', None)],
    'nav_and_wrap': [
        ('common/prime_color_single_source', '프라임 컬러: 한 곳에서 정의', [86]),
        ('common/nav_selection', '내비게이션 선택 표시', [101, 121, 228]),
        ('common/truncated_text_reveal', '잘린 글자 전체 보기', [293, 309, 363, 372, 380]),
    ],
    'node_hide': [('planner_area/node_hide', '노드 숨기기·숨김 풀기', None)],
    'node_lifecycle_n': [('planner_area/node_lifecycle', '노드 생성·만료·삭제', None)],
    'notification_inbox': [
        ('common/inbox_badge', '알림 배지 숫자', [53, 86]),
        ('common/app_bar_actions', '앱 바 오른쪽 버튼', [59]),
        ('common/inbox_sections_actions', '알림함: 구역·순서, 처리', [113, 132, 158, 171, 218]),
        ('planner_infinite/notes_head_count', '∞ 보기 특이사항 머리: 처리할 것 개수', [242]),
        ('planner/no_reason_add_button', '플래너 도구 줄: 사유 추가 버튼 없음', [278]),
        ('planner/notes_list_handling', '특이사항 목록: 확인 항목 처리 창', [287]),
    ],
    'number_field_be': [('common/number_field', '숫자 입력칸', None)],
    'onboarding_area_ag': [('onboarding/first_area_step', '나에게 맞추기 4/8 첫 영역 만들기', None)],
    'onboarding_exam_preview_bb': [('onboarding/exam_preview', '나에게 맞추기 5/8 시험 미리보기', None)],
    'onboarding_kids_ay': [('onboarding/sub_node_limit', '나에게 맞추기 4/8 하위 노드 3개까지', None)],
    'onboarding_o': [('onboarding/steps_and_previews', '나에게 맞추기: 단계, 기본값, 미리보기, 둘러보기', None)],
    'period_template_calendar': [('planner_template/template_calendar_marks', '기간 템플릿의 캘린더 표시', None)],
    'period_template_manage': [('planner_template/template_manage', '기간 템플릿 관리: 캘린더에서 보기·편집·끝내기', None)],
    'plan_lane_tree': [
        ('planner/plan_input_node_tree', '계획 입력: 영역·노드 고르기 트리', [13]),
        ('planner/plan_hours_amount_saved', '시간식 계획: 시간 양 저장', [36]),
    ],
    'planner_design_l2': [('planner/design_settings', '플래너 디자인 설정', None)],
    'planner_toolbar_h3': [('planner/toolbar_period_row', '플래너 툴바: 기간 줄', None)],
    'planner_view_p': [('planner/view_and_unit_switch', '플래너: 보기 전환, 단위 전환', None)],
    'pomodoro_cycle_ah': [('onboarding/pomodoro_cycle_bar', '나에게 맞추기 포모도로 단계: 한 사이클 막대', None)],
    'reason_cover': [('planner/reason_cover', '사유가 든 날 덮기', None)],
    'red_day_marks_at': [('planner/red_day_settings', '빨간 날 설정', None)],
    'reminder_header_v': [('reminder/no_header_row', '리마인더: 본문 위 날짜·설정 줄 없음', None)],
    'reminder_input_u': [
        ('common/input_frame', '입력 화면 공통 틀: 버튼 고정, 줄바꿈', [65, 77, 87, 99, 105]),
        ('reminder/todo_add', '리마인더 추가: 투두', [157, 170]),
        ('reminder/review_add', '리마인더 추가: 복습', [206]),
        ('reminder/routine_add', '리마인더 추가: 루틴', [228, 250, 259, 267, 280, 316]),
    ],
    'reminder_stage_e': [('reminder/mini_tab_no_dot', '리마인더 미니 탭: 점 없음', None)],
    'seed_and_reset': [('data/seed_once_and_reset', '예시 데이터는 한 번만, 데이터 초기화', None)],
    'selection_ring': [('planner_infinite/selection_ring', '∞ 보기: 선택 테두리', None)],
    'selection_style_aj': [('common/selection_style', '고르기 표시: 드롭다운·칩·메뉴·시트', None)],
    'selection_style_ak': [('planner/toolbar_selection_style', '플래너 툴바: 단위 전환·보기 버튼 선택 표시', None)],
    'settings_behavior': [
        ('settings/motivation_save', '설정: 동기부여 문구 저장', [65]),
        ('settings/timer_defaults', '설정: 타이머 기본값 입력', [103]),
        ('settings/review_intervals', '설정: 복습 간격, 미루기 제한', [165, 202]),
        ('settings/color_pairs', '설정·트래커: 포모도로 색 쌍', [231, 293, 354]),
        ('settings/top_chips', '설정 상단 칩', [321]),
        ('settings/removed_items', '설정: 없앤 항목', [386]),
        ('onboarding/entry_and_back', '나에게 맞추기: 첫 실행과 설정에서 들어올 때', [400, 411]),
    ],
    'side_nav_fit': [('common/side_nav_width', '왼쪽 서랍·레일: 폭, 하위 메뉴 선택', None)],
    'stage_d_charts': [
        ('dashboard/week_time_graph', '주간 시간 그래프(대시보드·분석 공용)', [29, 54, 75]),
        ('analysis/graph_view_layout', '분석 그래프 뷰: 배치', [86, 132]),
    ],
    'structure_add_o': [('planner_area/structure_add_inline', '구조 편집: 그 자리에서 영역·하위 추가', None)],
    'study_time_union_aa': [('dashboard/today_study_overlap', "'오늘 공부 시간': 겹치는 기록, 일주일 기록 범례", None)],
    'sync_backup': [
        ('account_sync/sync_requests', '동기화: 요청, 실패, 충돌', [88, 101, 119, 128, 142, 155, 183]),
        ('account_sync/backup_file', '백업: 파일 내보내기·가져오기', [211, 244]),
        ('data/migration_v18_v19_account', '저장 형식 v18 → v19: 계정의 서버 판·지문', [254]),
    ],
    'today_study_graphs_an': [('dashboard/today_study_graphs', "'오늘 공부 시간' 그래프 세 가지", None)],
    'tracker_controls': [
        ('tracker/pomodoro_controls', '포모도로 조작 버튼: 취소·시작·정지', [76, 99, 126]),
        ('tracker/stopwatch_no_level_times', '스톱워치: 계층별 시간 없음', [148]),
        ('tracker/mini_tab_no_shadow', '트래커 미니 탭: 그림자 없음', [157]),
        ('tracker/number_style_sheet', '숫자 표시 시트: 가로 폰', [175]),
        ('tracker/dial_stars', '포모도로 원판: 별과 눈금', [196]),
    ],
    'tracker_skeleton': [
        ('tracker/log_list_sort', '트래커 기록: 노드별 합계·시간순, 정렬', [103]),
        ('tracker/safe_area', '트래커: 안전 영역', [138, 155, 165]),
        ('tracker/skeleton_same_places', '트래커 공통 골격: 세 칸의 자리', [186, 216]),
        ('tracker/result_sheet_buttons', '측정 결과 창: 버튼이 보임', [260, 289]),
        ('tracker/exam_tab', '시험 칸: 취소, 앱 바, 템플릿 고르기', [318, 340, 350]),
        ('tracker/screen_layout', '트래커 화면 배치: 시계 크기, 목차줄, 휴식 토글, 복합 시험', [381, 402, 416, 447, 457]),
    ],
    'tracker_tabs': [
        ('tracker/pomodoro_remaining_calc', '포모도로 칸: 남은 시간 계산', [82, 89, 95, 101, 107, 112]),
        ('tracker/tabs_and_views', '트래커 칸과 보기 캡슐', [120, 133, 158]),
        ('tracker/view_swipe', '트래커 보기 스와이프', [189, 253, 267, 281, 319, 352]),
        ('tracker/stopwatch_laps', '스톱워치: 구간 기록·목록', [367, 395, 476]),
        ('tracker/tab_lock_while_measuring', '측정 중: 다른 측정 칸으로 못 감', [453]),
    ],
    'unit/seed_integrity': [('data/seed_integrity', '예시 데이터가 앱 데이터 규칙과 맞는지', None)],
    'unit/storage': [('account_sync/storage_fallback', '저장소: SharedPreferences 폴백(웹)', None)],
    'wheel_ae': [('settings/day_start_wheel', '하루 시작 시각 휠', None)],
    'widget': [('common/app_smoke', '앱 띄우기와 메인 페이지 전환', None)],
    # test/pure 안에서만 이름을 고치거나 나눈다
    'pure/datetime_unify_t': [('PURE/time_range_instants', '시간 범위는 시작·끝 일시로 저장하고 날은 계산', None)],
    'pure/study_time_union_aa': [('PURE/study_time_union', '공부 시간 합계: 기간 안으로 자르고 겹치는 시간은 한 번', None)],
    'pure/timer_and_date': [
        ('PURE/study_date_utils', '날짜 인덱스·하루 시작 경계 계산', [10, 18]),
        ('PURE/timer_settings_inherit', '타이머 설정 상속, 한 바퀴 길이', [59, 87]),
    ],
}
# 폴더 이름 → 표에 적을 기능 이름
FEATURE = {
    'dashboard': '대시보드', 'tracker': '트래커', 'planner': '플래너 공통', 'planner_infinite': '플래너 ∞ 보기',
    'planner_calendar': '플래너 캘린더 보기', 'planner_gantt': '플래너 간트', 'planner_area': '플래너 영역 관리',
    'planner_template': '플래너 템플릿', 'reminder': '리마인더', 'analysis': '분석', 'settings': '설정',
    'onboarding': '나에게 맞추기·첫 실행', 'account_sync': '계정·동기화', 'common': '공통',
    'data': '데이터(시드·초기화·저장 형식)', 'flows': '사용 흐름', 'catalog': '스크린샷 모음', 'overflow': 'overflow',
}
EXTRA_REASON = {
    'data': '페이지가 아니라 저장 규칙(CLAUDE.md "데이터")을 보는 테스트라 따로 묶었다.',
    'flows': '여러 페이지를 이어 가는 흐름이라 한 페이지에 넣을 수 없다.',
    'catalog': '확인(expect) 없이 스크린샷만 찍는다.',
}
# render_tests.md 구성 요소 → 폴더 이름
COMP = [
    ('창 크기 구간별 overflow', 'overflow'), ('글자 배율', 'text_scale'), ('한 줄 + 말줄임', 'one_line_ellipsis'),
    ('잘린 글자', 'truncated_reveal'), ('ChipRow', 'chip_row'), ('입력칸', 'text_input'), ('내비게이션 선택', 'nav_selection'),
    ('고르기 표시', 'selection_style'), ('공통 골격', 'common_skeleton'), ('버튼 고정', 'fixed_buttons'), ('안전 영역', 'safe_area'),
    ('그림자 없음', 'no_shadow'), ('회색 처리', 'gray_fill'), ('비율로 크기', 'ratio_size'), ('상시 설명', 'no_standing_text'),
    ('처음 사용 안내', 'coachmark_help'), ('스낵바', 'snackbar'), ('형태는 창 크기', 'fixed_form'), ('시각 휠', 'time_wheel'),
    ('숫자 입력칸', 'number_field'), ('날짜 입력', 'date_picker'), ('∞ 보기 머리', 'infinite_head'), ('∞ 보기 노란 점', 'infinite_anchor_dot'),
    ('∞ 보기 고른 날', 'infinite_selected_day'), ('연·월 보기 날짜', 'date_popup'), ('주·일 보기 종일', 'no_all_day_row'), ('빨간 날', 'red_days'),
    ('날짜 항목 점', 'date_item_dots'), ('기간 템플릿의 캘린더', 'template_calendar_marks'), ('사유가 든 날', 'reason_cover'),
    ('나에게 맞추기 화면', 'onboarding'), ('대시보드 일주일', 'week_record_baseline'), ("대시보드 '오늘", 'today_study_graphs'),
    ('루틴 수량', 'routine_amount_sheet'), ('시간 범위 입력', 'time_range_fields'), ('습관 권유', 'habit_pill'), ('D-day', 'dday'),
    ('빈 상태', 'empty_state'),
]


def comp_dir(title):
    for k, v in COMP:
        if title.startswith(k):
            return v
    return 'other'


def old_key(f):
    s = f[5:] if f.startswith('test/') else f
    return s[:-len('_test.dart')] if s.endswith('_test.dart') else s


rows = []  # 선언마다
targets = collections.OrderedDict()  # 새 경로 → dict(old, title, lines[], cls)
for t in T:
    f, k = t['f'], old_key(t['f'])
    if f.startswith('integration_test/'):
        rows.append((t, f, '옮기지 않음(기기에서 도는 통합 테스트 자리)'))
        continue
    if k not in SPEC:
        assert f.startswith('test/pure/'), f
        rows.append((t, f, '그대로'))
        continue
    spec = SPEC[k]
    hit = None
    for path, title, lines in spec:
        if lines is None or t['line'] in lines:
            hit = (path, title)
            break
    assert hit, (f, t['line'], t['name'])
    path, title = hit
    folder, name = path.split('/')
    if folder == 'PURE':
        new = f'test/pure/{name}_test.dart'
    elif folder == 'catalog':
        new = f'test/render/catalog/{name}_test.dart'
    elif folder == 'overflow':
        new = f'test/render/overflow/{name}_test.dart'
    elif t['cls'] == '그리기':
        new = f'test/render/{comp_dir(t["comp"])}/{name}_test.dart'
    else:
        new = f'test/logic/{folder}/{name}_test.dart'
    if mode == 'map':
        new = RN['by_decl'].get(f'{f}:{t["line"]}', RN['moves'].get(new, new))
        title = TITLE_FIX.get(new, title)
    d = targets.setdefault(new, dict(old=f, title=title, lines=[], cls=set(), refs=[], folder=folder))
    assert d['old'] == f, ('두 옛 파일이 같은 새 파일로 감', new, d['old'], f)
    d['lines'].append(t['line'])
    d['cls'].add(t['cls'])
    for r in t['refs']:
        if r not in d['refs']:
            d['refs'].append(r)
    rows.append((t, f, new))
for k, spec in SPEC.items():
    for path, title, lines in spec:
        for ln in lines or []:
            src = f'test/{k}_test.dart'
            assert any(t['f'] == src and t['line'] == ln for t in T), ('표에 적은 줄에 선언이 없음', k, ln)
# 선언이 없는 입구 파일
ENTRY = {'test/flows/flows_1210_test.dart': ('test/logic/flows/usage_flows_test.dart', '사용 흐름 F1~F10을 위젯 테스트 실행기로 돌리는 입구(선언은 integration_test/flows_1210.dart)')}

SRCNAME = {'C': 'CLAUDE.md', 'D': 'spec/decisions.md', 'B': 'spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md', 'P': 'spec/ver.1.0.1/study_tracker 1.0.1 페이지와 연결 (최신).md'}


def esc(s):
    return s.replace('|', '\\|')


if mode == 'map':
    M = ['# 테스트 파일 분리 표 (2026-12-13)', '',
         '`spec/tests/queue_1213b.md`의 1단계. 테스트 선언마다 옛 위치와 새 파일을 적었다. 이 표대로 옮긴다.', '',
         '## 나눈 기준', '',
         '- 로직(`test/logic/<기능>/`): 분류가 "로직", "둘 다"인 선언. "둘 다"는 쪼개지 않고 로직 쪽에 둔다(쪼갤지 사용자 판단 필요).',
         '- 그리기(`test/render/<구성 요소>/`): 분류가 "그리기"인 선언. 구성 요소는 `render_tests.md`의 구성 요소 가운데 그 테스트가 맞는 첫 번째(좁은 구성 요소 먼저, overflow·글자 배율·한 줄은 맨 뒤)다. 어디에도 맞지 않던 10개 파일(`other`)은 2026-12-13 밤에 하나씩 보고 구성 요소 폴더나 기능 폴더로 옮겼다(`queue_1213c.md` 1번). 이름이 겹치던 파일도 그때 고쳤다(2번).',
         '- 순수(`test/pure/`): 경로는 그대로. 작업 묶음 글자가 붙은 파일 이름만 고치고, 두 기능이 섞인 파일 하나만 나눈다.',
         '- 이 표의 분류 칸은 나누던 때(글자 규칙)의 값이다. 지금 판정은 `spec/tests/tools/judgments.json`(본문을 읽어 다시 판정)이다.',
         '- 2026-12-13 밤 `queue_1213d.md` 1번: 그 판정에 맞춰 `test/logic/`의 "그리기" 44개를 `test/render/<구성 요소>/`로, `test/render/`의 "둘 다" 1개를 `test/logic/`으로 옮겼다. 그리기와 로직이 섞인 파일은 나눴다. 새 파일 열은 옮긴 뒤 자리다.',
         '- 새 파일 하나는 옛 파일 하나에서만 나온다(보조 함수를 그대로 가져가 테스트 내용이 바뀌지 않게 하려고). 그래서 같은 기능 폴더 안에서 파일을 잘게 나눴다.',
         '- `integration_test/`는 옮기지 않는다(기기에서 도는 자리). `test/flutter_test_config.dart`, `test/helpers/`도 그대로다.', '',
         '## 기능 폴더', '', '| 폴더 | 기능 | `페이지와 연결 (최신)`에 없는 묶음이면 이유 |', '|---|---|---|']
    used = collections.OrderedDict()
    for new, d in targets.items():
        p = new.split('/')
        if p[1] == 'logic':
            used.setdefault(p[2], 0)
            used[p[2]] += 1
    for fo in FEATURE:
        if fo in used or fo in ('flows',):
            M.append(f'| `test/logic/{fo}/` | {FEATURE[fo]} | {EXTRA_REASON.get(fo, "")} |')
    M += ['', '그리기 폴더(`test/render/<구성 요소>/`):', '', '| 폴더 | `render_tests.md` 구성 요소 |', '|---|---|']
    rdirs = sorted({new.split('/')[2] for new in targets if new.startswith('test/render/')})
    title_of = {v: k for k, v in COMP}
    for r in rdirs:
        M.append(f'| `test/render/{r}/` | {title_of.get(r, "스크린샷 모음")} |')
    M += ['', '## 새 파일 목록', '', '| 새 파일 | 기능 | 선언 수 | 분류 | 옛 파일 |', '|---|---|---|---|---|']
    for new, d in sorted(targets.items()):
        M.append(f'| `{new}` | {esc(d["title"])} | {len(d["lines"])} | {" · ".join(sorted(d["cls"]))} | `{d["old"]}` |')
    for old, (new, title) in ENTRY.items():
        M.append(f'| `{new}` | {esc(title)} | 0 | — | `{old}` |')
    M += ['', f'새 파일 {len(targets) + len(ENTRY)}개. 선언 {len(rows)}개 가운데 옮기는 것 {sum(1 for r in rows if r[2].startswith("test/") and r[2] != r[1])}개, 그대로 두는 것 {sum(1 for r in rows if not (r[2].startswith("test/") and r[2] != r[1]))}개.', '',
          '## 선언별 표', '', '| 옛 위치 | 테스트 이름 | 분류 | 새 파일 |', '|---|---|---|---|']
    for t, f, new in rows:
        mark = ' (쪼갤지 사용자 판단 필요)' if t['cls'] == '둘 다' else ''
        M.append(f'| `{f}:{t["line"]}` | {esc(t["name"])} | {t["cls"]}{mark} | {"`" + new + "`" if new.startswith("test/") else new} |')
    open(f'{repo}/spec/tests/split_map_1213.md', 'w').write('\n'.join(M) + '\n')
    json.dump(dict(targets={k: dict(old=v['old'], title=v['title'], lines=v['lines'], refs=v['refs']) for k, v in targets.items()},
                   entry={k: list(v) for k, v in ENTRY.items()}),
              open(f'{repo}/spec/tests/split_map_1213.json', 'w'), ensure_ascii=False, indent=1)
    print('새 파일', len(targets) + len(ENTRY), '선언', len(rows), collections.Counter(n.split('/')[1] if n.startswith('test/') else 'x' for _, _, n in rows))
    sys.exit(0)

# ───────────────────────── apply


def match(s, i, o, c):
    """s[i]==o 에서 짝이 맞는 c 의 위치(문자열·주석은 건너뜀)."""
    depth, n, q = 0, len(s), None
    while i < n:
        ch = s[i]
        if q:
            if ch == '\\':
                i += 2
                continue
            if s.startswith(q, i):
                i += len(q)
                q = None
                continue
        else:
            if s.startswith("'''", i) or s.startswith('"""', i):
                q = s[i:i + 3]
                i += 3
                continue
            if ch in '\'"':
                q = ch
            elif s.startswith('//', i):
                j = s.find('\n', i)
                i = n if j < 0 else j
                continue
            elif ch == o:
                depth += 1
            elif ch == c:
                depth -= 1
                if depth == 0:
                    return i
        i += 1
    raise ValueError('짝 없음')


def line_starts(s):
    out = [0]
    for m in re.finditer('\n', s):
        out.append(m.end())
    return out


def stmt_end(s, e):
    """닫는 괄호 뒤의 ; 와 줄 끝까지."""
    j = e + 1
    while j < len(s) and s[j] in ' \t':
        j += 1
    if j < len(s) and s[j] == ';':
        j += 1
    while j < len(s) and s[j] in ' \t':
        j += 1
    if j < len(s) and s[j] == '\n':
        j += 1
    return j


def with_comments(s, a):
    """a(줄 시작)의 바로 위에 붙은 주석 줄까지 올린다."""
    while True:
        p = s.rfind('\n', 0, a - 1)
        line = s[p + 1:a]
        if line.strip().startswith('//') and a > 0:
            a = p + 1
        else:
            return a


def subset(src, keep):
    """keep(선언 줄 번호 집합)만 남긴 파일 내용."""
    ls = line_starts(src)
    L = src.split('\n')
    decls, conts = [], []
    for i, l in enumerate(L):
        m = re.match(r'^(\s*)(testWidgets|test)\(', l)
        if m:
            a = ls[i]
            e = match(src, a + l.index('('), '(', ')')
            decls.append((i + 1, a, stmt_end(src, e)))
            continue
        m = re.match(r'^(\s*)group\(', l)
        if m:
            a = ls[i]
            e = match(src, a + l.index('('), '(', ')')
            conts.append((a, stmt_end(src, e), False, i + 1))
            continue
        m = re.match(r'^(\s*)(for|if) \(', l)
        if m:
            a = ls[i]
            pe = match(src, a + l.index('('), '(', ')')
            j = pe + 1
            while src[j] in ' \t\n':
                j += 1
            if src[j] != '{':
                continue
            be = match(src, j, '{', '}')
            rest = src[be + 1:be + 8].lstrip()
            conts.append((a, stmt_end(src, be), rest.startswith('else'), i + 1))
    cuts = []
    for a, b, has_else, ln in conts:
        inside = [d for d in decls if a <= d[1] and d[2] <= b]
        assert not (inside and has_else), ('if-else 안의 테스트는 다루지 않음', ln)
        if inside and not any(d[0] in keep for d in inside):
            cuts.append((with_comments(src, a), b))
    for ln, a, b in decls:
        if ln not in keep:
            cuts.append((with_comments(src, a), b))
    # 바깥 것부터, 겹치는 안쪽 것은 버림
    cuts.sort(key=lambda x: (x[0], -x[1]))
    merged = []
    for a, b in cuts:
        if merged and a < merged[-1][1]:
            continue
        merged.append((a, b))
    out, p = [], 0
    for a, b in merged:
        out.append(src[p:a])
        p = b
    out.append(src[p:])
    return re.sub(r'\n{3,}', '\n\n', ''.join(out))


def rel_imports(src, old, new):
    od, nd = os.path.dirname(f'{APP}/{old}'), os.path.dirname(f'{APP}/{new}')

    def fix(m):
        p = m.group(2)
        if p.startswith(('package:', 'dart:')):
            return m.group(0)
        ap = os.path.normpath(os.path.join(od, p))
        return f"{m.group(1)}'{os.path.relpath(ap, nd)}'"
    return re.sub(r"^(import |export |part )'([^']+)'", fix, src, flags=re.M)


def header(src, old, title, refs):
    L = src.split('\n')
    i = 0
    while i < len(L) and L[i].startswith('//'):
        i += 1
    oldhead = L[:i]
    rs = ', '.join(f'{SRCNAME[r[0]]}:{r[1:]}' for r in refs) if refs else '근거 못 찾음'
    h = [f'// 기능: {title}', f'// 근거: {rs}', f'// 옮기기 전: {old}']
    if oldhead:
        h += ['//', '// 옮기기 전 머리말:'] + oldhead
    return '\n'.join(h + L[i:])


made = []
for new, d in targets.items():
    old = d['old']
    src = open(f'{APP}/{old}').read()
    allold = {t['line'] for t in T if t['f'] == old}
    keep = set(d['lines'])
    body = src if keep == allold else subset(src, keep)
    body = header(rel_imports(body, old, new), old, d['title'], d['refs'])
    os.makedirs(os.path.dirname(f'{APP}/{new}'), exist_ok=True)
    made.append((new, body))
for old, (new, title) in ENTRY.items():
    src = open(f'{APP}/{old}').read()
    made.append((new, header(rel_imports(src, old, new), old, title, [])))
    os.makedirs(os.path.dirname(f'{APP}/{new}'), exist_ok=True)
olds = sorted({d['old'] for d in targets.values()} | set(ENTRY))
for o in olds:
    os.remove(f'{APP}/{o}')
for new, body in made:
    assert not os.path.exists(f'{APP}/{new}'), new
    open(f'{APP}/{new}', 'w').write(body)
print('만든 파일', len(made), '지운 옛 파일', len(olds))
