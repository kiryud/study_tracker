import 'dart:math' as math;

import '../core/enum/app_enums.dart';
import '../core/utils/app_clock.dart';
import '../core/utils/study_date_utils.dart';
import 'domain_models.dart';
import 'app_state_migration.dart';
import 'day_window.dart';
import 'node_lifecycle.dart';
import 'node_tree.dart';
import 'pomodoro_color_pair.dart';
import 'korean_holidays.dart';
import 'red_days.dart';
import 'calendar_marks.dart';
import 'periodic_review.dart';

class AppState {
  AppState({
    required this.initialized,
    required this.hasCompletedOnboarding,
    required this.user,
    required this.themeSetting,
    required this.todayIndex,
    required this.nowEpochMs,
    // 내비게이션 & 화면 상태
    required this.mainTab,
    required this.plannerSubTab,
    required this.trackerSubTab,
    required this.analysisSubTab,
    required this.reminderBranch,
    this.reminderReviewKind = ReviewKind.interval,
    required this.railCollapsed,
    this.railCollapsedCompact = true,
    required this.pinnedPlannerMain,
    this.examTemplateId = '',
    required this.settingsAnchor,
    this.pendingReasonCheckId,
    this.plannerRequest,
    this.trackerLogFocusDay,
    // 대시보드 설정
    required this.showMotivationBand,
    required this.motivationQuote,
    required this.dashboardWidgets,
    required this.dashboardPeriods,
    required this.dashboardCompare,
    // 플래너 상태 및 설정
    required this.weekStartDay,
    required this.dayStartTime,
    this.pastDayStarts = const [],
    this.redDays = const RedDaySettings(),
    this.dateItems = const [],
    this.ddays = const [],
    required this.pushReviewEnabled,
    required this.pushRoutineEnabled,
    required this.plannerView,
    required this.calendarUnit,
    required this.ganttUnit,
    required this.plannerInputMode,
    required this.calendarCursorDay,
    required this.selectedBarId,
    required this.selectedDayIndex,
    // ∞ 보기 상태 (ver.1.0.1)
    required this.infiniteUnit,
    required this.barPrecision,
    required this.infiniteCalExpanded,
    required this.collapsedColumns,
    required this.infiniteLaneCells,
    required this.laneCells,
    required this.infiniteAnchorLine,
    this.calendarShow = CalendarShow.both,
    this.calendarOverlay = false,
    this.ganttOpen = const {},
    this.todayJumpSeq = 0,
    required this.selectedHeaderKey,
    // 노드 & 플래너 데이터
    required this.nodes,
    required List<LaneTarget> lanes,
    required this.goalNodes,
    this.goalGraphAreaId,
    this.seenCoachmarks = const [],
    this.goalGates = const {},
    this.goalEdges = const [],
    this.nodeLinks = const [],
    required this.periodPriorities,
    required this.bars,
    required this.schedules,
    required this.plannerRecords,
    required this.checks,
    required this.reasons,
    required this.templates,
    // 트래커 설정 & 데이터
    required this.pomoView,
    this.trackerStartMode = TrackerStartMode.pomodoro,
    required this.numberSkin,
    required this.pomoBreak,
    required this.examView,
    required this.pomoColorId,
    required this.customPomoPairs,
    required this.pomoAuraEnabled,
    required this.keepScreenAwake,
    required this.confirmTargetMove,
    required this.defaultFocusMin,
    required this.defaultBreakMin,
    required this.trackerTarget,
    required this.activeRun,
    required this.activeExamRun,
    required this.pendingStopResult,
    this.measureClock,
    this.crashFixLogId,
    required this.trackerLogs,
    required this.examTemplates,
    required this.isTimerFullscreen,
    required this.isFullscreenRotated,
    // 리마인더 설정 & 데이터
    required this.reviewIntervals,
    required this.maxPostponements,
    required this.missDelayDays,
    this.weeklyReviewWeekday = defaultWeeklyReviewWeekday,
    this.intervalReviewMinute = defaultReviewMinute,
    this.dailyReviewMinute = defaultReviewMinute,
    this.weeklyReviewMinute = defaultReviewMinute,
    this.periodicReviewSinceDay,
    this.reviewMarks = const [],
    required this.routines,
    required this.reviews,
    required this.todos,
    // 분석 & 회고 데이터
    required this.customAnalysisViews,
    required this.retros,
    this.editingRetroDraft,
  }) : assert(weekStartDay >= 0 && weekStartDay < 7, '주 시작 요일은 0(월)~6(일)'),
       assert(
         activeRun == null || activeExamRun == null,
         '측정은 한 번에 하나: 일반 타이머와 시험이 동시에 진행될 수 없다',
       ),
       lanes = _bindLanes(lanes, treeOf(nodes));

  /// 지금 측정 중인 칸. 측정이 없으면 null.
  /// "측정 중인가"는 모든 곳이 이 값 하나로 판단한다.
  TrackerSubTab? get measuringTab =>
      activeExamRun != null ? .exam : activeRun?.kind.tab;

  bool get isMeasuring => measuringTab != null;

  /// 처리하지 않은 결과 창이 속한 칸(시험이면 시험, 아니면 멈춘 측정의 칸)
  TrackerSubTab? get pendingResultTab {
    final res = pendingStopResult;
    if (res == null) return null;
    return res.isExam ? .exam : activeRun?.kind.tab;
  }

  /// 내비게이션(하단 내비·레일·서랍·전체 메뉴)으로 트래커 밖에 나갈 수 없는
  /// 이유. null이면 나갈 수 있다. 시험 중에는 트래커에 머문다(J-5).
  LeaveBlock? get leaveBlock => activeExamRun != null ? .examRunning : null;

  /// 메인 탭 [tab]으로 옮길 수 없는 이유. 트래커로 가는 것과 화면 안
  /// 바로가기([viaShortcut], 예: 기록의 '플래너 기록으로 가기')는 늘 된다.
  LeaveBlock? mainNavBlock(MainNavTab tab, {bool viaShortcut = false}) =>
      tab == .tracker || viaShortcut ? null : leaveBlock;

  /// 진행 중인 시험의 템플릿(시작할 때의 복사본). 시험이 없으면 null.
  ExamTemplate? get activeExamTemplate => activeExamRun?.template;

  /// [sub] 칸을 열 수 없는 이유. null이면 열 수 있다.
  /// - 결과 창이 떠 있으면 지금 칸에만 머문다.
  /// - 측정 중이면 측정 칸과 기록(보기)만 열린다.
  TrackerBlock? trackerNavBlock(TrackerSubTab sub) {
    if (pendingStopResult != null) {
      return sub == trackerSubTab ? null : .pendingResult;
    }
    final m = measuringTab;
    if (m == null || sub == m || sub == .log) return null;
    return .measuring;
  }

  /// 새 측정(포모도로·스톱워치·시험)을 시작할 수 없는 이유. null이면 시작 가능.
  TrackerBlock? get startBlock {
    if (pendingStopResult != null) return .pendingResult;
    if (isMeasuring) return .measuring;
    return null;
  }

  /// 시험 칸의 템플릿: 고른 것, 없으면 첫 템플릿, 템플릿이 없으면 null
  ExamTemplate? get selectedExamTemplate =>
      examTemplates.where((t) => t.id == examTemplateId).firstOrNull ??
      examTemplates.firstOrNull;

  /// 저장 형식 버전. 1: 줄에 area·path 저장 / 2: 1층 노드 트리(nodes)
  static const schemaVersion = 40;

  /// 노드 목록마다 트리를 한 번만 만든다.
  static final _trees = Expando<NodeTree>('NodeTree');
  static NodeTree treeOf(List<TreeNode> nodes) =>
      _trees[nodes] ??= NodeTree(nodes);

  /// 줄이 영역·경로를 트리에서 계산하도록 트리를 붙인다.
  static List<LaneTarget> _bindLanes(List<LaneTarget> lanes, NodeTree t) =>
      lanes.every((l) => identical(l.tree, t))
      ? lanes
      : [for (final l in lanes) l.withTree(t)];

