import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';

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
  testWidgets('큰 화면에서도 오른쪽 상세 영역이 없다(B-4)', (t) async {
    final h = await _openInfinite(t);
    if (h.st.bars.isNotEmpty) {
      h.n.selectPlanBar(h.st.bars.first.id);
      await AppHarness.settle(t);
    }
    expect(find.text('선택한 항목'), findsNothing);
    await h.dispose();
  });
}
