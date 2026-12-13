// 기능: 플래너 툴바: 기간 줄
// 근거: 근거 못 찾음
// 옮기기 전: test/planner_toolbar_h3_test.dart
//
// 옮기기 전 머리말:
// issues_1208 H-3: 툴바 줄에는 날짜·기간 글자가 없고, 아래 줄에 ‹ 기간 ›
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('화살표로 기간이 바뀐다', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.planner);
    h.n.setCalendarViewMode(.week);
    await AppHarness.settle(t);
    final d0 = h.st.calendarCursorDay;
    await t.tap(find.byKey(const ValueKey('cal_period_next')));
    await AppHarness.settle(t);
    expect(h.st.calendarCursorDay, d0 + 7);
    await t.tap(find.byKey(const ValueKey('cal_period_prev')));
    await AppHarness.settle(t);
    expect(h.st.calendarCursorDay, d0);
    await h.dispose();
  });
}