  final bool initialized;
  final bool hasCompletedOnboarding;

  /// 첫 실행 흐름(로그인 → 나에게 맞추기)을 아직 거치지 않았다
  bool get needsFirstRun => initialized && !hasCompletedOnboarding;
  final UserAccount user;
  final ThemeSetting themeSetting;
  final int todayIndex;
  final int nowEpochMs;

  final MainNavTab mainTab;
  final PlannerSubTab plannerSubTab;
  final TrackerSubTab trackerSubTab;
  final AnalysisSubTab analysisSubTab;
  final ReminderBranch reminderBranch;

  /// 리마인더 복습 칸에서 보고 있는 종류(간격 / 일일 / 주간)
  final ReviewKind reminderReviewKind;
  final bool railCollapsed;

  /// 가로 폰(heightCompact)의 서랍 접힘. 처음엔 아이콘 레일. 저장하지 않는다
  /// (태블릿 접힘 [railCollapsed]와 따로).
  final bool railCollapsedCompact;
  final String pinnedPlannerMain; // 'planner' | 'areas'

  /// 시험 칸에서 고른 템플릿 id. 비었거나 없는 id면 첫 템플릿.
  final String examTemplateId;
  final String? settingsAnchor;

  /// 플래너에 사유 입력을 열어 달라는 일회성 요청(알림함·특이사항 목록에서).
  /// 저장하지 않고, 플래너가 받으면 바로 비운다.
  final String? pendingReasonCheckId;

  /// 플래너(계획 입력·영역 관리)에 무엇을 열어 달라는 일회성 요청(대시보드
  /// 위젯에서). 저장하지 않고, 받는 화면이 바로 비운다.
  final PlannerRequest? plannerRequest;

  /// 트래커 기록 칸에서 이 하루(하루 번호)의 목록을 보여 달라는 일회성
  /// 요청(대시보드 '오늘 공부 시간'). 저장하지 않고, 기록 칸이 바로 비운다.
  final int? trackerLogFocusDay;

  final bool showMotivationBand;
  final String motivationQuote;
  final List<String> dashboardWidgets;
  final Map<String, String> dashboardPeriods;

  /// 분석 위젯마다 비교 대상(위젯 id → [DashCompare] 키). 없으면 비교 안 함.
  final Map<String, String> dashboardCompare;

  /// 주 시작 요일(0=월 … 6=일)
  final int weekStartDay;

  /// 지금 하루 시작 시각
  final String dayStartTime;

  /// 예전 하루 시작 시각들(바꾼 순서대로). [dayOf]가 기록마다 그때 값을 쓴다.
  final List<DayStartSpan> pastDayStarts;

  /// 빨간 날 표시(플래너 디자인 설정)
  final RedDaySettings redDays;

  /// 하루 [day]를 빨간 날로 칠하는가(∞ 보기·모든 캘린더 공통)
  /// 하루 [day] 날짜 글자의 표시(공휴일 먼저, 그다음 요일). 없으면 null.
  /// 색 값은 화면 쪽 `dayTextColor`가 테마에서 정한다.
  DayMarkOf? dayMarkOf(int day) =>
      redDays.markOf(day, KoreanHolidays.kindOf(day));

  /// 템플릿 탭의 날짜 항목(사용자 입력, issues_1208b AT-2)
  final List<DateItem> dateItems;

  /// D-day(사용자 입력, issues_1208 L-4)
  final List<DDay> ddays;

  /// [day]가 사유 기간 안인가. 사유는 하루면 그날만, 여러 날이면 그 구간
  /// 전체를 플래너에서 덮는다(뼈대 설계 '사유').
  bool hasReasonOn(int day) =>
      reasons.any((r) => r.startDay <= day && day <= r.endDay);

  /// 하루 [day]에 드는 날짜 항목(넣은 순서)
  List<DateItem> dateItemsOn(int day) => [
    for (final e in dateItems)
      if (e.occursOn(day)) e,
  ];

  /// 하루 [day] 날짜 칸에 글자로 보일 D-day('D-30 수능'). 날짜 항목은 글자
  /// 대신 색 점이다(issues_1208b AT-3).
  List<String> marksOn(int day) => [
    for (final d in ddays)
      if (d.countOn(day) case final count?) '$count ${d.name}',
  ];

  /// [from]~[to] 날 사이 날짜 항목이 드는 이어진 날 묶음(첫날 순, 같은 날은
  /// 넣은 순). 여러 날 항목은 한 묶음으로 나온다.
  List<({DateItem item, int first, int last})> dateItemRunsIn(
    int from,
    int to,
  ) {
    final runs = <({DateItem item, int first, int last})>[];
    for (final e in dateItems) {
      int? start;
      for (var d = from; d <= to + 1; d++) {
        final on = d <= to && e.occursOn(d);
        if (on) {
          start ??= d;
        } else if (start != null) {
          runs.add((item: e, first: start, last: d - 1));
          start = null;
        }
      }
    }
    final order = {for (final (i, e) in dateItems.indexed) e.id: i};
    runs.sort(
      (a, b) => a.first != b.first
          ? a.first - b.first
          : order[a.item.id]! - order[b.item.id]!,
    );
    return runs;
  }

  /// 길게 누르기·마우스 올리기로 보일 그날 글자: D-day, 그다음 날짜 항목 이름
  List<String> markTipsOn(int day) => [
    ...marksOn(day),
    for (final e in dateItemsOn(day)) e.name,
  ];

  /// [epochMs] 순간에 쓰던 하루 시작 시각
  String dayStartAt(int epochMs) {
    for (final s in pastDayStarts) {
      if (epochMs < s.untilMs) return s.value;
    }
    return dayStartTime;
  }

  /// 측정 중인 세션 [run]의 열린 구간을 [atMs]에 닫은 구간 목록. 포모도로
  /// 휴식을 켰으면 휴식 부분은 뺀다(측정 중엔 모드를 못 바꿈).
  List<TimerSegment> closedSegmentsOf(ActiveTimerRun run, int atMs) {
    final f = run.focusMin, b = run.breakMin;
    final cycle = run.kind == .pomo && pomoBreak && f != null && b != null
        ? PomodoroCycle(focusMs: f * 60000, breakMs: b * 60000)
        : null;
    return run.segmentsClosedAt(
      atMs,
      nodeId: trackerTarget?.nodeId,
      barId: trackerTarget?.barId,
      cycle: cycle,
    );
  }

  /// 측정 중인 세션의 지금까지 구간(일시정지 중이면 멈춘 때까지). 아직
  /// 기록으로 저장되지 않은 시간이다. 측정 중이 아니면 빈 목록.
  List<TimerSegment> get liveSegments {
    final run = activeRun;
    if (run == null) return const [];
    return closedSegmentsOf(
      run,
      run.paused ? (run.pausedAtMs ?? nowEpochMs) : nowEpochMs,
    );
  }

  /// [epochMs] 순간이 속한 날(그때 쓰던 하루 시작 시각 기준). 기록의 날짜는
  /// 모두 이것으로 센다.
  int dayOf(int epochMs) => StudyDateUtils.dayIndexFromEpochMs(
    epochMs,
    dayStart: dayStartAt(epochMs),
  );

  /// 앱을 켤 때 트래커를 기본 모드로 연다(issues_1208b AZ-6). 재던 측정이나
  /// 시험, 결과 창이 남아 있으면 그 칸을 그대로 둔다.
  AppState withTrackerStartMode() {
    if (activeRun != null ||
        activeExamRun != null ||
        pendingStopResult != null) {
      return this;
    }
    return switch (trackerStartMode) {
      .pomodoro => copyWith(trackerSubTab: .pomo, pomoView: .dial),
      .countdown => copyWith(trackerSubTab: .pomo, pomoView: .countdown),
      .countup => copyWith(trackerSubTab: .stopwatch),
    };
  }

  /// 기록의 날: "한 일"은 그 날, 시간 기록은 시작한 날(하루 시작 시각 기준)
  int recordDayOf(PlannerRecord r) => r.untimedDay ?? dayOf(r.startMs!);

