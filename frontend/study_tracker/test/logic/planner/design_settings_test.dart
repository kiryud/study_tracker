// 기능: 플래너 디자인 설정
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:540, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:684
// 옮기기 전: test/planner_design_l2_test.dart
//
// 옮기기 전 머리말:
// issues_1208 L-2: 플래너 디자인 설정(진입 버튼, 머리줄 노드 보이기, 주·하루,
// 빨간 날)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/widget/common/app_wheel_picker.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/red_days.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _openPlanner(WidgetTester t) async {
  final h = await AppHarness.launch(t, size: const Size(1280, 900));
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  await AppHarness.settle(t);
  return h;
}

Future<void> _openDesign(WidgetTester t) async {
  await t.tap(find.byKey(const ValueKey('planner_design')));
  await AppHarness.settle(t);
}

void main() {
  testWidgets('진입 버튼은 오른쪽 버튼 묶음의 맨 왼쪽, 누르면 디자인 설정', (t) async {
    final h = await _openPlanner(t);
    final design = t.getCenter(find.byKey(const ValueKey('planner_design')));
    final today = t.getCenter(
      find.byTooltip('모드: ${h.st.plannerInputMode.label}'),
    );
    expect(design.dx, lessThan(today.dx));
    await _openDesign(t);
    expect(find.text('플래너 디자인 설정'), findsOneWidget);
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('머리줄 노드 스위치는 노드의 머리줄 보이기 값을 바꾼다(영역은 스위치 없음)', (t) async {
    final h = await _openPlanner(t);
    await _openDesign(t);
    final root = h.st.tree.roots.first;
    expect(find.byKey(ValueKey('design_in_header_${root.id}')), findsNothing);
    final node = h.st.tree.kidsOf(root.id).first;
    final before = node.inHeader;
    final sw = find.byKey(ValueKey('design_in_header_${node.id}'));
    await t.scrollUntilVisible(
      sw,
      300,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('planner_design_list')),
        matching: find.byType(Scrollable),
      ),
    );
    await t.tap(sw);
    await AppHarness.settle(t);
    expect(h.st.tree.nodeOf(node.id)!.inHeader, !before);
    await h.dispose();
  });

  testWidgets('주 시작 요일·하루 시작 시각은 앱 설정과 같은 값', (t) async {
    final h = await _openPlanner(t);
    await _openDesign(t);
    final week = find.byKey(const ValueKey('design_week_start'));
    await t.scrollUntilVisible(
      week,
      300,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('planner_design_list')),
        matching: find.byType(Scrollable),
      ),
    );
    await t.tap(week);
    await AppHarness.settle(t);
    // 펼친 목록의 항목(쪽의 빨간 날 '일요일' 이름과 구분)
    await t.tap(
      find.descendant(
        of: find.byType(MenuItemButton),
        matching: find.text('일요일'),
      ),
    );
    await AppHarness.settle(t);
    expect(h.st.weekStartDay, 6);
    // 하루 시작 시각 휠(issues_1208b AE): 시를 6으로
    final hour = find.byKey(const ValueKey('design_day_start_hour'));
    await t.ensureVisible(hour);
    await t.tap(hour);
    await AppHarness.settle(t);
    await t.enterText(find.byKey(AppWheelPicker.editKey), '6');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await AppHarness.settle(t);
    expect(h.st.dayStartTime, '06:00');
    await h.dispose();
  });

  testWidgets('빨간 날 토글: 저장되고 월 보기 날짜 색에 반영', (t) async {
    final h = await _openPlanner(t);
    h.n.setCalendarViewMode(.month);
    await AppHarness.settle(t);
    final c = AppColors.light;
    // 보이는 달의 일요일·토요일 하나
    final cursor = h.st.calendarCursorDay;
    final month = StudyDateUtils.dateFromDayIndex(cursor).month;
    final days = [
      for (var d = cursor - 31; d <= cursor + 31; d++)
        if (StudyDateUtils.dateFromDayIndex(d).month == month &&
            d != h.st.todayIndex)
          d,
    ];
    final sun = days.firstWhere((d) => d % 7 == 6);
    final sat = days.firstWhere((d) => d % 7 == 5);
    Color? colorOf(int d) {
      final txt = find.descendant(
        of: find.byKey(ValueKey('month_day_$d')),
        matching: find.text('${StudyDateUtils.dateFromDayIndex(d).day}'),
      );
      return t.widget<Text>(txt.first).style?.color;
    }

    expect(h.st.redDays, const RedDaySettings());
    expect(colorOf(sun), c.redDay);
    expect(colorOf(sat), c.ink);
    h.n.setRedDays(
      h.st.redDays
          .withSlot(DaySlot.saturday, DayMark.basic)
          .withSlot(DaySlot.sunday, DayMark.none),
    );
    await AppHarness.settle(t);
    expect(colorOf(sun), c.ink);
    // 토요일 기본 색은 파랑
    expect(colorOf(sat), c.satDay);
    final h2 = await h.relaunch();
    expect(h2.st.redDays.saturday, DayMark.basic);
    expect(h2.st.redDays.sunday, DayMark.none);
    await h2.dispose();
  });
}
