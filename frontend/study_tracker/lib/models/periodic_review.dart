// 일일·주간 복습(issues_1208b AM2).
//
// 하나가 담는 것(노드 목록)과 상태는 기록에서 계산하고, 사용자가 한 것(노드
// 체크, 일일 복습 미루기)만 [PeriodicReviewMark]로 저장한다.
// - 일일 복습: 하루에 하나. 그날(하루 시작 시각 기준) 측정·기록한 노드 목록.
// - 주간 복습: 정한 요일에 하나. 그 주(주 시작 요일 기준)에 측정·기록한 노드
//   목록. 미룰 수 없고, 그 주가 지나도록 다 체크하지 않으면 '안 함'으로 남는다.
// 노드를 모두 체크하면 성공이다.
import '../core/enum/app_enums.dart';
import '../core/utils/study_date_utils.dart';
import 'app_state.dart';
import 'app_stats.dart';
import 'day_window.dart';

/// 미루기 한 번(간격·일일 복습 공통): 미룬 횟수 +1, 제한([max])을 넘기면
/// 만료, 아니면 오늘부터 [delay]일 뒤로.
typedef PostponeStep = ({int postponements, int? dueDay, bool expired});

PostponeStep postponeStep({
  required int postponements,
  required int today,
  required int max,
  required int delay,
}) {
  final n = postponements + 1;
  return n > max
      ? (postponements: n, dueDay: null, expired: true)
      : (postponements: n, dueDay: today + delay, expired: false);
}

/// 미루기 결과 안내(스낵바)
String postponeMessage(
  PostponeStep s, {
  required int max,
  required int delay,
}) => s.expired
    ? '미루기 $max번을 넘겨서 만료됐어요.'
    : '$delay일 뒤로 미뤘어요. (미룸 ${s.postponements}/$max)';

/// 일일·주간 복습에서 사용자가 한 것. [day]는 일일이면 그날, 주간이면 그 주의
/// 첫날. 미루기([postponements], [dueDay], [expired])는 일일 복습만 쓴다.
class PeriodicReviewMark {
  const PeriodicReviewMark({
    required this.kind,
    required this.day,
    this.checked = const {},
    this.postponements = 0,
    this.dueDay,
    this.expired = false,
  }) : assert(kind != ReviewKind.interval, '간격 복습은 ReviewEntry'),
       assert(
         kind == ReviewKind.daily ||
             (postponements == 0 && dueDay == null && !expired),
         '주간 복습은 미룰 수 없다',
       );

  final ReviewKind kind;
  final int day;
  final Set<String> checked;
  final int postponements;
  final int? dueDay;
  final bool expired;

  bool isFor(ReviewKind k, int d) => kind == k && day == d;

  PeriodicReviewMark copyWith({
    Set<String>? checked,
    PostponeStep? postponed,
  }) => PeriodicReviewMark(
    kind: kind,
    day: day,
    checked: checked ?? this.checked,
    postponements: postponed?.postponements ?? postponements,
    dueDay: postponed == null ? dueDay : postponed.dueDay,
    expired: postponed?.expired ?? expired,
  );

  Map<String, dynamic> toJson() => {
    'kind': kind.key,
    'day': day,
    'checked': checked.toList(),
    if (postponements != 0) 'postponements': postponements,
    if (dueDay != null) 'dueDay': dueDay,
    if (expired) 'expired': true,
  };

  factory PeriodicReviewMark.fromJson(Map<String, dynamic> j) =>
      PeriodicReviewMark(
        kind: ReviewKind.fromKey(j['kind'] as String?),
        day: j['day'] as int,
        checked: {
          for (final x in (j['checked'] as List<dynamic>? ?? const []))
            x as String,
        },
        postponements: (j['postponements'] as int?) ?? 0,
        dueDay: j['dueDay'] as int?,
        expired: (j['expired'] as bool?) ?? false,
      );
}

/// 계산한 일일·주간 복습 하나
class PeriodicReview {
  const PeriodicReview({
    required this.kind,
    required this.day,
    required this.nodeIds,
    required this.checked,
    required this.dueDay,
    required this.postponements,
    required this.status,
  });

