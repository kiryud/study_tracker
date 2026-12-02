enum ThemeSetting {
  system('system', '시스템'),
  light('light', '밝게'),
  dark('dark', '어둡게');

  const ThemeSetting(this.key, this.label);
  final String key;
  final String label;

  static ThemeSetting fromKey(String? key) =>
      ThemeSetting.values.firstWhere((e) => e.key == key, orElse: () => .system);
}

enum MainNavTab {
  dash('dash', '대시보드'),
  tracker('tracker', '트래커'),
  planner('planner', '플래너'),
  reminder('reminder', '리마인더'),
  analysis('analysis', '분석');

  const MainNavTab(this.key, this.label);
  final String key;
  final String label;
}

enum PlannerSubTab {
  calendar('calendar', '캘린더'),
  areas('areas', '영역 관리'),
  templates('templates', '기간 템플릿');

  const PlannerSubTab(this.key, this.label);
  final String key;
  final String label;
}

enum TrackerSubTab {
  timer('timer', '일반 타이머'),
  exam('exam', '시험 타이머'),
  log('log', '트래커 기록');

  const TrackerSubTab(this.key, this.label);
  final String key;
  final String label;
}

enum AnalysisSubTab {
  views('views', '기본 보기'),
  graph('graph', '그래프 뷰'),
  retro('retro', '회고');

  const AnalysisSubTab(this.key, this.label);
  final String key;
  final String label;
}

enum CalendarViewMode {
  infinite('∞', '∞'),
  year('연', '연'),
  month('월', '월'),
  week('주', '주'),
  day('일', '일'),
  gantt('간트', '간트');

  const CalendarViewMode(this.key, this.label);
  final String key;
  final String label;
}

enum PlannerInputMode {
  view(0, '보기', '눌러도 바뀌지 않아요'),
  planEdit(1, '계획 편집', '칸을 누르면 계획 입력'),
  recordAdd(2, '기록 추가', '칸을 누르면 기록 입력');

  const PlannerInputMode(this.code, this.label, this.hint);
  final int code;
  final String label;
  final String hint;

  PlannerInputMode get next => switch (this) {
    .view => .planEdit,
    .planEdit => .recordAdd,
    .recordAdd => .view,
  };
}

enum InfiniteRowUnit {
  year('year', '연', 4),
  month('month', '월', 3),
  week('week', '주', 3),
  day('day', '일', 3);

  const InfiniteRowUnit(this.key, this.label, this.defaultCells);
  final String key;
  final String label;
  final int defaultCells;

  static InfiniteRowUnit fromKey(String? key) =>
      InfiniteRowUnit.values.firstWhere((e) => e.key == key, orElse: () => .week);
}

enum BarPrecision {
  three('3', '3칸'),
  sixVertical('6v', '6칸 세로'),
  sixDiagonal('6d', '6칸 대각');

  const BarPrecision(this.key, this.label);
  final String key;
  final String label;

  static BarPrecision fromKey(String? key) =>
      BarPrecision.values.firstWhere((e) => e.key == key, orElse: () => .sixDiagonal);
}

enum PlanKind {
  todo('투두'),
  timed('시간식'),
  task('해야 하는 것'),
  schedule('일정식');

  const PlanKind(this.label);
  final String label;

  static PlanKind fromLabel(String? v) =>
      PlanKind.values.firstWhere((e) => e.label == v, orElse: () => .task);
}

enum PlanCheckStatus {
  pending('pending', '확인 필요'),
  needReason('need', '사유 필요'),
  done('done', '했음'),
  notDone('not', '못 했음');

  const PlanCheckStatus(this.key, this.label);
  final String key;
  final String label;

  static PlanCheckStatus fromKey(String? k) =>
      PlanCheckStatus.values.firstWhere((e) => e.key == k, orElse: () => .pending);
}

enum TimerMethod {
  pomo('pomo', '포모도로'),
  down('down', '카운트다운'),
  up('up', '카운트업');

  const TimerMethod(this.key, this.label);
  final String key;
  final String label;

  static TimerMethod fromKey(String? k) =>
      TimerMethod.values.firstWhere((e) => e.key == k, orElse: () => .pomo);
}

enum NumberSkin {
  plain('num', '숫자'),
  led('led', 'LED'),
  nixie('nixie', '닉시');

  const NumberSkin(this.key, this.label);
  final String key;
  final String label;

  static NumberSkin fromKey(String? k) =>
      NumberSkin.values.firstWhere((e) => e.key == k, orElse: () => .plain);
}

enum PomodoroMode {
  cycle('cycle', '사이클'),
  nonStop('inf', '무중단');

  const PomodoroMode(this.key, this.label);
  final String key;
  final String label;

  static PomodoroMode fromKey(String? k) =>
      PomodoroMode.values.firstWhere((e) => e.key == k, orElse: () => .cycle);
}

enum PomodoroColorKey {
  tomato('tomato', '토마토'),
  ocean('ocean', '바다'),
  forest('forest', '숲'),
  grape('grape', '포도');

  const PomodoroColorKey(this.key, this.label);
  final String key;
  final String label;

  static PomodoroColorKey fromKey(String? k) =>
      PomodoroColorKey.values.firstWhere((e) => e.key == k, orElse: () => .tomato);
}

enum ReminderBranch {
  all('all', '전체'),
  routine('routine', '루틴'),
  review('review', '복습'),
  todo('todo', '투두');

  const ReminderBranch(this.key, this.label);
  final String key;
  final String label;
}

enum ReviewItemStatus {
  inProgress('ing', '진행 중'),
  succeeded('ok', '성공'),
  expired('exp', '만료');

  const ReviewItemStatus(this.key, this.label);
  final String key;
  final String label;

  static ReviewItemStatus fromKey(String? k) =>
      ReviewItemStatus.values.firstWhere((e) => e.key == k, orElse: () => .inProgress);
}
