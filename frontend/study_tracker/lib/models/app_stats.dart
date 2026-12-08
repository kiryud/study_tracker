import '../core/enum/app_enums.dart';
import '../core/utils/study_date_utils.dart';
import 'app_state.dart';
import 'day_window.dart';
import 'node_tree.dart';
import 'domain_models.dart';

/// 저장된 기록에서 계산하는 통계. 저장하지 않고 매번 계산한다.

/// 기록 하나(플래너 기록 또는 측정 구간)를 통계·둘러보기에서 보는 모양.
/// [minutes]가 null이면 시간 없이 남긴 "한 일".
typedef StudyEntry = ({
  String id,
  int day,
  String? nodeId,
  String title,
  double? minutes,
  bool fromTracker,
});

/// 측정 구간의 이름: 연결한 계획 이름, 없으면 노드, 그것도 없으면 '영역 없는 측정'
String trackerLogTitle(AppState st, TrackerLogEntry log) => log.title.isNotEmpty
    ? log.title
    : (log.nodeId != null ? st.nodeLabel(log.nodeId) : '영역 없는 측정');

/// 기간 안의 기록: 플래너 기록과 끝난 측정 구간(시험 제외).
/// 측정 기록은 플래너에 등록해도 복제하지 않고 그 기록을 플래너와 함께
/// 쓴다(1:1 공유). 그래서 등록 여부와 상관없이 여기서 한 번만 나온다.
Iterable<StudyEntry> studyEntries(AppState st, int startDay, int endDay) sync* {
  for (final r in st.plannerRecords) {
    final day = st.recordDayOf(r);
    if (day < startDay || day > endDay) continue;
    yield (
      id: r.id,
      day: day,
      nodeId: r.laneId,
      title: r.title,
      minutes: r.isUntimedDid ? null : r.durationMinutes.toDouble(),
      fromTracker: false,
    );
  }
  for (final log in st.trackerLogs) {
    if (log.endMs == null || log.isExam) continue;
    final d = st.dayOf(log.startMs);
    if (d < startDay || d > endDay) continue;
    yield (
      id: log.id,
      day: d,
      nodeId: log.nodeId,
      title: trackerLogTitle(st, log),
      minutes: log.durationSeconds / 60.0,
      fromTracker: true,
    );
  }
}

/// 공부 시간 토막: 시간 있는 기록 하나를 하루 창으로 자른 것
typedef StudyPiece = ({
  int day,
  String? nodeId,
  int fromMs,
  int toMs,
  bool fromTracker,
});

/// 시간 있는 기록(플래너 시간 기록, 끝난 측정 구간)을 날마다 나눈 토막.
/// 하루 시작 시각을 넘긴 기록은 걸친 날마다 그날 창 안 몫만 나온다.
/// [exam]이면 시험 측정만, 아니면 시험을 뺀 공부 기록만. [live]면 측정 중인
/// 세션의 지금까지 구간(아직 저장 전)도 넣는다.
///
/// 시간 합계는 모두 이 토막을 [coveredMinutes]로 센다(겹치는 시간은 한 번).
Iterable<StudyPiece> timedPieces(
  AppState st,
  int startDay,
  int endDay, {
  bool live = false,
  bool exam = false,
}) sync* {
  Iterable<StudyPiece> split(
    int from,
    int to,
    String? nodeId,
    bool fromTracker,
  ) sync* {
    for (var d = st.dayOf(from); d <= st.dayOf(to - 1); d++) {
      if (d < startDay || d > endDay) continue;
      final w = DayWindow.of(st, d);
      final a = from > w.fromMs ? from : w.fromMs;
      final b = to < w.toMs ? to : w.toMs;
      // 앞뒤 창이 겹치는 날(하루 시작 시각을 바꾼 날)은 조각 시작이 속한 날에만
      if (b > a && st.dayOf(a) == d) {
        yield (
          day: d,
          nodeId: nodeId,
          fromMs: a,
          toMs: b,
          fromTracker: fromTracker,
        );
      }
    }
  }

  if (!exam) {
    for (final r in st.plannerRecords) {
      if (r.isUntimedDid) continue;
      yield* split(r.startMs!, r.endMs!, r.laneId, false);
    }
  }
  for (final log in st.trackerLogs) {
    final end = log.endMs;
    if (end == null || log.isExam != exam || end <= log.startMs) continue;
    yield* split(log.startMs, end, log.nodeId, true);
  }
  if (live && !exam) {
    for (final seg in st.liveSegments) {
      if (seg.endMs > seg.startMs) {
        yield* split(seg.startMs, seg.endMs, seg.nodeId, true);
      }
    }
  }
}

/// 토막들이 덮는 시간(분). 겹치는 시간은 한 번만 센다(합집합).
double coveredMinutes(Iterable<StudyPiece> pieces) {
  final spans = [for (final p in pieces) (p.fromMs, p.toMs)]
    ..sort((x, y) => x.$1.compareTo(y.$1));
  var total = 0;
  int? from, to;
  for (final (a, b) in spans) {
    if (to != null && a <= to) {
      if (b > to) to = b;
      continue;
    }
    if (from != null) total += to! - from;
    from = a;
    to = b;
  }
  if (from != null) total += to! - from;
  return total / 60000;
}

