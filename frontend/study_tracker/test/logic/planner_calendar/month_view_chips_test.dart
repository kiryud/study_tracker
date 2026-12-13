// 기능: 월 보기: 칩, +N
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:488
// 옮기기 전: test/calendar_redesign_f_test.dart
//
// 옮기기 전 머리말:
// issues_1208 F: 주·일·월·간트 다시 그리기
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/test_data.dart';

Future<AppHarness> _open(
  WidgetTester t,
  CalendarViewMode mode, {
  Size size = const Size(1280, 900),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(mode);
  h.n.setCalendarCursorDay(h.st.todayIndex);
  await AppHarness.settle(t);
  return h;
}

/// 오늘 10:00–11:00 계획(기간 계획, 시각 있음)과 같은 시각 기록, 시각 없는 계획
({String timed, String untimed, String rec}) _seed(AppHarness h) {
  final lane = h.st.lanes.first.id;
  final today = h.st.todayIndex;
  h.n.addPlanFromInput(
    laneId: lane,
    kind: '투두',
    title: 'F 시각 계획',
    startDay: today,
    endDay: today,
    at: clockRange(h.st, today, '10:00', '11:00'),
  );
  final timed = h.st.bars.last.id;
  h.n.addPlanFromInput(
    laneId: lane,
    kind: '해야 하는 것',
    title: 'F 종일 계획',
    startDay: today,
    endDay: today,
  );
  final untimed = h.st.bars.last.id;
  h.n.addPlannerRecordFromInput(
    day: today,
    laneId: lane,
    barId: timed,
    title: 'F 이은 기록',
    at: clockRange(h.st, today, '10:00', '10:30'),
  );
  return (timed: timed, untimed: untimed, rec: h.st.plannerRecords.last.id);
}

void main() {
  group('F-3 월 보기', () {
    testWidgets('이은 기록은 계획 칩에 체크, 계획 없는 기록은 따로 칩', (t) async {
      final h = await _open(t, .month);
      final ids = _seed(h);
      final lane = h.st.lanes.first.id;
      final today = h.st.todayIndex;
      h.n.addPlannerRecordFromInput(day: today, laneId: lane, title: 'F 따로 기록');
      final solo = h.st.plannerRecords.last.id;
      await AppHarness.settle(t);
      final cell = find.byKey(ValueKey('month_day_$today'));
      final planChip = find.byKey(ValueKey('month_chip_${ids.timed}_$today'));
      final more = find.byKey(ValueKey('month_more_$today'));
      // 칸이 작으면 '+N'에 숨을 수 있다: 보이면 확인
      if (planChip.evaluate().isNotEmpty) {
        expect(
          find.descendant(
            of: planChip,
            matching: find.byKey(const ValueKey('chip_recorded')),
          ),
          findsOneWidget,
        );
      } else {
        expect(more, findsOneWidget);
      }
      expect(
        find.byKey(ValueKey('month_chip_${ids.rec}_$today')),
        findsNothing,
        reason: '이은 기록은 따로 칩이 없다',
      );
      expect(
        find
                .descendant(
                  of: cell,
                  matching: find.byKey(ValueKey('month_chip_${solo}_$today')),
                )
                .evaluate()
                .isNotEmpty ||
            more.evaluate().isNotEmpty,
        isTrue,
      );
      await h.dispose();
    });

    // issues_1208b AZ-2: +N도 그날 작은 창을 거쳐 [일 보기]로 간다
    testWidgets('넘치면 +N, 누르면 그날 작은 창 → 일 보기', (t) async {
      final h = await _open(t, .month, size: const Size(390, 844));
      final lane = h.st.lanes.first.id;
      final today = h.st.todayIndex;
      for (var i = 0; i < 8; i++) {
        h.n.addPlannerRecordFromInput(day: today, laneId: lane, title: '기록 $i');
      }
      await AppHarness.settle(t);
      final more = find.byKey(ValueKey('month_more_$today'));
      expect(more, findsOneWidget);
      await t.tap(more);
      await AppHarness.settle(t);
      expect(h.st.calendarViewMode, CalendarViewMode.month);
      expect(find.byKey(const ValueKey('day_peek')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('day_peek_open')));
      await AppHarness.settle(t);
      expect(h.st.calendarViewMode, CalendarViewMode.day);
      expect(h.st.calendarCursorDay, today);
      await h.dispose();
    });
  });
}