  /// 일정식 계획의 날(시작한 날)
  int scheduleDayOf(ScheduleBlock s) => dayOf(s.startMs);

  /// 하루 시작 시각을 바꾼 뒤: 시각 있는 계획의 날을 다시 계산
  AppState withTimedBarDays() =>
      copyWith(bars: [for (final b in bars) b.withDaysFrom(dayOf)]);

  /// 숫자 칸의 최소·최대(issues_1208b AS). 휠은 0~999를 돌고, 저장할 때 이
  /// 범위 밖이면 끝 값으로 되돌린다.
  static const focusMinRange = (min: 5, max: 180);
  static const breakMinRange = (min: 1, max: 60);
  static const maxPostponementsRange = (min: 1, max: 10);
  static const missDelayDaysRange = (min: 1, max: 7);

  /// 루틴 수량의 최소(최대는 없음)
  static const routineQtyMin = 0;

  /// [day]가 속한 주의 첫날(주 시작 요일 기준)
  int weekStartOf(int day) => StudyDateUtils.weekStartOf(day, weekStartDay);

  /// 일일·주간 복습 시작 날이 없으면 오늘로(처음 읽을 때·초기화 때 한 번)
  AppState withPeriodicReviewStart() => periodicReviewSinceDay != null
      ? this
      : copyWith(periodicReviewSinceDay: todayIndex);
  final bool pushReviewEnabled;
  final bool pushRoutineEnabled;

  /// 플래너 보기(∞ / 캘린더 / 간트, issues_1208 P)
  final PlannerView plannerView;

  /// 보기마다 따로 기억하는 연·월·주·일 단위(∞는 [infiniteUnit])
  final PlannerUnit calendarUnit;
  final PlannerUnit ganttUnit;

  /// [view]가 마지막으로 쓴 단위
  PlannerUnit unitOf(PlannerView view) => switch (view) {
    .infinite => infiniteUnit,
    .calendar => calendarUnit,
    .gantt => ganttUnit,
  };

  /// 지금 보기의 단위
  PlannerUnit get plannerUnit => unitOf(plannerView);

  /// 보기와 단위로 정해지는 본문 화면
  CalendarViewMode get calendarViewMode => switch (plannerView) {
    .infinite => .infinite,
    .gantt => .gantt,
    .calendar => switch (calendarUnit) {
      .year => .year,
      .month => .month,
      .week => .week,
      .day => .day,
    },
  };
  final PlannerInputMode plannerInputMode;
  final int calendarCursorDay;
  final String? selectedBarId;
  final int? selectedDayIndex;

  final PlannerUnit infiniteUnit;
  final BarPrecision barPrecision;
  final bool infiniteCalExpanded;
  final Map<String, bool> collapsedColumns;

  /// ∞ 보기 계획 열 한 칸(트랙)의 칸 수: [laneCellSteps] 중 하나. 좌측 상단
  /// 버튼이 모든 열을 이 값으로 맞춘다.
  final int infiniteLaneCells;

  /// 열마다 따로 정한 칸 수(없으면 [infiniteLaneCells])
  final Map<String, int> laneCells;

  /// ∞ 보기 목차 기준점(노란 점): 머리를 뺀 본문 맨 위에서 몇 번째 가로 격자선
  /// 인지(0 = 맨 위). 모든 단위가 같이 쓴다.
  final int infiniteAnchorLine;

  /// 주·일·월·간트 보기: 계획만 / 기록만 / 둘 다
  final CalendarShow calendarShow;

  /// 주·일 보기: true면 계획·기록을 한 칸에 겹쳐(색·테두리로 구분), false면
  /// 계획 | 기록 나란히
  final bool calendarOverlay;

  /// 간트 보기에서 펼친 노드 id. 처음은 비어 있어 영역 단위로 접혀 있다.
  final Set<String> ganttOpen;

  /// 오늘 버튼을 누른 횟수(저장하지 않음). ∞ 보기가 바뀌면 오늘로 옮긴다.
  final int todayJumpSeq;

  /// ∞ 보기 열 칸 수 단계
  static const laneCellSteps = [1, 3, 7];

  /// [laneId] 열의 칸 수
  int laneCellsOf(String laneId) => laneCells[laneId] ?? infiniteLaneCells;

  final String? selectedHeaderKey;

  /// 1층 노드 트리 (영역 = 루트)
  final List<TreeNode> nodes;

  /// [nodes]로 만든 트리
  NodeTree get tree => treeOf(nodes);

  // ── 노드 만료·삭제 (issues_1208 N) ──

  /// 하루 [day]의 하루 시작 순간(그날 쓰던 하루 시작 시각)
  int dayStartMsOf(int day) => DayWindow.of(this, day).fromMs;

  /// [id]와 그 자손 id
  Set<String> subtreeIds(String id) => {
    if (tree.contains(id)) id,
    for (final d in tree.descendants(id)) d.id,
  };

  /// 진행 중이거나 결과를 기다리는 측정이 [ids] 중 하나를 쟀는가(재는 중인
  /// 대상, 이번 측정의 닫힌 구간, 시험 과목, 결과 창 대상)
  bool measuresAny(Set<String> ids) {
    bool has(String? id) => id != null && ids.contains(id);
    final run = activeRun;
    if (run != null) {
      if (has(trackerTarget?.nodeId)) return true;
      if (run.segments.any((s) => has(s.nodeId))) return true;
    }
    final ex = activeExamRun;
    if (ex != null && ex.template.items.any((i) => has(i.laneId))) return true;
    final res = pendingStopResult;
    if (res != null) {
      if (has(res.target?.nodeId)) return true;
      if (res.segments.any((s) => has(s.nodeId))) return true;
      if (res.examOutcomes?.any((r) => has(r.laneId)) ?? false) return true;
    }
    return false;
  }

  /// [id]를 지우면 함께 지워지는 것의 개수
  NodeDeletionCounts deletionCountsOf(String id) {
    final ids = subtreeIds(id);
    return NodeDeletionCounts(
      descendants: ids.length - (ids.contains(id) ? 1 : 0),
      plans:
          bars.where((b) => ids.contains(b.laneId)).length +
          schedules.where((b) => ids.contains(b.laneId)).length,
      records:
          trackerLogs.where((l) => ids.contains(l.nodeId)).length +
          plannerRecords.where((r) => ids.contains(r.laneId)).length,
    );
  }

  /// [nodeId] 노드의 계획·기록이 캘린더와 ∞ 보기에 보이는 마지막 날. 만료
  /// 시각이나 숨긴 시각(자기·상위 중 가장 이른 것) 뒤에 시작하는 날부터는
  /// 보이지 않는다. 만료도 숨김도 없으면 null.
  int? lastShownDayOf(String? nodeId) {
    final expired = tree.nodeOf(nodeId)?.expiredAtMs;
    final hidden = tree.hiddenAtOf(nodeId);
    final at = expired == null
        ? hidden
        : (hidden == null ? expired : math.min(expired, hidden));
    if (at == null) return null;
    final d = dayOf(at);
    return dayStartMsOf(d) < at ? d : d - 1;
  }

  /// [nodeId] 노드의 항목이 [day]에 보이는가
  bool shownOn(String? nodeId, int day) {
    final last = lastShownDayOf(nodeId);
    return last == null || day <= last;
  }

  /// 새 계획·측정 대상으로 고를 수 있는 노드인가(있고, 만료되지 않았고,
  /// 자기도 상위도 숨기지 않음)
  bool isPickableNode(String? id) {
    final n = tree.nodeOf(id);
    return n != null && !n.isExpired && tree.hiddenAtOf(id) == null;
  }

  final List<LaneTarget> lanes;
  final Map<String, GoalNode> goalNodes;

  /// 영역 관리 목표 그래프에 보일 영역(루트 노드 id, issues_1208 O-4).
  /// 비었거나 없는 영역이면 [goalGraphArea]가 첫 영역을 고른다.
  final String? goalGraphAreaId;

  /// 끝까지 보거나 건너뛴 처음 사용 안내(코치마크) 화면 id(issues_1208 O-9).
  /// 데이터를 초기화하면 비어 다시 뜬다.
  final List<String> seenCoachmarks;

