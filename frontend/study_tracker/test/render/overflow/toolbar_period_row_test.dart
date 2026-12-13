// 기능: 플래너 툴바: 기간 줄
// 근거: 근거 못 찾음
// 옮기기 전: test/planner_toolbar_h3_test.dart
//
// 옮기기 전 머리말:
// issues_1208 H-3: 툴바 줄에는 날짜·기간 글자가 없고, 아래 줄에 ‹ 기간 ›
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';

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
      h.n.setPlannerSubTab(.planner);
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
}