  final ReviewKind kind;

  /// 일일: 그날, 주간: 그 주의 첫날
  final int day;

  /// 그날·그 주에 측정·기록한 노드(트리 순서)
  final List<String> nodeIds;
  final Set<String> checked;

  /// 일일: 할 날(미루면 뒤로), 주간: 정한 요일
  final int dueDay;
  final int postponements;
  final ReviewItemStatus status;

  int get checkedCount => nodeIds.where(checked.contains).length;

  /// 놓친 일일 복습(주간은 놓치면 '안 함'이라 해당 없음)
  bool isMissedAt(int today) =>
      kind == ReviewKind.daily &&
      status == ReviewItemStatus.inProgress &&
      dueDay < today;

  /// 놓친 것도 미룬 것과 똑같이 센다(간격 복습과 같은 규칙)
  int effectivePostponementsAt(int today) =>
      postponements + (isMissedAt(today) ? 1 : 0);
}

extension PeriodicReviews on AppState {
  /// [from]~[to]일에 측정·기록한 노드 id를 날마다
  Map<int, Set<String>> _nodesByDay(int from, int to) {
    final known = {for (final n in nodes) n.id};
    final byDay = <int, Set<String>>{};
    for (final e in studyEntries(this, from, to)) {
      final id = e.nodeId;
      if (id == null || !known.contains(id)) continue;
      (byDay[e.day] ??= {}).add(id);
    }
    return byDay;
  }

  /// 노드 id를 트리 순서로
  List<String> _treeSorted(Iterable<String> ids) {
    final order = {for (final (i, n) in nodes.indexed) n.id: i};
    return ids.toList()
      ..sort((a, b) => (order[a] ?? 0).compareTo(order[b] ?? 0));
  }

  PeriodicReviewMark? reviewMarkOf(ReviewKind kind, int day) =>
      reviewMarks.where((m) => m.isFor(kind, day)).firstOrNull;

  /// 주간 복습 요일이 [weekStart] 주에서 놓이는 날
  int weeklyReviewDayOf(int weekStart) =>
      weekStart + ((weeklyReviewWeekday - weekStartDay) % 7 + 7) % 7;

  /// 일일 복습 전부(날짜 순). 일일·주간 복습을 쓰기 시작한 날부터.
  List<PeriodicReview> get dailyReviews {
    final since = periodicReviewSinceDay;
    if (since == null || since > todayIndex) return const [];
    final byDay = _nodesByDay(since, todayIndex);
    final out = <PeriodicReview>[];
    for (final d in byDay.keys.toList()..sort()) {
      final ids = _treeSorted(byDay[d]!);
      final m = reviewMarkOf(ReviewKind.daily, d);
      final checked = m?.checked ?? const <String>{};
      out.add(
        PeriodicReview(
          kind: ReviewKind.daily,
          day: d,
          nodeIds: ids,
          checked: checked,
          dueDay: m?.dueDay ?? d,
          postponements: m?.postponements ?? 0,
          status: ids.every(checked.contains)
              ? ReviewItemStatus.succeeded
              : (m?.expired ?? false)
              ? ReviewItemStatus.expired
              : ReviewItemStatus.inProgress,
        ),
      );
    }
    return out;
  }

  /// 주간 복습 전부(주 순). 정한 요일이 지난 주만(이번 주는 그 요일부터).
  List<PeriodicReview> get weeklyReviews {
    final since = periodicReviewSinceDay;
    if (since == null || since > todayIndex) return const [];
    final out = <PeriodicReview>[];
    for (
      var ws = weekStartOf(since);
      ws <= todayIndex;
      ws += DateTime.daysPerWeek
    ) {
      final due = weeklyReviewDayOf(ws);
      if (due < since || due > todayIndex) continue;
      final end = ws + DateTime.daysPerWeek - 1;
      final ids = _treeSorted({
        for (final l in _nodesByDay(ws, end).values) ...l,
      });
      if (ids.isEmpty) continue;
      final checked =
          reviewMarkOf(ReviewKind.weekly, ws)?.checked ?? const <String>{};
      out.add(
        PeriodicReview(
          kind: ReviewKind.weekly,
          day: ws,
          nodeIds: ids,
          checked: checked,
          dueDay: due,
          postponements: 0,
          status: ids.every(checked.contains)
              ? ReviewItemStatus.succeeded
              : end < todayIndex
              ? ReviewItemStatus.skipped
              : ReviewItemStatus.inProgress,
        ),
      );
    }
    return out;
  }

