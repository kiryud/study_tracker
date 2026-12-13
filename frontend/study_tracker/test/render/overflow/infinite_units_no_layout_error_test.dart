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

void main() {
  for (final size in const [
    Size(360, 780), // compact
    Size(700, 1000), // medium
    Size(1280, 800), // expanded
    Size(844, 390), // 폰 가로(heightCompact)
  ]) {
    for (final unit in PlannerUnit.values) {
      testWidgets(
        '${size.width.toInt()}×${size.height.toInt()} ${unit.label} 단위: 레이아웃 오류 없음',
        (t) async {
          final h = await _openInfinite(t, size: size, unit: unit);
          expect(_dot, findsOneWidget);
          expect(t.takeException(), isNull);
          await h.dispose();
        },
      );
    }
  }
}