  /// 목표 그래프의 'n개 중 k개' 관문
  final Map<String, SequenceGate> goalGates;

  /// 목표 그래프 간선(층별)
  final List<GoalEdge> goalEdges;

  /// 분석 그래프의 동일·연관 연결
  final List<NodeLink> nodeLinks;
  final List<PeriodPriorityRule> periodPriorities;
  final List<PlanBar> bars;
  final List<ScheduleBlock> schedules;
  final List<PlannerRecord> plannerRecords;
  final List<PlanCheckItem> checks;
  final List<ReasonPeriod> reasons;
  final List<PeriodTemplate> templates;

  /// 포모도로 칸의 보기(원판 | 카운트다운). 같은 측정의 보기라 측정 중에도 바뀐다.
  final PomoView pomoView;

  /// 트래커를 열 때(앱을 켤 때) 처음 보이는 방식(설정 '기본 모드')
  final TrackerStartMode trackerStartMode;
  final NumberSkin numberSkin;

  /// 포모도로 휴식: 켜면 집중 뒤에 휴식(사이클), 끄면 쉬지 않고 한 바퀴를
  /// 집중+휴식 길이로 돈다(바퀴마다 별).
  final bool pomoBreak;

  /// 시험 칸 시계 보기(막대 | 원)
  final ExamView examView;

  /// 고른 포모도로 색 쌍 id (기본 프리셋 또는 직접 만든 쌍)
  final String pomoColorId;

  /// 직접 만든 색 쌍 (기본 프리셋은 [PomodoroColorPair.builtIns])
  final List<PomodoroColorPair> customPomoPairs;

  /// 기본 프리셋 + 직접 만든 쌍
  List<PomodoroColorPair> get pomoPairs => [
    ...PomodoroColorPair.builtIns,
    ...customPomoPairs,
  ];

  /// 지금 쓰는 색 쌍. 없으면 토마토.
  PomodoroColorPair get pomoPair =>
      pomoPairs.where((p) => p.id == pomoColorId).firstOrNull ??
      PomodoroColorPair.builtIns.first;
  final bool pomoAuraEnabled;
  final bool keepScreenAwake;

  /// 측정 중 대상을 옮길 때 "지금 → 앞으로" 확인 창을 띄울지. 끄면 묻지
  /// 않고 바로 옮긴다(뼈대 설계 '측정 중에 대상 옮기기').
  final bool confirmTargetMove;
  final int defaultFocusMin;
  final int defaultBreakMin;
  final TrackerTarget? trackerTarget;
  final ActiveTimerRun? activeRun;
  final ActiveExamRun? activeExamRun;
  final StopResultPayload? pendingStopResult;

  /// 측정(일반·시험) 중의 시계. 측정이 없으면 null.
  final MeasureClock? measureClock;

  /// 앱이 죽은 측정을 기록으로 남긴 뒤 열 '기록 고치기' 창의 기록
  final String? crashFixLogId;
  final List<TrackerLogEntry> trackerLogs;
  final List<ExamTemplate> examTemplates;
  final bool isTimerFullscreen;
  final bool isFullscreenRotated;

  final List<int> reviewIntervals;
  final int maxPostponements;
  final int missDelayDays;

  /// 주간 복습 요일(0=월 … 6=일)
  final int weeklyReviewWeekday;

  /// 간격·일일·주간 복습 알림 시각(시계 분, 되풀이되는 시각). 간격 복습은
  /// 예정일의 이 시각에 알린다(뼈대 (최신):66, 609).
  final int intervalReviewMinute;
  final int dailyReviewMinute;
  final int weeklyReviewMinute;

  /// 일일·주간 복습을 쓰기 시작한 날. 이 앞 날·주에는 일일·주간 복습이
  /// 없다(기능이 없던 때를 놓친 것·안 함으로 세지 않는다). 처음 읽을 때 정함.
  final int? periodicReviewSinceDay;

  /// 일일·주간 복습에서 사용자가 한 것(체크, 미루기)
  final List<PeriodicReviewMark> reviewMarks;

  static const defaultWeeklyReviewWeekday = 6;
  static const defaultReviewMinute = 21 * 60;
  final List<RoutineEntry> routines;
  final List<ReviewEntry> reviews;
  final List<TodoEntry> todos;

  final List<CustomAnalysisView> customAnalysisViews;
  final List<RetroDocument> retros;
  final RetroDocument? editingRetroDraft;

  factory AppState.initial() {
    final initialNowMs = AppClock.nowMs();
    const dayStart = '04:00';
    final today = StudyDateUtils.dayIndexFromEpochMs(
      initialNowMs,
      dayStart: dayStart,
    );
    return AppState(
      initialized: false,
      hasCompletedOnboarding: false,
      user: UserAccount.guest,
      themeSetting: .system,
      todayIndex: today,
      nowEpochMs: initialNowMs,
      mainTab: .dash,
      plannerSubTab: .planner,
      trackerSubTab: .pomo,
      analysisSubTab: .views,
      reminderBranch: .all,
      railCollapsed: false,
      pinnedPlannerMain: 'planner',
      settingsAnchor: null,
      showMotivationBand: true,
      // 비어 있으면 대시보드 띠가 보이지 않는다(issues_1208b AP)
      motivationQuote: '',
      dashboardWidgets: const [
        'study',
        'today',
        'week',
        'move',
        'check',
        'routine',
        'rev',
        'miss',
        'stat',
      ],
      dashboardPeriods: const {'week': 'week', 'stat': 'week'},
      dashboardCompare: const {},
      weekStartDay: 0,
      dayStartTime: dayStart,
      pushReviewEnabled: true,
      pushRoutineEnabled: false,
      plannerView: .infinite,
      calendarUnit: .month,
      ganttUnit: .day,
      plannerInputMode: .view,
      calendarCursorDay: today,
      selectedBarId: null,
      selectedDayIndex: null,
      infiniteUnit: .week,
      barPrecision: .sixDiagonal,
      infiniteCalExpanded: true,
      collapsedColumns: const {},
      infiniteLaneCells: 3,
      laneCells: const {},
      infiniteAnchorLine: 0,
      selectedHeaderKey: null,
      nodes: const [],
      lanes: const [],
      goalNodes: const {},
      goalGates: const {},
      goalEdges: const [],
      nodeLinks: const [],
      periodPriorities: const [],
      bars: const [],
      schedules: const [],
      plannerRecords: const [],
      checks: const [],
      reasons: const [],
      templates: const [],
      pomoView: .dial,
      numberSkin: .plain,
      pomoBreak: true,
      examView: .bar,
      pomoColorId: 'tomato',
      customPomoPairs: const [],
      pomoAuraEnabled: true,
      keepScreenAwake: true,
      confirmTargetMove: true,
      defaultFocusMin: 25,
      defaultBreakMin: 5,
      trackerTarget: null,
      activeRun: null,
      activeExamRun: null,
      pendingStopResult: null,
      trackerLogs: const [],
      examTemplates: const [],
      isTimerFullscreen: false,
      isFullscreenRotated: false,
      reviewIntervals: const [1, 3, 7],
      maxPostponements: 3,
      missDelayDays: 1,
      routines: const [],
      reviews: const [],
      todos: const [],
      customAnalysisViews: const [],
      retros: const [],
    );
  }

  LaneTarget? laneById(String? id) {
    if (id == null) return null;
    for (final l in lanes) {
      if (l.id == id) return l;
    }
    return null;
  }

  /// 그날 영역(트리 루트) 순서: 그날 기간 우선순위 규칙의 순서, 규칙에 없는
  /// 루트(새로 만든 영역 등)는 트리 순서대로 뒤에. 영역을 그리는 곳은 모두 이것.
  List<TreeNode> areaRootsAt(int dayIndex) {
    final order = priorityAtDay(dayIndex)?.areaOrder ?? const <String>[];
    int rank(TreeNode r) {
      final i = order.indexOf(r.id);
      return i < 0 ? order.length : i;
    }

    final roots = tree.roots;
    return [
      for (final (_, r)
          in ([for (final (i, r) in roots.indexed) (i, r)]..sort((a, b) {
            final c = rank(a.$2).compareTo(rank(b.$2));
            return c != 0 ? c : a.$1.compareTo(b.$1);
          })))
        r,
    ];
  }