  /// 오늘까지 할 일일 복습(놓친 것 먼저)
  List<PeriodicReview> get dueDailyReviews =>
      dailyReviews
          .where((r) => r.status == .inProgress && r.dueDay <= todayIndex)
          .toList()
        ..sort((a, b) => a.dueDay.compareTo(b.dueDay));

  /// 미뤄서 뒤에 할 일일 복습
  List<PeriodicReview> get upcomingDailyReviews =>
      dailyReviews
          .where((r) => r.status == .inProgress && r.dueDay > todayIndex)
          .toList()
        ..sort((a, b) => a.dueDay.compareTo(b.dueDay));

  /// 이번 주에 할 주간 복습(정한 요일이 지났고 아직 다 안 한 것)
  PeriodicReview? get dueWeeklyReview =>
      weeklyReviews.where((r) => r.status == .inProgress).firstOrNull;

  /// 이번 주의 주간 복습이 정한 요일을 아직 앞두고 있으면 그 복습(이번 주에
  /// 지금까지 측정·기록한 노드로). 정한 요일이 되면 [dueWeeklyReview]가 된다.
  PeriodicReview? get comingWeeklyReview {
    final since = periodicReviewSinceDay;
    if (since == null || since > todayIndex) return null;
    final ws = weekStartOf(todayIndex);
    final due = weeklyReviewDayOf(ws);
    if (due <= todayIndex || due < since) return null;
    final ids = _treeSorted({
      for (final l in _nodesByDay(ws, todayIndex).values) ...l,
    });
    final checked =
        reviewMarkOf(ReviewKind.weekly, ws)?.checked ?? const <String>{};
    if (ids.isEmpty || ids.every(checked.contains)) return null;
    return PeriodicReview(
      kind: ReviewKind.weekly,
      day: ws,
      nodeIds: ids,
      checked: checked,
      dueDay: due,
      postponements: 0,
      status: ReviewItemStatus.inProgress,
    );
  }

  /// [day]에 [minuteOfDay](시계 분) 알림이 울리는 순간(그날 하루 창 안)
  int reviewAlarmMsOn(int day, int minuteOfDay) {
    final w = DayWindow.of(this, day);
    return w.epochAt(w.offsetOfClock(minuteOfDay));
  }

  /// 알림함에 보일 일일 복습: 놓친 것, 그리고 오늘 것은 정한 시각부터
  List<PeriodicReview> get alarmedDailyReviews => [
    for (final r in dueDailyReviews)
      if (r.dueDay < todayIndex ||
          nowEpochMs >= reviewAlarmMsOn(r.dueDay, dailyReviewMinute))
        r,
  ];

  /// 알림함에 보일 주간 복습: 정한 요일의 정한 시각부터 그 주 끝까지
  PeriodicReview? get alarmedWeeklyReview => switch (dueWeeklyReview) {
    final r?
        when r.dueDay < todayIndex ||
            nowEpochMs >= reviewAlarmMsOn(r.dueDay, weeklyReviewMinute) =>
      r,
    _ => null,
  };

  /// 'n월 n일 일일 복습' / 'n월 n일 주 주간 복습'
  String periodicReviewTitle(PeriodicReview r) => switch (r.kind) {
    .daily => '${StudyDateUtils.formatMonthDayWeek(r.day)} 일일 복습',
    .weekly => '${StudyDateUtils.formatMonthDay(r.day)} 주 주간 복습',
    .interval => throw StateError('간격 복습은 ReviewEntry'),
  };
}
