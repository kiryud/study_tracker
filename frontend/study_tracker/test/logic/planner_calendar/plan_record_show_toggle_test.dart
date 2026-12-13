// 기능: 주·일 보기: 계획만·기록만, 카드 제목
// 근거: 근거 못 찾음
// 옮기기 전: test/calendar_show_z_test.dart
//
// 옮기기 전 머리말:
// issues_1208 Z: 주·일에서 계획만·기록만이면 남은 쪽이 열 폭 전체, 기록 카드
// 제목은 노드 이름
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/calendar_entries.dart';
import 'package:study_tracker/ui/pages/planner/views/calendar_card.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';
import '../../helpers/test_data.dart';

Future<AppHarness> _open(WidgetTester t, CalendarViewMode mode) async {
  final h = await AppHarness.launch(t, size: const Size(1280, 900));
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(mode);
  h.n.setCalendarCursorDay(h.st.todayIndex);
  await AppHarness.settle(t);
  return h;
}

/// 오늘 10:00–11:00 계획과 그 시각 기록(제목은 노드 이름과 다르게)
({String plan, String rec, String lane}) _seed(AppHarness h) {
  final lane = h.st.lanes.firstWhere((l) => h.st.isPickableNode(l.id)).id;
  final today = h.st.todayIndex;
  h.n.addPlanFromInput(
    laneId: lane,
    kind: '투두',
    title: 'Z 계획',
    startDay: today,
    endDay: today,
    at: clockRange(h.st, today, '10:00', '11:00'),
  );
  final plan = h.st.bars.last.id;
  h.n.addPlannerRecordFromInput(
    day: today,
    laneId: lane,
    title: 'Z 기록 제목',
    at: clockRange(h.st, today, '10:00', '10:30'),
  );
  return (plan: plan, rec: h.st.plannerRecords.last.id, lane: lane);
}

void main() {
  tearDown(resetTestClock);

  for (final mode in [CalendarViewMode.week, CalendarViewMode.day]) {
    testWidgets('${mode.name}: 한쪽만 보이면 남은 쪽이 열 폭 전체, 배치 버튼 꺼짐', (t) async {
      final h = await _open(t, mode);
      final ids = _seed(h);
      await AppHarness.settle(t);
      final today = h.st.todayIndex;
      final plan = find.byKey(ValueKey('card_${ids.plan}_$today'));
      final rec = find.byKey(ValueKey('card_${ids.rec}_$today'));
      IconButton layout() =>
          t.widget<IconButton>(find.byKey(const ValueKey('cal_layout')));

      // 둘 다 + 나란히: 계획 왼쪽 반 | 기록 오른쪽 반
      expect(h.st.calendarOverlay, isFalse);
      final p0 = t.getRect(plan), r0 = t.getRect(rec);
      expect(p0.right, lessThanOrEqualTo(r0.left + 0.5));
      expect(layout().onPressed, isNotNull);

      // 기록만: 계획 줄이 사라지고 기록이 열 왼쪽 끝부터 폭 전체
      await t.tap(find.byKey(const ValueKey('cal_show_plans')));
      await AppHarness.settle(t);
      expect(h.st.calendarShow, CalendarShow.records);
      expect(plan, findsNothing);
      final r1 = t.getRect(rec);
      expect(r1.left, closeTo(p0.left, 0.5), reason: '열 왼쪽 끝부터');
      expect(r1.right, closeTo(r0.right, 0.5), reason: '열 오른쪽 끝까지');
      expect(layout().onPressed, isNull, reason: '한쪽만이면 배치 토글 꺼짐');

      // 계획만: 계획이 폭 전체
      h.n.setCalendarShow(CalendarShow.plans);
      await AppHarness.settle(t);
      expect(rec, findsNothing);
      final p2 = t.getRect(plan);
      expect(p2.left, closeTo(p0.left, 0.5));
      expect(p2.right, closeTo(r0.right, 0.5));
      expect(layout().onPressed, isNull);

      // 둘 다로 돌아오면 배치 토글(나란히)을 다시 따른다
      h.n.setCalendarShow(CalendarShow.both);
      await AppHarness.settle(t);
      expect(t.getRect(plan), p0);
      expect(t.getRect(rec), r0);
      await h.dispose();
    });
  }

  testWidgets('기록 카드 제목은 노드 이름, 계획 카드는 계획 이름', (t) async {
    final h = await _open(t, .day);
    final ids = _seed(h);
    await AppHarness.settle(t);
    final today = h.st.todayIndex;
    String titleOf(String id) => t
        .widget<CalendarCard>(
          find.descendant(
            of: find.byKey(ValueKey('card_${id}_$today')),
            matching: find.byType(CalendarCard),
          ),
        )
        .title;
    expect(titleOf(ids.rec), h.st.nodeLabel(ids.lane));
    expect(titleOf(ids.plan), 'Z 계획');
    await h.dispose();
  });

  testWidgets('노드가 없는 기록은 노드 없음', (t) async {
    final h = await _open(t, .day);
    const entry = CalEntry(
      id: 'x',
      source: .log,
      title: '측정',
      nodeId: null,
      span: (s: 0, e: 30),
    );
    expect(calendarCardTitle(h.st, entry), '노드 없음');
    const gone = CalEntry(
      id: 'y',
      source: .record,
      title: '기록',
      nodeId: '__지운_노드__',
      span: null,
    );
    expect(calendarCardTitle(h.st, gone), '노드 없음');
    await h.dispose();
  });
}