  /// 영역(루트) 이름의 순위(그날 기준). 루트가 아닌 이름은 맨 뒤.
  int areaRankAt(int dayIndex, String areaName) {
    final roots = areaRootsAt(dayIndex);
    final i = roots.indexWhere((r) => r.name == areaName);
    return i < 0 ? roots.length : i;
  }

  /// 그날의 기간 우선순위. 걸치는 것이 없으면 첫 규칙, 규칙이 없으면 null.
  PeriodPriorityRule? priorityAtDay(int dayIndex) {
    for (final p in periodPriorities) {
      if (dayIndex >= p.startDay && dayIndex <= p.endDay) {
        return p;
      }
    }
    return periodPriorities.firstOrNull;
  }

  String formatTargetPath(TrackerTarget? t) {
    if (t == null || !t.hasAny) return '대상 없이 측정';
    return nodePath(t.nodeId);
  }

  /// 노드 경로("수능 › 28학년도 수능 › 수학"). 트리에 없으면 줄 경로, 그래도
  /// 없으면 '영역 없음'.
  String nodePath(String? nodeId) {
    if (nodeId == null) return '영역 없음';
    final p = tree.pathOf(nodeId);
    if (p.isNotEmpty) return p;
    return laneById(nodeId)?.path ?? '영역 없음';
  }

  /// 짧은 이름: 줄이면 줄 이름, 아니면 노드 이름
  String nodeLabel(String? nodeId) {
    if (nodeId == null) return '영역 없음';
    return laneById(nodeId)?.shortLabel ?? tree.nodeOf(nodeId)?.name ?? '영역 없음';
  }

  /// 노드가 속한 영역(루트) 이름
  String? nodeArea(String? nodeId) =>
      tree.rootOf(nodeId)?.name ?? laneById(nodeId)?.area;

  /// 줄(말단)이면 줄 색. 중간 노드·루트는 null(영역 색을 쓴다).
  String? nodeColorHex(String? nodeId) => laneById(nodeId)?.colorHex;

