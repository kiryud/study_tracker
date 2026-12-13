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
  testWidgets('좌측 상단 칸 수 버튼은 연 단위에서도 1·3·7을 돈다', (t) async {
    final h = await _openInfinite(t, unit: .year);
    final btn = find.byKey(const ValueKey('inf_lane_cells'));
    expect(h.st.infiniteLaneCells, 3);
    await t.tap(btn);
    await AppHarness.settle(t);
    expect(h.st.infiniteLaneCells, 7);
    await t.tap(btn);
    await AppHarness.settle(t);
    expect(h.st.infiniteLaneCells, 1);
    await t.tap(btn);
    await AppHarness.settle(t);
    expect(h.st.infiniteLaneCells, 3);
    await h.dispose();
  });

  // H-5: 좌측 상단 버튼으로 전체를 바꾼 뒤에도 열마다 칸 수를 바꿀 수 있다
  for (final unit in PlannerUnit.values) {
    testWidgets('${unit.name} 단위: 전체 1칸 뒤 열 하나를 3·7로', (t) async {
      final h = await _openInfinite(t, unit: unit);
      expect(h.st.infiniteLaneCells, 3, reason: '기본 3칸');
      final btn = find.byKey(const ValueKey('inf_lane_cells'));
      await t.tap(btn); // 7
      await AppHarness.settle(t);
      await t.tap(btn); // 1
      await AppHarness.settle(t);
      expect(h.st.infiniteLaneCells, 1);
      final lane = h.st.lanes.first.id;
      final dot = find.byKey(ValueKey('inf_leaf_dot_$lane'));
      expect(dot, findsOne, reason: '1칸 폭도 고르기 전부터 색 점(이름 대신)');
      h.n.tapInfiniteHeaderCell('L:$lane');
      await AppHarness.settle(t);
      await t.tap(dot);
      await AppHarness.settle(t);
      expect(h.st.laneCellsOf(lane), 3);
      expect(h.st.laneCellsOf(h.st.lanes.last.id), 1, reason: '다른 열은 그대로');
      await t.tap(dot);
      await AppHarness.settle(t);
      expect(h.st.laneCellsOf(lane), 7);
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }
}
