import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';

const _cell = 30.0;
final _dot = find.byKey(const ValueKey('inf_anchor_dot'));

Future<AppHarness> _open(WidgetTester t, {PlannerUnit unit = .week}) async {
  final h = await AppHarness.launch(t, size: const Size(1280, 900));
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(.infinite);
  h.n.setInfiniteUnit(unit);
  await AppHarness.settle(t);
  return h;
}

void main() {
  for (final unit in [PlannerUnit.week, PlannerUnit.month]) {
    testWidgets('BA-3 ${unit.name}: 노란 점 중심은 특이사항 열 오른쪽 세로선 위', (t) async {
      final h = await _open(t, unit: unit);
      for (final line in [0, 3]) {
        h.n.setInfiniteAnchorLine(line);
        await AppHarness.settle(t);
        final special = t.getRect(
          find.byKey(const ValueKey('inf_special_head')),
        );
        final header = t.getRect(
          find.byKey(const ValueKey('inf_class_header')),
        );
        final c = t.getCenter(_dot);
        // 특이사항 칸의 오른쪽 격자선(1px) 가운데
        expect(c.dx, closeTo(special.right - 0.5, 0.01));
        // 머리 아래 끝(첫 줄 위 선)에서 [line]칸 아래 가로 격자선
        expect(c.dy, closeTo(header.bottom + line * _cell, 0.5));
      }
      await h.dispose();
    });
  }
}