  AppState copyWith({
    bool? initialized,
    bool? hasCompletedOnboarding,
    UserAccount? user,
    ThemeSetting? themeSetting,
    int? todayIndex,
    int? nowEpochMs,
    MainNavTab? mainTab,
    PlannerSubTab? plannerSubTab,
    TrackerSubTab? trackerSubTab,
    AnalysisSubTab? analysisSubTab,
    ReminderBranch? reminderBranch,
    ReviewKind? reminderReviewKind,
    bool? railCollapsed,
    bool? railCollapsedCompact,
    String? pinnedPlannerMain,
    String? examTemplateId,
    String? settingsAnchor,
    bool clearSettingsAnchor = false,
    String? pendingReasonCheckId,
    bool clearPendingReasonCheckId = false,
    PlannerRequest? plannerRequest,
    bool clearPlannerRequest = false,
    int? trackerLogFocusDay,
    bool clearTrackerLogFocusDay = false,
    bool? showMotivationBand,
    String? motivationQuote,
    List<String>? dashboardWidgets,
    Map<String, String>? dashboardPeriods,
    Map<String, String>? dashboardCompare,
    int? weekStartDay,
    String? dayStartTime,
    List<DayStartSpan>? pastDayStarts,
    RedDaySettings? redDays,
    List<DateItem>? dateItems,
    List<DDay>? ddays,
    bool? pushReviewEnabled,
    bool? pushRoutineEnabled,
    PlannerView? plannerView,
    PlannerUnit? calendarUnit,
    PlannerUnit? ganttUnit,
    PlannerInputMode? plannerInputMode,
    int? calendarCursorDay,
    String? selectedBarId,
    bool clearSelectedBar = false,
    int? selectedDayIndex,
    bool clearSelectedDay = false,
    PlannerUnit? infiniteUnit,
    BarPrecision? barPrecision,
    bool? infiniteCalExpanded,
    Map<String, bool>? collapsedColumns,
    int? infiniteLaneCells,
    Map<String, int>? laneCells,
    int? infiniteAnchorLine,
    CalendarShow? calendarShow,
    bool? calendarOverlay,
    Set<String>? ganttOpen,
    int? todayJumpSeq,
    String? selectedHeaderKey,
    bool clearSelectedHeader = false,
    List<TreeNode>? nodes,
    List<LaneTarget>? lanes,
    Map<String, GoalNode>? goalNodes,
    String? goalGraphAreaId,
    List<String>? seenCoachmarks,
    Map<String, SequenceGate>? goalGates,
    List<GoalEdge>? goalEdges,
    List<NodeLink>? nodeLinks,
    List<PeriodPriorityRule>? periodPriorities,
    List<PlanBar>? bars,
    List<ScheduleBlock>? schedules,
    List<PlannerRecord>? plannerRecords,
    List<PlanCheckItem>? checks,
    List<ReasonPeriod>? reasons,
    List<PeriodTemplate>? templates,
    PomoView? pomoView,
    TrackerStartMode? trackerStartMode,
    NumberSkin? numberSkin,
    bool? pomoBreak,
    ExamView? examView,
    String? pomoColorId,
    List<PomodoroColorPair>? customPomoPairs,
    bool? pomoAuraEnabled,
    bool? keepScreenAwake,
    bool? confirmTargetMove,
    int? defaultFocusMin,
    int? defaultBreakMin,
    TrackerTarget? trackerTarget,
    bool clearTrackerTarget = false,
    ActiveTimerRun? activeRun,
    bool clearActiveRun = false,
    ActiveExamRun? activeExamRun,
    bool clearActiveExamRun = false,
    StopResultPayload? pendingStopResult,
    bool clearPendingStopResult = false,
    MeasureClock? measureClock,
    bool clearMeasureClock = false,
    String? crashFixLogId,
    bool clearCrashFixLogId = false,
    List<TrackerLogEntry>? trackerLogs,
    List<ExamTemplate>? examTemplates,
    bool? isTimerFullscreen,
    bool? isFullscreenRotated,
    List<int>? reviewIntervals,
    int? maxPostponements,
    int? missDelayDays,
    int? weeklyReviewWeekday,
    int? intervalReviewMinute,
    int? dailyReviewMinute,
    int? weeklyReviewMinute,
    int? periodicReviewSinceDay,
    List<PeriodicReviewMark>? reviewMarks,
    List<RoutineEntry>? routines,
    List<ReviewEntry>? reviews,
    List<TodoEntry>? todos,
    List<CustomAnalysisView>? customAnalysisViews,
    List<RetroDocument>? retros,
    RetroDocument? editingRetroDraft,
    bool clearEditingRetro = false,
  }) {
    return AppState(
      initialized: initialized ?? this.initialized,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      user: user ?? this.user,
      themeSetting: themeSetting ?? this.themeSetting,
      todayIndex: todayIndex ?? this.todayIndex,
      nowEpochMs: nowEpochMs ?? this.nowEpochMs,
      mainTab: mainTab ?? this.mainTab,
      plannerSubTab: plannerSubTab ?? this.plannerSubTab,
      trackerSubTab: trackerSubTab ?? this.trackerSubTab,
      analysisSubTab: analysisSubTab ?? this.analysisSubTab,
      reminderBranch: reminderBranch ?? this.reminderBranch,
      reminderReviewKind: reminderReviewKind ?? this.reminderReviewKind,
      railCollapsed: railCollapsed ?? this.railCollapsed,
      railCollapsedCompact: railCollapsedCompact ?? this.railCollapsedCompact,
      pinnedPlannerMain: pinnedPlannerMain ?? this.pinnedPlannerMain,
      examTemplateId: examTemplateId ?? this.examTemplateId,
      settingsAnchor: clearSettingsAnchor
          ? null
          : (settingsAnchor ?? this.settingsAnchor),
      pendingReasonCheckId: clearPendingReasonCheckId
          ? null
          : (pendingReasonCheckId ?? this.pendingReasonCheckId),
      plannerRequest: clearPlannerRequest
          ? null
          : (plannerRequest ?? this.plannerRequest),
      trackerLogFocusDay: clearTrackerLogFocusDay
          ? null
          : (trackerLogFocusDay ?? this.trackerLogFocusDay),
      showMotivationBand: showMotivationBand ?? this.showMotivationBand,
      motivationQuote: motivationQuote ?? this.motivationQuote,
      dashboardWidgets: dashboardWidgets ?? this.dashboardWidgets,
      dashboardPeriods: dashboardPeriods ?? this.dashboardPeriods,
      dashboardCompare: dashboardCompare ?? this.dashboardCompare,
      weekStartDay: weekStartDay ?? this.weekStartDay,
      dayStartTime: dayStartTime ?? this.dayStartTime,
      pastDayStarts: pastDayStarts ?? this.pastDayStarts,
      redDays: redDays ?? this.redDays,
      dateItems: dateItems ?? this.dateItems,
      ddays: ddays ?? this.ddays,
      pushReviewEnabled: pushReviewEnabled ?? this.pushReviewEnabled,
      pushRoutineEnabled: pushRoutineEnabled ?? this.pushRoutineEnabled,
      plannerView: plannerView ?? this.plannerView,
      calendarUnit: calendarUnit ?? this.calendarUnit,
      ganttUnit: ganttUnit ?? this.ganttUnit,
      plannerInputMode: plannerInputMode ?? this.plannerInputMode,
      calendarCursorDay: calendarCursorDay ?? this.calendarCursorDay,
      selectedBarId: clearSelectedBar
          ? null
          : (selectedBarId ?? this.selectedBarId),
      selectedDayIndex: clearSelectedDay
          ? null
          : (selectedDayIndex ?? this.selectedDayIndex),
      infiniteUnit: infiniteUnit ?? this.infiniteUnit,
      barPrecision: barPrecision ?? this.barPrecision,
      infiniteCalExpanded: infiniteCalExpanded ?? this.infiniteCalExpanded,
      collapsedColumns: collapsedColumns ?? this.collapsedColumns,
      infiniteLaneCells: infiniteLaneCells ?? this.infiniteLaneCells,
      laneCells: laneCells ?? this.laneCells,
      infiniteAnchorLine: infiniteAnchorLine ?? this.infiniteAnchorLine,
      calendarShow: calendarShow ?? this.calendarShow,
      calendarOverlay: calendarOverlay ?? this.calendarOverlay,
      ganttOpen: ganttOpen ?? this.ganttOpen,
      todayJumpSeq: todayJumpSeq ?? this.todayJumpSeq,
      selectedHeaderKey: clearSelectedHeader
          ? null
          : (selectedHeaderKey ?? this.selectedHeaderKey),
      nodes: nodes ?? this.nodes,
      lanes: lanes ?? this.lanes,
      goalNodes: goalNodes ?? this.goalNodes,
      goalGraphAreaId: goalGraphAreaId ?? this.goalGraphAreaId,
      seenCoachmarks: seenCoachmarks ?? this.seenCoachmarks,
      goalGates: goalGates ?? this.goalGates,
      goalEdges: goalEdges ?? this.goalEdges,
      nodeLinks: nodeLinks ?? this.nodeLinks,
      periodPriorities: periodPriorities ?? this.periodPriorities,
      bars: bars ?? this.bars,
      schedules: schedules ?? this.schedules,
      plannerRecords: plannerRecords ?? this.plannerRecords,
      checks: checks ?? this.checks,
      reasons: reasons ?? this.reasons,
      templates: templates ?? this.templates,
      pomoView: pomoView ?? this.pomoView,
      trackerStartMode: trackerStartMode ?? this.trackerStartMode,
      numberSkin: numberSkin ?? this.numberSkin,
      pomoBreak: pomoBreak ?? this.pomoBreak,
      examView: examView ?? this.examView,
      pomoColorId: pomoColorId ?? this.pomoColorId,
      customPomoPairs: customPomoPairs ?? this.customPomoPairs,
      pomoAuraEnabled: pomoAuraEnabled ?? this.pomoAuraEnabled,
      keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
      confirmTargetMove: confirmTargetMove ?? this.confirmTargetMove,
      defaultFocusMin: defaultFocusMin ?? this.defaultFocusMin,
      defaultBreakMin: defaultBreakMin ?? this.defaultBreakMin,
      trackerTarget: clearTrackerTarget
          ? null
          : (trackerTarget ?? this.trackerTarget),
      activeRun: clearActiveRun ? null : (activeRun ?? this.activeRun),
      activeExamRun: clearActiveExamRun
          ? null
          : (activeExamRun ?? this.activeExamRun),
      pendingStopResult: clearPendingStopResult
          ? null
          : (pendingStopResult ?? this.pendingStopResult),
      measureClock: clearMeasureClock
          ? null
          : (measureClock ?? this.measureClock),
      crashFixLogId: clearCrashFixLogId
          ? null
          : (crashFixLogId ?? this.crashFixLogId),
      trackerLogs: trackerLogs ?? this.trackerLogs,
      examTemplates: examTemplates ?? this.examTemplates,
      isTimerFullscreen: isTimerFullscreen ?? this.isTimerFullscreen,
      isFullscreenRotated: isFullscreenRotated ?? this.isFullscreenRotated,
      reviewIntervals: reviewIntervals ?? this.reviewIntervals,
      maxPostponements: maxPostponements ?? this.maxPostponements,
      missDelayDays: missDelayDays ?? this.missDelayDays,
      weeklyReviewWeekday: weeklyReviewWeekday ?? this.weeklyReviewWeekday,
      intervalReviewMinute: intervalReviewMinute ?? this.intervalReviewMinute,
      dailyReviewMinute: dailyReviewMinute ?? this.dailyReviewMinute,
      weeklyReviewMinute: weeklyReviewMinute ?? this.weeklyReviewMinute,
      periodicReviewSinceDay:
          periodicReviewSinceDay ?? this.periodicReviewSinceDay,
      reviewMarks: reviewMarks ?? this.reviewMarks,
      routines: routines ?? this.routines,
      reviews: reviews ?? this.reviews,
      todos: todos ?? this.todos,
      customAnalysisViews: customAnalysisViews ?? this.customAnalysisViews,
      retros: retros ?? this.retros,
      editingRetroDraft: clearEditingRetro
          ? null
          : (editingRetroDraft ?? this.editingRetroDraft),
    );
  }

