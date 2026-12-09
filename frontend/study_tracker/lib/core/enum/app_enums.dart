enum ThemeSetting {
  system('system', '시스템'),
  light('light', '밝게'),
  dark('dark', '어둡게');

  const ThemeSetting(this.key, this.label);
  final String key;
  final String label;

  static ThemeSetting fromKey(String? key) => ThemeSetting.values.firstWhere(
    (e) => e.key == key,
    orElse: () => .system,
  );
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
  planner('planner', '플래너'),
  areas('areas', '영역 관리'),
  templates('templates', '템플릿');

  const PlannerSubTab(this.key, this.label);
  final String key;
  final String label;
}

enum TrackerSubTab {
  pomo('pomo', '포모도로'),
  stopwatch('stopwatch', '스톱워치'),
  exam('exam', '시험'),
  log('log', '기록');

  const TrackerSubTab(this.key, this.label);
  final String key;
  final String label;

  /// 일반 타이머(포모도로·스톱워치) 칸인지
  bool get isTimer => this == pomo || this == stopwatch;
}

/// 트래커 칸 이동이나 새 측정 시작이 막힌 이유.
/// 판단은 [AppState.trackerNavBlock]·[AppState.startBlock] 한 곳에서 한다.
enum TrackerBlock {
  /// 측정 결과 창이 떠 있음(저장할지 고르는 중)
  pendingResult,

  /// 다른 칸에서 측정 중(측정은 한 번에 하나)
  measuring,
}

/// 트래커 밖(다른 메인 탭·다른 페이지)으로 나갈 수 없는 이유(issues_1208 J-5).
/// 판단은 [AppState.leaveBlock]·[AppState.mainNavBlock] 한 곳에서 한다.
enum LeaveBlock {
  /// 시험 중. 포모도로·스톱워치는 나가도 측정이 이어지므로 막지 않는다.
  examRunning,
}

enum AnalysisSubTab {
  views('views', '기본 보기'),
  graph('graph', '그래프 뷰'),
  retro('retro', '회고');

  const AnalysisSubTab(this.key, this.label);
  final String key;
  final String label;
}

/// 플래너 본문 화면. 저장하지 않고 보기([PlannerView])와 단위로 정한다
/// ([AppState.calendarViewMode]).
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

  /// 이 화면을 보여 주는 플래너 보기
  PlannerView get view => switch (this) {
    .infinite => .infinite,
    .gantt => .gantt,
    .year || .month || .week || .day => .calendar,
  };

  /// 캘린더 보기의 단위(∞·간트는 null)
  PlannerUnit? get calendarUnit => switch (this) {
    .year => .year,
    .month => .month,
    .week => .week,
    .day => .day,
    .infinite || .gantt => null,
  };

  /// 툴바 아래 기간 줄(‹ 날짜·기간 ›)을 쓰는 보기. ∞·간트는 스스로 넘긴다.
  bool get hasPeriodNav => switch (this) {
    .year || .month || .week || .day => true,
    .infinite || .gantt => false,
  };

  /// 툴바 아래 보기 줄을 쓰는 보기(∞ 말고 모두)
  bool get hasViewBar => this != .infinite;

  /// 계획·기록 보이기 토글을 쓰는 보기(issues_1208 F)
  bool get hasShowToggle => switch (this) {
    .month || .week || .day || .gantt => true,
    .infinite || .year => false,
  };

  /// 나란히·겹쳐 보기 토글을 쓰는 보기
  bool get hasLayoutToggle => this == .week || this == .day;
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

/// 플래너 연·월·주·일 단위(issues_1208 P). ∞는 한 줄이 나타내는 기간,
/// 캘린더는 연·월·주·일 화면, 간트는 가로 축척.
enum PlannerUnit {
  year('year', '연'),
  month('month', '월'),
  week('week', '주'),
  day('day', '일');

  const PlannerUnit(this.key, this.label);
  final String key;
  final String label;

  static PlannerUnit fromKey(String? key, {PlannerUnit or = .week}) =>
      PlannerUnit.values.firstWhere((e) => e.key == key, orElse: () => or);
}

/// 플래너 보기(issues_1208 P). 세 보기 모두 [PlannerUnit] 단위 전환을 쓰고,
/// 단위는 보기마다 따로 기억한다.
enum PlannerView {
  infinite('infinite', '∞'),
  calendar('calendar', '캘린더'),
  gantt('gantt', '간트');

  const PlannerView(this.key, this.label);
  final String key;
  final String label;

  static PlannerView fromKey(String? key) => PlannerView.values.firstWhere(
    (e) => e.key == key,
    orElse: () => .infinite,
  );
}

/// 주·일·월·간트 보기에 무엇을 보일지(issues_1208 F)
enum CalendarShow {
  plans('plans'),
  records('records'),
  both('both');

  const CalendarShow(this.key);
  final String key;

  bool get showsPlans => this != .records;
  bool get showsRecords => this != .plans;

  /// 계획·기록 켬/끔에서. 둘 다 끌 수는 없다.
  static CalendarShow of({required bool plans, required bool records}) {
    assert(plans || records, '계획·기록 중 하나는 보여야 한다');
    return plans && records ? .both : (plans ? .plans : .records);
  }

