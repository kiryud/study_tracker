// 기능: 캘린더 보기: 창 크기·배율마다 같은 구성
// 근거: CLAUDE.md:25, CLAUDE.md:23
// 옮기기 전: test/calendar_redesign_f_test.dart
//
// 옮기기 전 머리말:
// issues_1208 F: 주·일·월·간트 다시 그리기
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/test_data.dart';

const _sizes = [
  Size(360, 780),
  Size(700, 1000),
  Size(1280, 800),
  Size(844, 390),
];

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
  group('F-5 크기마다 같은 구조, 오류 없음', () {
    for (final size in _sizes) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('${size.width.toInt()}×${size.height.toInt()} 배율 $scale', (
          t,
        ) async {
          t.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
          final h = await _open(t, .week, size: size);
          _seed(h);
          for (final mode in [
            CalendarViewMode.month,
            CalendarViewMode.week,
            CalendarViewMode.day,
            CalendarViewMode.gantt,
          ]) {
            for (final overlay in [false, true]) {
              h.n.setCalendarViewMode(mode);
              h.n.setCalendarOverlay(overlay);
              await AppHarness.settle(t);
              expect(t.takeException(), isNull, reason: '$mode $overlay');
              expect(
                find.byKey(const ValueKey('cal_period_row')),
                findsOneWidget,
              );
            }
          }
          await h.dispose();
        });
      }
    }
  });
}