  Map<String, dynamic> toPersistJson() => {
    'hasCompletedOnboarding': hasCompletedOnboarding,
    'user': user.toJson(),
    'themeSetting': themeSetting.key,
    'railCollapsed': railCollapsed,
    'pinnedPlannerMain': pinnedPlannerMain,
    'examTemplateId': examTemplateId,
    'showMotivationBand': showMotivationBand,
    'motivationQuote': motivationQuote,
    'dashboardWidgets': dashboardWidgets,
    'dashboardPeriods': dashboardPeriods,
    'dashboardCompare': dashboardCompare,
    'weekStartDay': weekStartDay,
    'dayStartTime': dayStartTime,
    'pastDayStarts': [for (final s in pastDayStarts) s.toJson()],
    'redDays': redDays.toJson(),
    'dateItems': [for (final e in dateItems) e.toJson()],
    'ddays': [for (final d in ddays) d.toJson()],
    'pushReviewEnabled': pushReviewEnabled,
    'pushRoutineEnabled': pushRoutineEnabled,
    'plannerView': plannerView.key,
    'infiniteUnit': infiniteUnit.key,
    'calendarUnit': calendarUnit.key,
    'ganttUnit': ganttUnit.key,
    'barPrecision': barPrecision.key,
    'infiniteCalExpanded': infiniteCalExpanded,
    'collapsedColumns': collapsedColumns,
    'infiniteLaneCells': infiniteLaneCells,
    'laneCells': laneCells,
    'infiniteAnchorLine': infiniteAnchorLine,
    'calendarShow': calendarShow.key,
    'calendarOverlay': calendarOverlay,
    'ganttOpen': ganttOpen.toList()..sort(),
    'schemaVersion': schemaVersion,
    'nodes': nodes.map((e) => e.toJson()).toList(),
    'lanes': lanes.map((e) => e.toJson()).toList(),
    'goalNodes': goalNodes.map((k, v) => MapEntry(k, v.toJson())),
    'goalGraphAreaId': goalGraphAreaId,
    'seenCoachmarks': seenCoachmarks,
    'goalGates': goalGates.map((k, v) => MapEntry(k, v.toJson())),
    'goalEdges': goalEdges.map((e) => e.toJson()).toList(),
    'nodeLinks': nodeLinks.map((e) => e.toJson()).toList(),
    'periodPriorities': periodPriorities.map((e) => e.toJson()).toList(),
    'bars': bars.map((e) => e.toJson()).toList(),
    'schedules': schedules.map((e) => e.toJson()).toList(),
    'plannerRecords': plannerRecords.map((e) => e.toJson()).toList(),
    'checks': checks.map((e) => e.toJson()).toList(),
    'reasons': reasons.map((e) => e.toJson()).toList(),
    'templates': templates.map((e) => e.toJson()).toList(),
    'pomoView': pomoView.key,
    'trackerStartMode': trackerStartMode.key,
    'numberSkin': numberSkin.key,
    'pomoBreak': pomoBreak,
    'examView': examView.key,
    'pomoColorKey': pomoColorId,
    'pomoColorPairs': customPomoPairs.map((p) => p.toJson()).toList(),
    'pomoAuraEnabled': pomoAuraEnabled,
    'keepScreenAwake': keepScreenAwake,
    'confirmTargetMove': confirmTargetMove,
    'defaultFocusMin': defaultFocusMin,
    'defaultBreakMin': defaultBreakMin,
    'trackerTarget': trackerTarget?.toJson(),
    'activeRun': activeRun?.toJson(),
    'activeExamRun': activeExamRun?.toJson(),
    'pendingStopResult': pendingStopResult?.toJson(),
    'measureClock': measureClock?.toJson(),
    'crashFixLogId': crashFixLogId,
    'trackerLogs': trackerLogs.map((e) => e.toJson()).toList(),
    'examTemplates': examTemplates.map((e) => e.toJson()).toList(),
    'reviewIntervals': reviewIntervals,
    'maxPostponements': maxPostponements,
    'missDelayDays': missDelayDays,
    'weeklyReviewWeekday': weeklyReviewWeekday,
    'intervalReviewMinute': intervalReviewMinute,
    'dailyReviewMinute': dailyReviewMinute,
    'weeklyReviewMinute': weeklyReviewMinute,
    'periodicReviewSinceDay': periodicReviewSinceDay,
    'reviewMarks': reviewMarks.map((e) => e.toJson()).toList(),
    'routines': routines.map((e) => e.toJson()).toList(),
    'reviews': reviews.map((e) => e.toJson()).toList(),
    'todos': todos.map((e) => e.toJson()).toList(),
    'customAnalysisViews': customAnalysisViews.map((e) => e.toJson()).toList(),
    'retros': retros.map((e) => e.toJson()).toList(),
  };

  /// 저장된 JSON을 합친다. 예전 형식이면 먼저 지금 형식으로 옮긴다.
  /// 저장본을 합친다. 측정이 남아 있으면 그 칸을 연다(칸 자체는 저장하지 않음).
  /// 저장된 칸 수가 [laneCellSteps] 중 하나면 그 값, 아니면 null
  static int? _laneStep(Object? v) =>
      v is int && laneCellSteps.contains(v) ? v : null;

  AppState mergePersisted(Map<String, dynamic> raw) {
    final merged = _mergePersisted(raw);
    // 처리하지 않은 결과 창이 있으면 그 칸을 연 트래커로(결과 창이 다시 뜸)
    final resultTab = merged.pendingResultTab;
    return merged.copyWith(
      mainTab: resultTab != null ? MainNavTab.tracker : null,
      trackerSubTab: merged.measuringTab ?? resultTab ?? merged.trackerSubTab,
    );
  }

