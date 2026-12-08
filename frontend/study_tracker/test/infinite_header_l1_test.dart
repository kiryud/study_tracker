// issues_1208 L-1: ∞ 보기 머리줄을 트리에서 계산(접기 버튼·행 수·K-1 왼쪽 위)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/infinite_header.dart';

import 'helpers/app_harness.dart';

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

  testWidgets('노드를 보이면 행이 늘고 왼쪽 위 윗줄은 맨 위에 고정(K-1)', (t) async {
    final h = await _openInfinite(t);
    final before = _rows(h);
    final unitsTop = t
        .getTopLeft(find.byKey(const ValueKey('inf_lane_cells')))
        .dy;
    // 가장 깊은 경로의 줄 아래에 보이는 노드를 하나 더 만든다
    final deepest = h.st.tree.nodes
        .where((n) => n.inHeader && !n.isExpired)
        .reduce(
          (a, b) =>
              h.st.tree.ancestors(a.id).length >=
                  h.st.tree.ancestors(b.id).length
              ? a
              : b,
        );
    h.n.addNode(parentId: deepest.id, name: '새 하위');
    await AppHarness.settle(t);
    expect(_rows(h), before + 1);
    expect(
      t.getTopLeft(find.byKey(const ValueKey('inf_lane_cells'))).dy,
      unitsTop,
      reason: '윗줄은 행 수와 관계없이 맨 위',
    );
    // 가운데 줄(연·월·요일 글자)은 맨 위·맨 아래 줄을 뺀 남은 행을 모두
    // 차지한다(issues_1208b AQ)
    final label = find.byKey(const ValueKey('inf_head_year'));
    expect(t.getSize(label).height, closeTo((before + 1 - 2) * _cell, 1));
    // 끄면 다시 줄어든다
    final id = h.st.tree.nodes.firstWhere((n) => n.name == '새 하위').id;
    h.n.setNodeInHeader(id, false);
    await AppHarness.settle(t);
    expect(_rows(h), before);
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('접기 버튼: 누르면 하위가 한 열로 접히고 저장, 다시 누르면 풀림', (t) async {
    final h = await _openInfinite(t);
    final root = h.st.tree.roots.first;
    final btn = find.byKey(ValueKey('inf_fold_${root.id}'));
    expect(btn, findsOneWidget);
    final key = InfiniteHeader.foldKey(root);
    await t.tap(btn);
    await AppHarness.settle(t);
    expect(h.st.collapsedColumns[key], isTrue);
    // 저장 후 다시 열어도 접힘
    final h2 = await h.relaunch();
    expect(h2.st.collapsedColumns[key], isTrue);
    // 초기화 버튼은 없다(issues_1208b AQ). 같은 접기를 다시 누르면 풀린다.
    h2.n.toggleHeaderFold(key);
    await AppHarness.settle(t);
    expect(h2.st.collapsedColumns[key] ?? false, isFalse);
    await h2.dispose();
  });
}
