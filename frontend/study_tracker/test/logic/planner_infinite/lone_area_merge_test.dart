// 기능: ∞ 보기: 하위 없는 영역 칸 병합
// 근거: spec/decisions.md:88
// 옮기기 전: test/infinite_lone_area_ar_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AR: ∞ 보기 분류 머리에서 아래 단계가 없는 영역은 빈 칸 없이
// 영역 칸이 맨 아래 행까지 병합되고, 그 영역의 계획은 그 열에 그려진다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/infinite_header.dart';

import '../../helpers/app_harness.dart';

const _cell = 30.0;

Future<AppHarness> _open(WidgetTester t) async {
  final h = await AppHarness.launch(t, size: const Size(1280, 900));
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

/// [name] 글자를 담은 머리 칸(Positioned)의 크기
Size _boxOf(WidgetTester t, String name) {
  final header = find.byKey(const ValueKey('inf_class_header'));
  final text = find.descendant(of: header, matching: find.text(name));
  expect(text, findsOneWidget);
  return t.getSize(
    find.ancestor(of: text, matching: find.byType(Positioned)).first,
  );
}

void main() {
  for (final deep in [false, true]) {
    testWidgets('하위 없는 영역: 빈 줄 칸 없이 영역 칸 병합(${deep ? '4행 이상' : '3행'})', (
      t,
    ) async {
      final h = await _open(t);
      if (deep) {
        // 4단계 영역을 넣어 머리를 최소(3행)보다 높게
        final r = h.n.addNode(name: '깊은영역');
        final m = h.n.addNode(parentId: r, name: '가운데');
        final k = h.n.addNode(parentId: m, name: '아래');
        h.n.addNode(parentId: k, name: '대상');
      } else {
        // 보이는 노드를 모두 끄면 머리는 최소 3행(issues_1208b BC)
        for (final n in h.st.tree.nodes.where((n) => !n.isRoot)) {
          h.n.setNodeInHeader(n.id, false);
        }
      }
      final id = h.n.addNode(name: '혼자영역');
      await AppHarness.settle(t);
      final rows = _rows(h);
      expect(rows > InfiniteHeader.minRows, deep);
      if (!deep) expect(rows, InfiniteHeader.minRows);
      final size = _boxOf(t, '혼자영역');
      expect(size.height, closeTo(rows * _cell, 0.5));
      // 이 영역 열의 이름 없는 줄 칸(색 점)은 없다
      expect(find.byKey(ValueKey('inf_leaf_dot_$id')), findsNothing);
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }
}
