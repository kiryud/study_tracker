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

/// 시간 있는 기록(플래너 시간 기록, 끝난 측정 구간. 시험 제외)을 날마다
/// 나눈 조각. 하루 시작 시각을 넘긴 기록은 걸친 날마다 그날 몫만 나온다.
Iterable<({int day, String? nodeId, double minutes})> timedPieces(
  AppState st,
  int startDay,
  int endDay,
) sync* {
  Iterable<({int day, String? nodeId, double minutes})> split(
    int from,
    int to,
    String? nodeId,
  ) sync* {
    for (var d = st.dayOf(from); d <= st.dayOf(to - 1); d++) {
      if (d < startDay || d > endDay) continue;
      final w = DayWindow.of(st, d);
      final a = from > w.fromMs ? from : w.fromMs;
      final b = to < w.toMs ? to : w.toMs;
      // 앞뒤 창이 겹치는 날(하루 시작 시각을 바꾼 날)은 조각 시작이 속한 날에만
      if (b > a && st.dayOf(a) == d) {
        yield (day: d, nodeId: nodeId, minutes: (b - a) / 60000);
      }
    }
  }

  for (final r in st.plannerRecords) {
    if (r.isUntimedDid) continue;
    yield* split(r.startMs!, r.endMs!, r.laneId);
  }
  for (final log in st.trackerLogs) {
    final end = log.endMs;
    if (end == null || log.isExam || end <= log.startMs) continue;
    yield* split(log.startMs, end, log.nodeId);
  }
}

/// 날짜별·노드별 공부 시간(분). [timedPieces]를 더한다.
/// [filterNodes]가 있으면 그 노드만.
Map<int, Map<String, double>> minutesByDayAndNode(
  AppState st,
  int startDay,
  int endDay, [
  List<String>? filterNodes,
]) {
  final out = <int, Map<String, double>>{};
  for (final e in timedPieces(st, startDay, endDay)) {
    final mins = e.minutes;
    if (filterNodes != null &&
        filterNodes.isNotEmpty &&
        (e.nodeId == null || !filterNodes.contains(e.nodeId))) {
      continue;
    }
    final dayMap = out.putIfAbsent(e.day, () => {});
    final key = e.nodeId ?? 'none';
    dayMap[key] = (dayMap[key] ?? 0) + mins;
  }
  return out;
}

/// 날짜별·영역별 공부 시간(분). 영역은 기록한 노드의 루트 id, 영역이 없는
/// 기록(노드 없음·트리에 없는 노드)은 null 키. [filterNodes]는
/// [minutesByDayAndNode]와 같다.
Map<int, Map<String?, double>> minutesByDayAndArea(
  AppState st,
  int startDay,
  int endDay, [
  List<String>? filterNodes,
]) => {
  for (final MapEntry(key: day, value: byNode) in minutesByDayAndNode(
    st,
    startDay,
    endDay,
    filterNodes,
  ).entries)
    day: byNode.entries.fold(<String?, double>{}, (m, e) {
      final area = st.tree.rootOf(e.key)?.id;
      m[area] = (m[area] ?? 0) + e.value;
      return m;
    }),
};

/// 기간 전체 공부 시간(분). [filterNodes]가 있으면 그 노드(와 아래)만.
double totalMinutes(
  AppState st,
  int startDay,
  int endDay, [
  List<String>? filterNodes,
]) {
  var sum = 0.0;
  for (final m in minutesByDayAndNode(
    st,
    startDay,
    endDay,
    filterNodes,
  ).values) {
    for (final v in m.values) {
      sum += v;
    }
  }
  return sum;
}

/// 기간 안 노드별 공부 시간(분). 기록한 노드와 그 위 모든 노드에 더한다
/// (노드 시간 = 자기와 아래 노드 기록의 합). 기록 없는 노드는 빠진다.
Map<String, double> minutesRolledUp(AppState st, int startDay, int endDay) {
  final out = <String, double>{};
  for (final e in timedPieces(st, startDay, endDay)) {
    final mins = e.minutes;
    if (e.nodeId == null) continue;
    final chain = st.tree.ancestors(e.nodeId);
    // 트리에 없는 노드(지워진 노드 등)의 기록은 그 노드 id에만
    final ids = chain.isEmpty ? [e.nodeId!] : chain.map((n) => n.id);
    for (final id in ids) {
      out[id] = (out[id] ?? 0) + mins;
    }
  }
  return out;
}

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
