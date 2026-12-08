// issues_1208 H-3: 툴바 줄에는 날짜·기간 글자가 없고, 아래 줄에 ‹ 기간 ›
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import 'helpers/app_harness.dart';

const _sizes = [
  Size(360, 780),
  Size(700, 1000),
  Size(1280, 800),
  Size(844, 390),
];

void main() {
  for (final size in _sizes) {
    testWidgets('${size.width.toInt()}×${size.height.toInt()}: 기간 줄은 툴바 아래', (
      t,
    ) async {
      final h = await AppHarness.launch(t, size: size);
      h.n.selectMainTab(.planner);
      h.n.setPlannerSubTab(.calendar);
      for (final v in CalendarViewMode.values) {
        h.n.setCalendarViewMode(v);
        await AppHarness.settle(t);
        expect(t.takeException(), isNull, reason: v.name);
        final today = t.getRect(find.byIcon(LucideIcons.calendarCheck));
        final label = find.byKey(const ValueKey('cal_period_label'));
        if (!v.hasPeriodNav) {
          expect(label, findsNothing, reason: v.name);
          continue;
        }
        expect(label, findsOneWidget, reason: v.name);
        final row = t.getRect(find.byKey(const ValueKey('cal_period_row')));
        expect(row.top, greaterThanOrEqualTo(today.bottom), reason: v.name);
        for (final k in ['cal_period_prev', 'cal_period_next']) {
          final r = t.getRect(find.byKey(ValueKey(k)));
          expect(r.top, greaterThanOrEqualTo(today.bottom), reason: k);
          expect(r.overlaps(t.getRect(label)), isFalse, reason: k);
        }
      }
      await h.dispose();
    });
  }

  testWidgets('화살표로 기간이 바뀐다', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.calendar);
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
