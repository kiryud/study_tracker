import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/infinite_header.dart';
import 'package:study_tracker/models/node_tree.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(WidgetTester t, {PlannerUnit unit = .week}) async {
  final h = await AppHarness.launch(t, size: const Size(1280, 900));
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(.infinite);
  h.n.setInfiniteUnit(unit);
  await AppHarness.settle(t);
  return h;
}

/// 단계가 가장 깊은 영역(가운데 단계가 있는 영역)
TreeNode _deepRoot(AppHarness h) {
  int depth(TreeNode n) {
    final kids = InfiniteHeader.visibleKids(h.st.tree, n.id);
    return 1 + kids.fold(0, (d, k) => depth(k) > d ? depth(k) : d);
  }

  return h.st.tree.roots.reduce((a, b) => depth(a) >= depth(b) ? a : b);
}

/// 가운데 단계(하위가 있는 영역 아래 노드) 하나
TreeNode _midOf(AppHarness h, TreeNode root) => InfiniteHeader.visibleKids(
  h.st.tree,
  root.id,
).firstWhere((k) => InfiniteHeader.visibleKids(h.st.tree, k.id).isNotEmpty);

void main() {
  group('BA-1 1·3·7 버튼', () {
    testWidgets('따로 정한 열·접힌 영역·가운데 단계까지 모두 같은 칸 수', (t) async {
      final h = await _open(t);
      final root = _deepRoot(h);
      final mid = _midOf(h, root);
      final lanes = h.st.lanes;
      expect(lanes.length, greaterThan(1));
      // 열 색 점·Ctrl+휠·핀치로 바꾼 값, 영역 색 점(7칸), 가운데 단계 접기
      h.n.setLaneCells(lanes.first.id, 7);
      h.n.stepLaneCells(lanes.last.id, -1);
      h.n.cycleAreaColumnWidth(h.st.tree.roots.last.name);
      h.n.toggleHeaderFold(InfiniteHeader.foldKey(mid));
      h.n.toggleHeaderFold(InfiniteHeader.foldKey(root));
      await AppHarness.settle(t);
      expect(h.st.collapsedColumns, isNotEmpty);
      expect(h.st.laneCells, isNotEmpty);

      await t.tap(find.byKey(const ValueKey('inf_lane_cells')));
      await AppHarness.settle(t);
      expect(h.st.collapsedColumns, isEmpty, reason: '모든 접힘 해제');
      expect(h.st.laneCells, isEmpty);
      final cells = h.st.infiniteLaneCells;
      for (final l in lanes) {
        expect(h.st.laneCellsOf(l.id), cells, reason: l.id);
      }
      // 화면: 접혔던 영역·가운데 단계의 접기 버튼이 다시 '하위 접기'
      expect(find.byTooltip('하위 펼치기'), findsNothing);
      expect(t.takeException(), isNull);
      await h.dispose();
    });

    testWidgets('누를 때마다 1 → 3 → 7 → 1, 매번 모든 열이 같은 값', (t) async {
      final h = await _open(t);
      for (var i = 0; i < 3; i++) {
        h.n.setLaneCells(h.st.lanes.first.id, 1);
        h.n.toggleHeaderFold(InfiniteHeader.foldKey(_deepRoot(h)));
        await AppHarness.settle(t);
        final before = h.st.infiniteLaneCells;
        await t.tap(find.byKey(const ValueKey('inf_lane_cells')));
        await AppHarness.settle(t);
        expect(h.st.infiniteLaneCells, isNot(before));
        expect(h.st.collapsedColumns, isEmpty);
        expect(h.st.lanes.map((l) => h.st.laneCellsOf(l.id)).toSet(), {
          h.st.infiniteLaneCells,
        });
      }
      await h.dispose();
    });
  });
}