/// 토막을 [keyOf]로 묶어 묶음마다 덮는 시간(분)
Map<K, double> _coveredBy<K>(
  Iterable<StudyPiece> pieces,
  K Function(StudyPiece) keyOf,
) {
  final groups = <K, List<StudyPiece>>{};
  for (final p in pieces) {
    groups.putIfAbsent(keyOf(p), () => []).add(p);
  }
  return {for (final e in groups.entries) e.key: coveredMinutes(e.value)};
}

/// [filterNodes]가 있으면 그 노드 토막만
Iterable<StudyPiece> _filtered(
  Iterable<StudyPiece> pieces,
  List<String>? filterNodes,
) => filterNodes == null || filterNodes.isEmpty
    ? pieces
    : pieces.where((p) => p.nodeId != null && filterNodes.contains(p.nodeId));

/// 날짜별·노드별 공부 시간(분). 노드 안에서 겹치는 시간은 한 번.
/// [filterNodes]가 있으면 그 노드만.
Map<int, Map<String, double>> minutesByDayAndNode(
  AppState st,
  int startDay,
  int endDay, [
  List<String>? filterNodes,
]) {
  final out = <int, Map<String, double>>{};
  final byKey = _coveredBy(
    _filtered(timedPieces(st, startDay, endDay), filterNodes),
    (p) => (p.day, p.nodeId ?? 'none'),
  );
  for (final MapEntry(key: (day, node), :value) in byKey.entries) {
    out.putIfAbsent(day, () => {})[node] = value;
  }
  return out;
}

/// 날짜별·영역별 공부 시간(분). 영역은 기록한 노드의 루트 id, 영역이 없는
/// 기록(노드 없음·트리에 없는 노드)은 null 키. 영역 안에서 겹치는 시간은
/// 한 번. [filterNodes]는 [minutesByDayAndNode]와 같다.
Map<int, Map<String?, double>> minutesByDayAndArea(
  AppState st,
  int startDay,
  int endDay, [
  List<String>? filterNodes,
]) {
  final out = <int, Map<String?, double>>{};
  final byKey = _coveredBy(
    _filtered(timedPieces(st, startDay, endDay), filterNodes),
    (p) => (p.day, st.tree.rootOf(p.nodeId)?.id),
  );
  for (final MapEntry(key: (day, area), :value) in byKey.entries) {
    out.putIfAbsent(day, () => {})[area] = value;
  }
  return out;
}

/// 날짜별 공부 시간(분). 겹치는 시간은 한 번이라 그날 창 길이를 넘지 않는다.
Map<int, double> minutesByDay(
  AppState st,
  int startDay,
  int endDay, [
  List<String>? filterNodes,
  bool live = false,
]) => _coveredBy(
  _filtered(timedPieces(st, startDay, endDay, live: live), filterNodes),
  (p) => p.day,
);

/// 기간 전체 공부 시간(분). 겹치는 시간은 한 번. [filterNodes]가 있으면 그
/// 노드만, [live]면 측정 중인 시간도.
double totalMinutes(
  AppState st,
  int startDay,
  int endDay, [
  List<String>? filterNodes,
  bool live = false,
]) => minutesByDay(
  st,
  startDay,
  endDay,
  filterNodes,
  live,
).values.fold(0.0, (a, b) => a + b);

/// 기간 안 노드별 시간(분). 노드 시간 = 자기와 아래 노드 기록이 덮는 시간
/// (겹치면 한 번). 기록 없는 노드는 빠진다. [exam]이면 시험 측정 시간.
Map<String, double> minutesRolledUp(
  AppState st,
  int startDay,
  int endDay, {
  bool exam = false,
}) {
  final groups = <String, List<StudyPiece>>{};
  for (final p in timedPieces(st, startDay, endDay, exam: exam)) {
    final id = p.nodeId;
    if (id == null) continue;
    final chain = st.tree.ancestors(id);
    // 트리에 없는 노드(지워진 노드 등)의 기록은 그 노드 id에만
    for (final a in chain.isEmpty ? [id] : chain.map((n) => n.id)) {
      groups.putIfAbsent(a, () => []).add(p);
    }
  }
  return {for (final e in groups.entries) e.key: coveredMinutes(e.value)};
}

/// 기간 안 노드별 시간(분). 그 노드에 바로 남긴 기록만(겹치면 한 번).
/// 노드 없는 기록은 null 키. [exam]이면 시험 측정 시간, [trackerOnly]면
/// 측정 기록만(플래너 기록 제외).
Map<String?, double> minutesByNode(
  AppState st,
  int startDay,
  int endDay, {
  bool exam = false,
  bool trackerOnly = false,
}) => _coveredBy(
  timedPieces(
    st,
    startDay,
    endDay,
    exam: exam,
  ).where((p) => !trackerOnly || p.fromTracker),
  (p) => p.nodeId,
);

