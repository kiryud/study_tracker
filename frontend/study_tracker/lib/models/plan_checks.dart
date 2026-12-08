// 확인 필요 자동 생성: 시간이 지났는데 기록이 없는 계획. 자동으로 못 함
// 처리하지 않고 확인 필요로만 둔다(뼈대 설계 '확인 필요').
import '../core/utils/new_id.dart';
import '../core/utils/study_date_utils.dart';
import 'app_state.dart';
import 'day_window.dart';
import 'domain_models.dart';
import 'plan_progress.dart';

extension PlanChecks on AppState {
  /// 일정식 계획이 끝나는 순간(하루 시작 시각 기준, 자정을 넘긴 구간 포함)
  int _scheduleEndMs(ScheduleBlock s) {
    final w = DayWindow.of(this, s.day);
    return w.epochAt(w.spanOfClock(s.startMin, s.endMin).e);
  }

  /// 지금 새로 만들어야 할 확인 필요. 한 계획에 한 번만 만든다(처리한 뒤에도
  /// 다시 만들지 않음).
  List<PlanCheckItem> get missingChecks {
    final known = {for (final c in checks) ?c.planId};
    return [
      for (final b in bars)
        if (!known.contains(b.id) &&
            b.endDay < todayIndex &&
            doneOf(b) == 0 &&
            !_hasRecord(b.laneId, b.startDay, b.endDay, barId: b.id))
          PlanCheckItem(
            id: newId('chk'),
            day: b.endDay,
            laneId: b.laneId,
            title: b.title,
            kindLabel: b.kind,
            status: .pending,
            planId: b.id,
          ),
      for (final s in schedules)
        if (!known.contains(s.id) &&
            _scheduleEndMs(s) <= nowEpochMs &&
            !_hasRecord(s.laneId, s.day, s.day))
          PlanCheckItem(
            id: newId('chk'),
            day: s.day,
            laneId: s.laneId,
            title: s.title,
            kindLabel:
                '일정식 · ${StudyDateUtils.formatMinutesOfDay(s.startMin)}~${StudyDateUtils.formatMinutesOfDay(s.endMin)}',
            status: .pending,
            planId: s.id,
          ),
    ];
  }

  /// [from]~[to] 날에 [laneId](또는 그 아래) 한 일 기록이나 등록한 측정이
  /// 있는가. [barId]가 있으면 다른 계획에 이은 기록은 세지 않는다.
  bool _hasRecord(String laneId, int from, int to, {String? barId}) {
    bool forThis(String? recBar) => recBar == null || recBar == barId;
    bool inRange(int d) => d >= from && d <= to;
    return plannerRecords.any(
          (r) =>
              inRange(r.day) &&
              forThis(r.barId) &&
              tree.isDescendant(r.laneId, laneId),
        ) ||
        trackerLogs.any(
          (l) =>
              l.registered &&
              inRange(dayOf(l.startMs)) &&
              forThis(l.barId) &&
              tree.isDescendant(l.nodeId, laneId),
        );
  }
}
