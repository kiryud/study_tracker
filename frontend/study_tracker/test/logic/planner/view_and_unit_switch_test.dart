// 기능: 플래너: 보기 전환, 단위 전환
// 근거: 근거 못 찾음
// 옮기기 전: test/planner_view_p_test.dart
//
// 옮기기 전 머리말:
// issues_1208 P: 플래너 보기 구조 — 하위 탭 이름 '플래너', [보기] 버튼(∞ /
// 캘린더 / 간트)과 따로인 [연 월 주 일] 단위 전환, 보기마다 단위 기억(저장),
// ∞ 좌측 상단은 1·3·7만, 간트 가로 축척
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/calendar_entries.dart';
import 'package:study_tracker/ui/pages/planner/views/gantt_view.dart';
import 'package:study_tracker/ui/pages/planner/views/infinite_calendar_view.dart';
import 'package:study_tracker/ui/pages/planner/views/month_view.dart';
import 'package:study_tracker/ui/pages/planner/views/standard_calendar_views.dart';
import 'package:study_tracker/ui/pages/planner/views/time_grid_view.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(
  WidgetTester t, {
  Size size = const Size(390, 844),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.navigateTo(mainTab: .planner, plannerSub: .planner);
  await AppHarness.settle(t);
  return h;
}

Future<void> _tap(WidgetTester t, String key) async {
  await t.tap(find.byKey(ValueKey(key)));
  await AppHarness.settle(t);
}

Future<void> _pickView(WidgetTester t, PlannerView v) async {
  await _tap(t, 'planner_view_button');
  await _tap(t, 'planner_view_${v.key}');
}

String _viewLabel(WidgetTester t) =>
    t.widget<Text>(find.byKey(const ValueKey('planner_view_label'))).data!;

void main() {
  testWidgets('보기 버튼: 지금 보기 이름, 누르면 세 보기가 펼쳐지고 고르면 접힌다', (t) async {
    final h = await _open(t);
    expect(_viewLabel(t), '∞');
    expect(find.byType(InfiniteCalendarView), findsOneWidget);
    await _tap(t, 'planner_view_button');
    for (final v in PlannerView.values) {
      expect(find.byKey(ValueKey('planner_view_${v.key}')), findsOneWidget);
    }
    await _tap(t, 'planner_view_gantt');
    for (final v in PlannerView.values) {
      expect(find.byKey(ValueKey('planner_view_${v.key}')), findsNothing);
    }
    expect(_viewLabel(t), '간트');
    expect(find.byType(GanttView), findsOneWidget);
    await _pickView(t, .calendar);
    expect(_viewLabel(t), '캘린더');
    expect(find.byType(MonthGridView), findsOneWidget, reason: '캘린더는 처음 월');
    await h.dispose();
  });

  testWidgets('단위 전환은 세 보기가 같이 쓰고, 보기마다 따로 기억(다시 열어도)', (t) async {
    final h = await _open(t);
    expect(h.st.plannerUnit, PlannerUnit.week, reason: '∞는 처음 주');
    await _tap(t, 'planner_unit_month');
    expect(h.st.infiniteUnit, PlannerUnit.month);

    await _pickView(t, .calendar);
    expect(h.st.plannerUnit, PlannerUnit.month);
    await _tap(t, 'planner_unit_week');
    expect(find.byType(TimeGridView), findsOneWidget);
    await _tap(t, 'planner_unit_year');
    expect(find.byType(YearCalendarView), findsOneWidget);
    await _tap(t, 'planner_unit_day');
    expect(find.byType(TimeGridView), findsOneWidget);

    await _pickView(t, .gantt);
    expect(h.st.plannerUnit, PlannerUnit.day, reason: '간트는 처음 하루 한 칸');
    await _tap(t, 'planner_unit_week');

    await _pickView(t, .infinite);
    expect(h.st.plannerUnit, PlannerUnit.month);
    await _pickView(t, .calendar);
    expect(h.st.plannerUnit, PlannerUnit.day);

    final h2 = await h.relaunch();
    expect(h2.st.plannerView, PlannerView.calendar);
    expect(h2.st.infiniteUnit, PlannerUnit.month);
    expect(h2.st.calendarUnit, PlannerUnit.day);
    expect(h2.st.ganttUnit, PlannerUnit.week);
    await h2.dispose();
  });

  testWidgets('연 → 월, 월 → 일 바로 가기는 캘린더 보기의 단위를 바꾼다', (t) async {
    final h = await _open(t);
    h.n.setCalendarViewMode(.day);
    await AppHarness.settle(t);
    expect(h.st.plannerView, PlannerView.calendar);
    expect(h.st.calendarUnit, PlannerUnit.day);
    expect(h.st.infiniteUnit, PlannerUnit.week, reason: '∞ 단위는 그대로');
    await h.dispose();
  });

  testWidgets('간트 축척: 단위를 바꾸면 하루 폭이 그 단위 값', (t) async {
    final h = await _open(t, size: const Size(1280, 900));
    await _pickView(t, .gantt);
    final bar = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('gantt_bar_'),
    );
    expect(bar, findsWidgets, reason: '예시 데이터에 계획 막대');
    final key = t.widget(bar.first).key! as ValueKey<String>;
    final id = key.value.substring('gantt_bar_'.length);
    final b = h.st.bars.firstWhere((x) => x.id == id);
    for (final u in PlannerUnit.values) {
      await _tap(t, 'planner_unit_${u.key}');
      expect(t.takeException(), isNull, reason: u.name);
      final w = t.getSize(find.byKey(key)).width;
      final span = b.endDay - b.startDay + 1;
      expect(
        w,
        moreOrLessEquals(
          (span * ganttDayWidth(u) - 2).clamp(3, double.infinity),
          epsilon: 0.01,
        ),
        reason: u.name,
      );
    }
    await h.dispose();
  });
}
