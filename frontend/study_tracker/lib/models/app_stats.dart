import '../core/enum/app_enums.dart';
import '../core/utils/study_date_utils.dart';
import 'app_state.dart';
import 'domain_models.dart';

/// 저장된 기록에서 계산하는 통계. 저장하지 않고 매번 계산한다.

/// 날짜별·노드별 공부 시간(분). 플래너 기록(시간 있는 것)과 플래너에 아직
/// 등록하지 않은 측정 기록(시험 제외)을 더한다. [filterNodes]가 있으면 그 노드만.
Map<int, Map<String, double>> minutesByDayAndNode(
  AppState st,
  int startDay,
  int endDay, [
  List<String>? filterNodes,
]) {
  final out = <int, Map<String, double>>{};
  void add(int d, String? nodeId, double mins) {
    if (filterNodes != null &&
        filterNodes.isNotEmpty &&
        (nodeId == null || !filterNodes.contains(nodeId))) {
      return;
    }
    final dayMap = out.putIfAbsent(d, () => {});
    final key = nodeId ?? 'none';
    dayMap[key] = (dayMap[key] ?? 0) + mins;
  }

  for (final r in st.plannerRecords) {
    if (r.day >= startDay && r.day <= endDay && !r.isUntimedDid) {
      add(r.day, r.laneId, r.durationMinutes.toDouble());
    }
  }
  for (final log in st.trackerLogs) {
    if (!log.registered && log.endMs != null && !log.isExam) {
      final d = StudyDateUtils.dayIndexFromEpochMs(
        log.startMs,
        dayStart: st.dayStartTime,
      );
      if (d >= startDay && d <= endDay) {
        add(d, log.nodeId, (log.endMs! - log.startMs) / 60000.0);
      }
    }
  }
  return out;
}

/// 기간 전체 공부 시간(분)
double totalMinutes(AppState st, int startDay, int endDay) {
  var sum = 0.0;
  for (final m in minutesByDayAndNode(st, startDay, endDay).values) {
    for (final v in m.values) {
      sum += v;
    }
  }
  return sum;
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

/// 루틴 달성: 지난 6일 이력 중 해당 있는 날(null 제외) 수와 했음 수
({int done, int total}) routineHistoryCounts(Iterable<RoutineEntry> routines) {
  var done = 0, total = 0;
  for (final r in routines) {
    for (final h in r.history6Days) {
      if (h == null) continue;
      total++;
      if (h == 1) done++;
    }
  }
  return (done: done, total: total);
}

/// 월요일 시작 주: [day]가 속한 주의 월요일
int mondayOf(int day) => day - (((day % 7) + 7) % 7);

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
    final d = StudyDateUtils.dayIndexFromEpochMs(
      log.startMs,
      dayStart: st.dayStartTime,
    );
    if (d >= startDay && d <= endDay) ids.add(log.sessionId);
  }
  return ids.length;
}

/// 오늘 할 만한 횟수 계획: 오늘 걸쳐 있는 '회' 단위 계획 중 오늘 아직
/// 재지 않은 첫 계획과 이번 주 잰 횟수. 없으면 null.
({PlanBar bar, int weekCount})? habitSuggestion(AppState st) {
  final today = st.todayIndex;
  final mon = mondayOf(today);
  for (final b in st.bars) {
    if (b.unit != '회' || b.startDay > today || b.endDay < today) continue;
    if (sessionCountOf(st, b.laneId, today, today) > 0) continue;
    return (bar: b, weekCount: sessionCountOf(st, b.laneId, mon, today));
  }
  return null;
}