  static CalendarShow fromKey(String? key) =>
      CalendarShow.values.firstWhere((e) => e.key == key, orElse: () => .both);
}

enum BarPrecision {
  three('3', '3칸'),
  sixVertical('6v', '세로'),
  sixDiagonal('6d', '대각');

  const BarPrecision(this.key, this.label);
  final String key;
  final String label;

  static BarPrecision fromKey(String? key) => BarPrecision.values.firstWhere(
    (e) => e.key == key,
    orElse: () => .sixDiagonal,
  );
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

  static PlanCheckStatus fromKey(String? k) => PlanCheckStatus.values
      .firstWhere((e) => e.key == k, orElse: () => .pending);
}

/// 포모도로 칸의 보기. 같은 측정·같은 시간 규격(휴식 켬 | 끔)을
/// 원판(포모도로)이나 숫자(카운트다운)로 보여 줄 뿐이라 측정 중에도 바꾼다.
enum PomoView {
  dial('dial', '포모도로'),
  countdown('countdown', '카운트다운');

  const PomoView(this.key, this.label);
  final String key;
  final String label;

  static PomoView fromKey(String? k) =>
      PomoView.values.firstWhere((e) => e.key == k, orElse: () => .dial);
}

/// 트래커를 열 때 처음 보이는 방식(설정 '기본 모드', issues_1208b AZ-6).
/// 포모도로·카운트다운은 포모도로 칸의 두 보기, 카운트업은 스톱워치 칸.
enum TrackerStartMode {
  pomodoro('pomodoro', '포모도로'),
  countdown('countdown', '카운트다운'),
  countup('countup', '카운트업');

  const TrackerStartMode(this.key, this.label);
  final String key;
  final String label;

  static TrackerStartMode fromKey(String? k) => TrackerStartMode.values
      .firstWhere((e) => e.key == k, orElse: () => .pomodoro);
}

/// 일반 타이머 측정의 종류. 측정은 시작한 칸에 묶인다.
enum TimerKind {
  pomo('pomo'),
  stopwatch('stopwatch');

  const TimerKind(this.key);
  final String key;

  TrackerSubTab get tab => switch (this) {
    pomo => TrackerSubTab.pomo,
    stopwatch => TrackerSubTab.stopwatch,
  };

  static TimerKind fromKey(String? k) =>
      TimerKind.values.firstWhere((e) => e.key == k, orElse: () => .pomo);
}

/// 시험 템플릿 종류. 단일은 과목 하나, 복합(종합)은 여러 과목과 쉬는 시간.
/// 저장 값([key])은 예전 문자열 그대로라 저장 형식은 바뀌지 않는다.
enum ExamKind {
  single('단일'),
  combined('복합');

  const ExamKind(this.key);
  final String key;

  static ExamKind fromKey(String? k) =>
      ExamKind.values.firstWhere((e) => e.key == k, orElse: () => .single);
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

/// 시험 칸 시계 보기. 같은 시험의 남은 시간을 막대나 원으로 보여 줄 뿐이라
/// 시험 중에도 바꾼다(포모도로 보기처럼 좌우로 넘김).
enum ExamView {
  bar('bar', '막대'),
  ring('ring', '원');

  const ExamView(this.key, this.label);
  final String key;
  final String label;

  static ExamView fromKey(String? k) =>
      ExamView.values.firstWhere((e) => e.key == k, orElse: () => .bar);
}

enum ReminderBranch {
  // 탭과 목록 구역의 순서(우선순위 순)
  all('all', '전체'),
  todo('todo', '투두'),
  routine('routine', '루틴'),
  review('review', '복습');

  const ReminderBranch(this.key, this.label);
  final String key;
  final String label;
}

/// 복습 종류(issues_1208b AM2). 리마인더 복습 칸 안에서 나눠 보인다.
enum ReviewKind {
  interval('interval', '간격'),
  daily('daily', '일일'),
  weekly('weekly', '주간');

  const ReviewKind(this.key, this.label);
  final String key;
  final String label;

  static ReviewKind fromKey(String? k) =>
      ReviewKind.values.firstWhere((e) => e.key == k, orElse: () => interval);
}

enum ReviewItemStatus {
  inProgress('ing', '진행 중'),
  succeeded('ok', '성공'),
  expired('exp', '만료'),

  /// 주간 복습만: 그 주가 지나도록 다 하지 않음(미룰 수 없어서 남는 기록)
  skipped('skip', '안 함');

  const ReviewItemStatus(this.key, this.label);
  final String key;
  final String label;

  static ReviewItemStatus fromKey(String? k) => ReviewItemStatus.values
      .firstWhere((e) => e.key == k, orElse: () => .inProgress);
}

/// 대시보드 분석 위젯의 비교 대상(issues_1208 S-4)
enum DashCompare {
  none('none', '비교 안 함'),
  previous('previous', '지난 기간 대비');

  const DashCompare(this.key, this.label);
  final String key;
  final String label;

  static DashCompare fromKey(String? key) =>
      values.firstWhere((v) => v.key == key, orElse: () => none);
}
