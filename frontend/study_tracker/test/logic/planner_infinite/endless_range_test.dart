import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';

final _dot = find.byKey(const ValueKey('inf_anchor_dot'));

Future<AppHarness> _openInfinite(
  WidgetTester t, {
  Size size = const Size(1280, 900),
  PlannerUnit unit = .week,
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(.infinite);
  h.n.setInfiniteUnit(unit);
  await AppHarness.settle(t);
  return h;
}

double _dotY(WidgetTester t) => t.getCenter(_dot).dy;

Finder _dayCell(int day) => find.byKey(ValueKey('inf_day_$day'));

void main() {
  testWidgets('끝없이 내려가도 오늘 버튼으로 돌아온다(범위 무한)', (t) async {
    final h = await _openInfinite(t);
    final today = h.st.todayIndex;
    // 창 크기(4000줄)보다 멀리: 여러 번 크게 끌어 창을 옮기게 한다
    for (var i = 0; i < 6; i++) {
      final any = find.byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey<String> && k.value.startsWith('inf_day_');
      });
      await t.dragFrom(t.getCenter(any.first), const Offset(0, -600));
      await t.pumpAndSettle();
    }
    expect(_dayCell(today), findsNothing);
    h.n.jumpToToday();
    await AppHarness.settle(t);
    expect(_dayCell(today), findsOneWidget);
    expect(t.getTopLeft(_dayCell(today)).dy, closeTo(_dotY(t), 1.0));
    await h.dispose();
  });
}