  AppState _mergePersisted(Map<String, dynamic> raw) {
    final j = migrateAppStateJson(raw);
    // 시각 있는 계획의 날은 저장본의 하루 시작 시각들로 계산한다
    final dayStarts = copyWith(
      dayStartTime: (j['dayStartTime'] as String?) ?? dayStartTime,
      pastDayStarts: [
        for (final s in (j['pastDayStarts'] as List?) ?? const [])
          DayStartSpan.fromJson(Map<String, dynamic>.from(s as Map)),
      ],
    );
    return copyWith(
      initialized: true,
      hasCompletedOnboarding:
          (j['hasCompletedOnboarding'] as bool?) ?? true,
      user: j['user'] != null
          ? UserAccount.fromJson(j['user'] as Map<String, dynamic>)
          : user,
      themeSetting: ThemeSetting.fromKey(j['themeSetting'] as String?),
      railCollapsed: (j['railCollapsed'] as bool?) ?? railCollapsed,
      pinnedPlannerMain:
          (j['pinnedPlannerMain'] as String?) ?? pinnedPlannerMain,
      examTemplateId: (j['examTemplateId'] as String?) ?? examTemplateId,
      showMotivationBand:
          (j['showMotivationBand'] as bool?) ?? showMotivationBand,
      motivationQuote: (j['motivationQuote'] as String?) ?? motivationQuote,
      dashboardWidgets:
          (j['dashboardWidgets'] as List<dynamic>?)?.cast<String>() ??
          dashboardWidgets,
      dashboardPeriods:
          (j['dashboardPeriods'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, v as String),
          ) ??
          dashboardPeriods,
      dashboardCompare:
          (j['dashboardCompare'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, v as String),
          ) ??
          dashboardCompare,
      weekStartDay: (j['weekStartDay'] as int?) ?? weekStartDay,
      dayStartTime: dayStarts.dayStartTime,
      pastDayStarts: dayStarts.pastDayStarts,
      redDays: j['redDays'] is Map
          ? RedDaySettings.fromJson(
              Map<String, dynamic>.from(j['redDays'] as Map),
            )
          : redDays,
      dateItems: [
        for (final e in (j['dateItems'] as List?) ?? const [])
          DateItem.fromJson(Map<String, dynamic>.from(e as Map)),
      ],
      ddays: [
        for (final d in (j['ddays'] as List?) ?? const [])
          DDay.fromJson(Map<String, dynamic>.from(d as Map)),
      ],
      pushReviewEnabled: (j['pushReviewEnabled'] as bool?) ?? pushReviewEnabled,
      pushRoutineEnabled:
          (j['pushRoutineEnabled'] as bool?) ?? pushRoutineEnabled,
      plannerView: PlannerView.fromKey(j['plannerView'] as String?),
      infiniteUnit: PlannerUnit.fromKey(j['infiniteUnit'] as String?),
      calendarUnit: PlannerUnit.fromKey(
        j['calendarUnit'] as String?,
        or: calendarUnit,
      ),
      ganttUnit: PlannerUnit.fromKey(j['ganttUnit'] as String?, or: ganttUnit),
      barPrecision: BarPrecision.fromKey(j['barPrecision'] as String?),
      infiniteCalExpanded:
          (j['infiniteCalExpanded'] as bool?) ?? infiniteCalExpanded,
      collapsedColumns:
          (j['collapsedColumns'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, v as bool),
          ) ??
          collapsedColumns,
      infiniteLaneCells: _laneStep(j['infiniteLaneCells']) ?? infiniteLaneCells,
      laneCells: {
        for (final e
            in ((j['laneCells'] as Map<String, dynamic>?) ?? const {}).entries)
          e.key: ?_laneStep(e.value),
      },
      infiniteAnchorLine: math.max(
        0,
        (j['infiniteAnchorLine'] as int?) ?? infiniteAnchorLine,
      ),
      calendarShow: j.containsKey('calendarShow')
          ? CalendarShow.fromKey(j['calendarShow'] as String?)
          : calendarShow,
      calendarOverlay: (j['calendarOverlay'] as bool?) ?? calendarOverlay,
      ganttOpen: j['ganttOpen'] is List
          ? {for (final e in j['ganttOpen'] as List) ?(e is String ? e : null)}
          : ganttOpen,
      nodes:
          (j['nodes'] as List<dynamic>?)
              ?.map((e) => TreeNode.fromJson(e as Map<String, dynamic>))
              .toList() ??
          nodes,
      lanes:
          (j['lanes'] as List<dynamic>?)
              ?.map((e) => LaneTarget.fromJson(e as Map<String, dynamic>))
              .toList() ??
          lanes,
      goalNodes:
          (j['goalNodes'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, GoalNode.fromJson(v as Map<String, dynamic>)),
          ) ??
          goalNodes,
      goalGraphAreaId: j['goalGraphAreaId'] as String?,
      seenCoachmarks: [
        for (final id in (j['seenCoachmarks'] as List?) ?? const [])
          id as String,
      ],
      goalGates:
          (j['goalGates'] as Map<String, dynamic>?)?.map(
            (k, v) =>
                MapEntry(k, SequenceGate.fromJson(v as Map<String, dynamic>)),
          ) ??
          goalGates,
      goalEdges:
          (j['goalEdges'] as List<dynamic>?)
              ?.map((e) => GoalEdge.fromJson(e as Map<String, dynamic>))
              .toList() ??
          goalEdges,
      nodeLinks:
          (j['nodeLinks'] as List<dynamic>?)
              ?.map((e) => NodeLink.fromJson(e as Map<String, dynamic>))
              .toList() ??
          nodeLinks,
      periodPriorities:
          (j['periodPriorities'] as List<dynamic>?)
              ?.map(
                (e) => PeriodPriorityRule.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          periodPriorities,
      bars:
          (j['bars'] as List<dynamic>?)
              ?.map(
                (e) => PlanBar.fromJson(
                  e as Map<String, dynamic>,
                  dayStarts.dayOf,
                ),
              )
              .toList() ??
          bars,
      schedules:
          (j['schedules'] as List<dynamic>?)
              ?.map((e) => ScheduleBlock.fromJson(e as Map<String, dynamic>))
              .toList() ??
          schedules,
      plannerRecords:
          (j['plannerRecords'] as List<dynamic>?)
              ?.map((e) => PlannerRecord.fromJson(e as Map<String, dynamic>))
              .toList() ??
          plannerRecords,
      checks:
          (j['checks'] as List<dynamic>?)
              ?.map((e) => PlanCheckItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          checks,
      reasons:
          (j['reasons'] as List<dynamic>?)
              ?.map((e) => ReasonPeriod.fromJson(e as Map<String, dynamic>))
              .toList() ??
          reasons,
      templates:
          (j['templates'] as List<dynamic>?)
              ?.map((e) => PeriodTemplate.fromJson(e as Map<String, dynamic>))
              .toList() ??
          templates,
      pomoView: PomoView.fromKey(j['pomoView'] as String?),
      trackerStartMode: TrackerStartMode.fromKey(
        j['trackerStartMode'] as String?,
      ),
      numberSkin: NumberSkin.fromKey(j['numberSkin'] as String?),
      pomoBreak: (j['pomoBreak'] as bool?) ?? true,
      examView: ExamView.fromKey(j['examView'] as String?),
      pomoColorId: (j['pomoColorKey'] as String?) ?? pomoColorId,
      customPomoPairs:
          (j['pomoColorPairs'] as List<dynamic>?)
              ?.map(
                (e) => PomodoroColorPair.fromJson(e as Map<String, dynamic>),
              )
              .whereType<PomodoroColorPair>()
              .toList() ??
          customPomoPairs,
      pomoAuraEnabled: (j['pomoAuraEnabled'] as bool?) ?? pomoAuraEnabled,
      keepScreenAwake: (j['keepScreenAwake'] as bool?) ?? keepScreenAwake,
      confirmTargetMove:
          (j['confirmTargetMove'] as bool?) ?? confirmTargetMove,
      defaultFocusMin: (j['defaultFocusMin'] as int?) ?? defaultFocusMin,
      defaultBreakMin: (j['defaultBreakMin'] as int?) ?? defaultBreakMin,
      // 재는 대상: 저장본에 없으면 비운다(지금 상태의 대상이 남지 않게)
      trackerTarget: j['trackerTarget'] is Map
          ? TrackerTarget.fromJson(
              Map<String, dynamic>.from(j['trackerTarget'] as Map),
            )
          : null,
      clearTrackerTarget: j['trackerTarget'] is! Map,
      // 진행 중이던 측정: 저장본에 없으면 비운다(프로필을 바꿔 다시 합칠 때 남지 않게)
      activeRun: j['activeRun'] is Map
          ? ActiveTimerRun.fromJson(
              Map<String, dynamic>.from(j['activeRun'] as Map),
            )
          : null,
      clearActiveRun: j['activeRun'] is! Map,
      activeExamRun: j['activeExamRun'] is Map
          ? ActiveExamRun.fromJson(
              Map<String, dynamic>.from(j['activeExamRun'] as Map),
            )
          : null,
      clearActiveExamRun: j['activeExamRun'] is! Map,
      pendingStopResult: j['pendingStopResult'] is Map
          ? StopResultPayload.fromJson(
              Map<String, dynamic>.from(j['pendingStopResult'] as Map),
            )
          : null,
      clearPendingStopResult: j['pendingStopResult'] is! Map,
      measureClock: j['measureClock'] is Map
          ? MeasureClock.fromJson(
              Map<String, dynamic>.from(j['measureClock'] as Map),
            )
          : null,
      clearMeasureClock: j['measureClock'] is! Map,
      crashFixLogId: j['crashFixLogId'] as String?,
      clearCrashFixLogId: j['crashFixLogId'] is! String,
      trackerLogs:
          (j['trackerLogs'] as List<dynamic>?)
              ?.map((e) => TrackerLogEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          trackerLogs,
      examTemplates:
          (j['examTemplates'] as List<dynamic>?)
              ?.map((e) => ExamTemplate.fromJson(e as Map<String, dynamic>))
              .toList() ??
          examTemplates,
      reviewIntervals:
          (j['reviewIntervals'] as List<dynamic>?)?.cast<int>() ??
          reviewIntervals,
      maxPostponements: (j['maxPostponements'] as int?) ?? maxPostponements,
      missDelayDays: (j['missDelayDays'] as int?) ?? missDelayDays,
      weeklyReviewWeekday:
          (j['weeklyReviewWeekday'] as int?) ?? weeklyReviewWeekday,
      intervalReviewMinute:
          (j['intervalReviewMinute'] as int?) ?? intervalReviewMinute,
      dailyReviewMinute: (j['dailyReviewMinute'] as int?) ?? dailyReviewMinute,
      weeklyReviewMinute:
          (j['weeklyReviewMinute'] as int?) ?? weeklyReviewMinute,
      periodicReviewSinceDay:
          (j['periodicReviewSinceDay'] as int?) ?? periodicReviewSinceDay,
      reviewMarks:
          (j['reviewMarks'] as List<dynamic>?)
              ?.map(
                (e) => PeriodicReviewMark.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          reviewMarks,
      routines:
          (j['routines'] as List<dynamic>?)
              ?.map((e) => RoutineEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          routines,
      reviews:
          (j['reviews'] as List<dynamic>?)
              ?.map((e) => ReviewEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          reviews,
      todos:
          (j['todos'] as List<dynamic>?)
              ?.map((e) => TodoEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          todos,
      customAnalysisViews:
          (j['customAnalysisViews'] as List<dynamic>?)
              ?.map(
                (e) => CustomAnalysisView.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          customAnalysisViews,
      retros:
          (j['retros'] as List<dynamic>?)
              ?.map((e) => RetroDocument.fromJson(e as Map<String, dynamic>))
              .toList() ??
          retros,
    );
  }
}
