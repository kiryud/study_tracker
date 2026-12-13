// 기능: ∞ 보기: 머리줄은 트리에서
// 근거: 근거 못 찾음
// 옮기기 전: test/infinite_header_l1_test.dart
//
// 옮기기 전 머리말:
// issues_1208 L-1: ∞ 보기 머리줄을 트리에서 계산(접기 버튼·행 수·K-1 왼쪽 위)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/infinite_header.dart';

import '../../helpers/app_harness.dart';

const _cell = 30.0;

Future<AppHarness> _openInfinite(WidgetTester t, {Size? size}) async {
  final h = await AppHarness.launch(t, size: size ?? const Size(1280, 900));
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(.infinite);
  h.n.setInfiniteUnit(PlannerUnit.week);
  await AppHarness.settle(t);
  return h;
}

int _rows(AppHarness h) => InfiniteHeader.build(
  h.st.tree,
  h.st.tree.roots,
  h.st.collapsedColumns,
).rows;

void main() {
  testWidgets('머리줄에는 트리 노드 이름만(계획 제목 없음), 행 수는 트리에서', (t) async {
    final h = await _openInfinite(t);
    final header = find.byKey(const ValueKey('inf_class_header'));
    expect(header, findsOneWidget);
    expect(t.getSize(header).height, _rows(h) * _cell);
    for (final b in h.st.bars) {
      expect(
        find.descendant(of: header, matching: find.text(b.title)),
        findsNothing,
      );
    }
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
