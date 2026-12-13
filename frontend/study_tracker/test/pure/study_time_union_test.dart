// 기능: 공부 시간 합계: 기간 안으로 자르고 겹치는 시간은 한 번
// 근거: 근거 못 찾음
// 옮기기 전: test/pure/study_time_union_aa_test.dart
//
// 옮기기 전 머리말:
// issues_1208 AA: 공부 시간 합계는 기간 창 안으로 자르고 겹치는 시간은 한 번
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/app_stats.dart';
import 'package:study_tracker/models/day_window.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/node_tree.dart';
import 'package:study_tracker/models/tracker_levels.dart';

const _day = 700;

/// 하루 시작 04:00, 영역 A 아래 노드 x·y
AppState _base() => AppState.initial().copyWith(
  dayStartTime: '04:00',
  nodes: const [
    TreeNode(createdAtMs: 0, id: 'A', parentId: null, name: 'A'),
    TreeNode(createdAtMs: 0, id: 'x', parentId: 'A', name: 'x', order: 0),
    TreeNode(createdAtMs: 0, id: 'y', parentId: 'A', name: 'y', order: 1),
  ],
);

/// [day] 하루 창의 시작에서 [h]시간 뒤(04:00 기준이라 0 = 04:00)
int _at(AppState st, int day, double h) =>
    DayWindow.of(st, day).fromMs + (h * 3600000).round();

TrackerLogEntry _log(String id, int a, int b, String node) =>
    TrackerLogEntry(id: id, startMs: a, endMs: b, nodeId: node);

void main() {
  test('같은 노드의 겹치는 기록 둘은 한 번만(10:00–11:00, 10:30–11:30 = 90분)', () {
    final b = _base();
    final st = b.copyWith(
      trackerLogs: [
        _log('l1', _at(b, _day, 6), _at(b, _day, 7), 'x'),
        _log('l2', _at(b, _day, 6.5), _at(b, _day, 7.5), 'x'),
      ],
    );
    expect(totalMinutes(st, _day, _day), 90);
    expect(minutesByDayAndNode(st, _day, _day)[_day]!['x'], 90);
    expect(minutesRolledUp(st, _day, _day)['A'], 90);
    expect(minutesByDay(st, _day, _day)[_day], 90);
  });

  test('다른 노드끼리 겹치면 노드마다는 제 시간, 위 노드·전체는 한 번', () {
    final b = _base();
    final st = b.copyWith(
      trackerLogs: [_log('l1', _at(b, _day, 6), _at(b, _day, 7), 'x')],
      plannerRecords: [
        PlannerRecord.timed(
          id: 'r1',
          startMs: _at(b, _day, 6.5),
          endMs: _at(b, _day, 7.5),
          laneId: 'y',
          title: 'r',
        ),
      ],
    );
    final byNode = minutesByDayAndNode(st, _day, _day)[_day]!;
    expect(byNode['x'], 60);
    expect(byNode['y'], 60);
    expect(minutesRolledUp(st, _day, _day)['A'], 90);
    expect(minutesByDayAndArea(st, _day, _day)[_day]!['A'], 90);
    expect(totalMinutes(st, _day, _day), 90);
  });

  test('전날 23:00 → 오늘 06:00 기록(하루 시작 04:00)은 오늘 2시간, 전날 5시간', () {
    final b = _base();
    final st = b.copyWith(
      trackerLogs: [_log('n', _at(b, _day - 1, 19), _at(b, _day, 2), 'x')],
    );
    expect(totalMinutes(st, _day, _day), 120);
    expect(totalMinutes(st, _day - 1, _day - 1), 300);
  });

  test('측정 중인 구간과 저장된 구간이 겹치면 한 번(측정 중 포함 합계)', () {
    final b = _base();
    final now = _at(b, _day, 6); // 10:00
    final st = b.copyWith(
      nowEpochMs: now,
      trackerTarget: const TrackerTarget(nodeId: 'x'),
      activeRun: ActiveTimerRun(
        startMs: _at(b, _day, 5), // 09:00
        kind: TimerKind.stopwatch,
      ),
      trackerLogs: [_log('l1', _at(b, _day, 4), _at(b, _day, 5.5), 'x')],
    );
    expect(totalMinutes(st, _day, _day), 90, reason: '저장된 것만');
    // 08:00–09:30 ∪ 09:00–10:00 = 08:00–10:00
    expect(totalMinutes(st, _day, _day, null, true), 120);
  });

  test('겹치는 기록이 아무리 많아도 하루 합계는 하루 창 길이를 넘지 않는다', () {
    final b = _base();
    final st = b.copyWith(
      trackerLogs: [
        for (var i = 0; i < 6; i++)
          _log('l$i', _at(b, _day - 1, 12), _at(b, _day + 1, 3), 'x'),
      ],
      plannerRecords: [
        PlannerRecord.timed(
          id: 'r',
          startMs: _at(b, _day, 0),
          endMs: _at(b, _day, 24),
          laneId: 'y',
          title: 'r',
        ),
      ],
    );
    final w = DayWindow.of(st, _day);
    expect(totalMinutes(st, _day, _day), (w.toMs - w.fromMs) / 60000);
  });

  test('coveredMinutes: 붙은 구간·떨어진 구간·빈 목록', () {
    ({int day, String? nodeId, int fromMs, int toMs, bool fromTracker}) p(
      int a,
      int b,
    ) => (
      day: 0,
      nodeId: null,
      fromMs: a * 60000,
      toMs: b * 60000,
      fromTracker: true,
    );
    expect(coveredMinutes([p(0, 10), p(10, 20), p(30, 40)]), 30);
    expect(coveredMinutes([p(5, 8), p(0, 10)]), 10);
    expect(coveredMinutes(const []), 0);
  });

  test('계층 시간(levelTimes): 노드 안·상위에서 겹치는 시간은 한 번(issues_1208b AN)', () {
    final b = _base();
    // x 10:00–11:00, x 10:30–11:30, y 11:00–12:00 → x 90분, y 60분, A 120분
    final segs = [
      TimerSegment(
        nodeId: 'x',
        startMs: _at(b, _day, 6),
        endMs: _at(b, _day, 7),
      ),
      TimerSegment(
        nodeId: 'x',
        startMs: _at(b, _day, 6.5),
        endMs: _at(b, _day, 7.5),
      ),
      TimerSegment(
        nodeId: 'y',
        startMs: _at(b, _day, 7),
        endMs: _at(b, _day, 8),
      ),
    ];
    final rows = {
      for (final l in levelTimes(b.tree, segs)) l.node.id: l.seconds / 60,
    };
    expect(rows, {'A': 120, 'x': 90, 'y': 60});
  });
}