/// 계획 대비: 기간 안 계획 확인 항목 수와 그중 '했음' 수
({int planned, int done}) planCheckCounts(
  AppState st,
  int startDay,
  int endDay, [
  List<String>? filterNodes,
]) {
  var planned = 0, done = 0;
  for (final c in st.checks) {
    if (c.day < startDay || c.day > endDay) continue;
    if (filterNodes != null &&
        filterNodes.isNotEmpty &&
        !filterNodes.contains(c.laneId)) {
      continue;
    }
    planned++;
    if (c.status == PlanCheckStatus.done) done++;
  }
  return (planned: planned, done: done);
}

/// 비율(0~100, 반올림). 분모가 0이면 0.
int percentOf(int part, int whole) =>
    whole <= 0 ? 0 : (part * 100 / whole).round();

/// 루틴 달성: [today] 앞 며칠 중 해당 있는 날(null 제외) 수와 했음 수
({int done, int total}) routineHistoryCounts(
  Iterable<RoutineEntry> routines,
  int today,
) {
  var done = 0, total = 0;
  for (final r in routines) {
    for (final h in r.historyBefore(today)) {
      if (h == null) continue;
      total++;
      if (h == 1) done++;
    }
  }
  return (done: done, total: total);
}

/// 월요일 시작 주: [day]가 속한 주의 월요일

/// [day]가 속한 달의 첫날과 끝날
({int s, int e}) monthOf(int day) {
  final d = StudyDateUtils.dateFromDayIndex(day);
  final first = DateTime.utc(d.year, d.month, 1);
  final last = DateTime.utc(d.year, d.month + 1, 0);
  return (
    s: StudyDateUtils.dayIndexFromDate(first),
    e: StudyDateUtils.dayIndexFromDate(last),
  );
}

/// 기간 안에서 [nodeId]를 잰 세션 수(구간이 여러 개여도 한 번)
int sessionCountOf(AppState st, String nodeId, int startDay, int endDay) {
  final ids = <String>{};
  for (final log in st.trackerLogs) {
    if (log.nodeId != nodeId || log.isExam) continue;
    final d = st.dayOf(log.startMs);
    if (d >= startDay && d <= endDay) ids.add(log.sessionId);
  }
  return ids.length;
}

/// 오늘 할 만한 횟수 계획: 오늘 걸쳐 있는 '회' 단위 계획 중 오늘 아직
/// 재지 않은 첫 계획과 이번 주 잰 횟수. 없으면 null.
({PlanBar bar, int weekCount})? habitSuggestion(AppState st) {
  final today = st.todayIndex;
  final weekStart = st.weekStartOf(today);
  for (final b in st.bars) {
    if (b.unit != '회' || b.startDay > today || b.endDay < today) continue;
    if (sessionCountOf(st, b.laneId, today, today) > 0) continue;
    return (bar: b, weekCount: sessionCountOf(st, b.laneId, weekStart, today));
  }
  return null;
}

/// 회고 근거를 지금 데이터로 다시 계산(조건이 없으면 null)
({int planned, int done, int minutes})? retroNow(AppState st, RetroUnit u) {
  final c = u.condition;
  if (c == null) return null;
  final counts = planCheckCounts(st, c.fromDay, c.toDay, c.nodes);
  return (
    planned: counts.planned,
    done: counts.done,
    minutes: totalMinutes(st, c.fromDay, c.toDay, c.nodes).round(),
  );
}

/// [from]~[to]에 계획(막대·일정식)이 하나도 없는 영역(그 기간 첫날의 영역 순서)
List<TreeNode> areasWithoutPlan(AppState st, int from, int to) {
  final planned = <String>{
    for (final b in st.bars)
      if (b.startDay <= to && b.endDay >= from) ?st.tree.rootOf(b.laneId)?.id,
    for (final x in st.schedules)
      if (st.dayOf(x.endMs - 1) >= from && st.scheduleDayOf(x) <= to)
        ?st.tree.rootOf(x.laneId)?.id,
  };
  return [
    for (final r in st.areaRootsAt(from))
      if (!planned.contains(r.id)) r,
  ];
}

/// 간트에 그릴 날짜 범위: 계획·일정식·오늘을 모두 품는 주들(주 시작 요일 기준)
({int from, int to}) ganttRange(AppState st) {
  var lo = st.todayIndex, hi = st.todayIndex;
  for (final b in st.bars) {
    if (b.startDay < lo) lo = b.startDay;
    if (b.endDay > hi) hi = b.endDay;
  }
  for (final x in st.schedules) {
    final s = st.scheduleDayOf(x), e = st.dayOf(x.endMs - 1);
    if (s < lo) lo = s;
    if (e > hi) hi = e;
  }
  return (from: st.weekStartOf(lo), to: st.weekStartOf(hi) + 6);
}
