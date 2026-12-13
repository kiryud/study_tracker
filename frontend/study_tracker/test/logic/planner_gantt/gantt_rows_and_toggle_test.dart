// 기능: 간트: 영역 줄 펼치기, 보기 토글
// 근거: 근거 못 찾음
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
  group('F-4 간트', () {
    testWidgets('처음은 영역 줄만, 펼치면 하위, 접힘 상태는 저장', (t) async {
      var h = await _open(t, .gantt);
      final roots = h.st.tree.roots;
      expect(roots, isNotEmpty);
      for (final r in roots) {
        expect(find.byKey(ValueKey('gantt_name_${r.id}')), findsOneWidget);
      }
      final root = roots.firstWhere((r) => h.st.tree.kidsOf(r.id).isNotEmpty);
      final kid = h.st.tree.kidsOf(root.id).first;
      expect(find.byKey(ValueKey('gantt_name_${kid.id}')), findsNothing);
      await t.tap(find.byKey(ValueKey('gantt_toggle_${root.id}')));
      await AppHarness.settle(t);
      expect(find.byKey(ValueKey('gantt_name_${kid.id}')), findsOneWidget);

      h = await h.relaunch();
      expect(h.st.ganttOpen, contains(root.id));
      await h.dispose();
    });

    testWidgets('보기 토글: 기록만이면 계획 막대가 없다', (t) async {
      final h = await _open(t, .gantt);
      _seed(h);
      await AppHarness.settle(t);
      bool barShown() => find
          .byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('gantt_bar_'),
          )
          .evaluate()
          .isNotEmpty;
      expect(barShown(), isTrue);
      h.n.setCalendarShow(CalendarShow.records);
      await AppHarness.settle(t);
      expect(barShown(), isFalse);
      await h.dispose();
    });
  });
}
