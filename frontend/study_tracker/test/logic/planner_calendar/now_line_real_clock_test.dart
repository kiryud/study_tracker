import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('주·일 보기의 지금 시각 선은 실제 시계를 따름', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.planner);
    h.n.setCalendarViewMode(.day);
    h.n.setCalendarCursorDay(h.st.todayIndex);
    await AppHarness.settle(t);
    final line = find.byKey(const ValueKey('now_line'));
    final y1 = t.getTopLeft(line).dy;
    await h.advance(3600 * 1000, stepMs: 60 * 1000);
    await AppHarness.settle(t);
    expect(t.getTopLeft(line).dy, greaterThan(y1));
    await h.dispose();
  });
}
