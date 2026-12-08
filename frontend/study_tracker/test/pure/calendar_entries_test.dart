// issues_1208 F: 주·일·월·간트 보기 항목(계산만)
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/calendar_entries.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/node_tree.dart';

const _day = 700;

AppState _state() => AppState.initial().copyWith(
  dayStartTime: '04:00',
  nodes: const [
    TreeNode(createdAtMs: 0, id: 'A:a', parentId: null, name: 'a'),
    TreeNode(createdAtMs: 0, id: 'm', parentId: 'A:a', name: 'm', order: 0),
    TreeNode(createdAtMs: 0, id: 'x', parentId: 'm', name: 'x', order: 0),
    TreeNode(createdAtMs: 0, id: 'y', parentId: 'A:a', name: 'y', order: 1),
    TreeNode(createdAtMs: 0, id: 'A:b', parentId: null, name: 'b', order: 1),
  ],
  bars: const [
    PlanBar(
      id: 'p1',
      laneId: 'x',
      title: '시각 있는 계획',
      kind: '투두',
      startDay: _day - 1,
      endDay: _day + 1,
      startMin: 9 * 60,
      endMin: 10 * 60,
    ),
    PlanBar(
      id: 'p2',
      laneId: 'y',
      title: '종일 계획',
      kind: '해야 하는 것',
      startDay: _day,
      endDay: _day + 3,
    ),
  ],
  schedules: const [
    ScheduleBlock(
      id: 's1',
      day: _day,
      startMin: 60,
      endMin: 120,
      laneId: 'x',
      title: '새벽 일정',
    ),
  ],
  plannerRecords: const [
    PlannerRecord(
      id: 'r1',
      day: _day,
      laneId: 'x',
      title: '계획에 이은 기록',
      startMin: 9 * 60,
      endMin: 9 * 60 + 30,
      barId: 'p1',
    ),
    PlannerRecord(
      id: 'r2',
      day: _day,
      laneId: 'y',
      title: '계획 없는 한 일',
      isUntimedDid: true,
    ),
  ],
);

void main() {
  group('하루 항목', () {
    test('계획·기록을 모으고 시각 순, 종일은 뒤', () {
      final es = calendarEntriesOn(_state(), _day, CalendarShow.both);
      expect([for (final e in es) e.id], ['p1', 'r1', 's1', 'p2', 'r2']);
      final p1 = es.first;
      expect(p1.span, (s: 5 * 60, e: 6 * 60), reason: '하루 시작 04:00 기준');
      expect(es.firstWhere((e) => e.id == 's1').span, (
        s: 21 * 60,
        e: 22 * 60,
      ), reason: '새벽 01시는 하루 아래쪽');
      expect(es.firstWhere((e) => e.id == 'p2').isTimed, isFalse);
    });

    test('보기 토글: 계획만 / 기록만', () {
      final st = _state();
      expect(
        calendarEntriesOn(st, _day, CalendarShow.plans).every((e) => e.isPlan),
        isTrue,
      );
      expect(
        calendarEntriesOn(st, _day, CalendarShow.records).map((e) => e.id),
        ['r1', 'r2'],
      );
    });

    test('측정 기록은 하루 창에 걸친 부분만', () {
      final start = StudyDateUtils.epochMsAt(_day + 1, 3 * 60);
      final st = _state().copyWith(
        trackerLogs: [
          TrackerLogEntry(
            id: 'l1',
            sessionId: 's',
            startMs: start,
            endMs: start + 2 * 3600 * 1000,
            nodeId: 'x',
          ),
        ],
      );
      final a = calendarEntriesOn(st, _day, CalendarShow.records);
      final b = calendarEntriesOn(st, _day + 1, CalendarShow.records);
      expect(a.firstWhere((e) => e.id == 'l1').span, (s: 23 * 60, e: 24 * 60));
      expect(b.single.span, (s: 0, e: 60));
    });
  });

  test('월 칩: 계획에 이은 기록은 계획 칩에 합침, 계획 없는 기록은 따로', () {
    final chips = monthChipsOf(
      calendarEntriesOn(_state(), _day, CalendarShow.both),
    );
    expect(
      [for (final c in chips) (c.entry.id, c.recorded)],
      [('p1', true), ('s1', false), ('p2', false), ('r2', false)],
    );
    // 기록만 보이면 기록이 따로 칩
    final onlyRec = monthChipsOf(
      calendarEntriesOn(_state(), _day, CalendarShow.records),
    );
    expect([for (final c in onlyRec) c.entry.id], ['r1', 'r2']);
  });

  test('겹치는 항목은 나란히: 이어 겹치는 묶음끼리 칸 수를 나눔', () {
    final r = packColumns(const [
      (s: 0, e: 60),
      (s: 30, e: 90),
      (s: 60, e: 120),
      (s: 200, e: 260),
    ]);
    expect(r, [
      (col: 0, cols: 2),
      (col: 1, cols: 2),
      (col: 0, cols: 2),
      (col: 0, cols: 1),
    ]);
    expect(packColumns(const []), isEmpty);
  });

  group('간트', () {
    test('처음은 영역 줄만(접힘), 펼치면 하위', () {
      final st = _state();
      expect([for (final r in ganttRows(st)) r.node.id], ['A:a', 'A:b']);
      final open = st.copyWith(ganttOpen: {'A:a', 'm'});
      expect(
        [for (final r in ganttRows(open)) (r.node.id, r.depth, r.open)],
        [
          ('A:a', 0, true),
          ('m', 1, true),
          ('x', 2, false),
          ('y', 1, false),
          ('A:b', 0, false),
        ],
      );
      expect(ganttRows(open).last.hasKids, isFalse);
    });

    test('접힌 줄은 하위 계획·기록까지, 펼친 줄은 자기 것만', () {
      final st = _state();
      final area = ganttRows(st).first;
      final items = ganttItemsOf(st, area, CalendarShow.both);
      expect({for (final b in items.bars) b.id}, {'p1', 'p2', 's1'});
      expect(items.recordDays, {_day});
      final opened = st.copyWith(ganttOpen: {'A:a'});
      final row = ganttRows(opened).first;
      expect(ganttItemsOf(opened, row, CalendarShow.both).bars, isEmpty);
      expect(ganttItemsOf(st, area, CalendarShow.plans).recordDays, isEmpty);
    });

    test('트랙 나누기: 겹치는 기간은 다른 트랙', () {
      expect(packDayTracks(const [(s: 1, e: 5), (s: 3, e: 4), (s: 6, e: 8)]), [
        0,
        1,
        0,
      ]);
    });
  });
}
