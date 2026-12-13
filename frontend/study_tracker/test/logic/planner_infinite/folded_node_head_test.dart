import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/infinite_header.dart';
import 'package:study_tracker/models/node_tree.dart';

import '../../helpers/app_harness.dart';

const _cell = 30.0;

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

void main() {
  group('BA-4 접힌 노드 머리', () {
    test('접힌 영역·가운데 단계: 1칸 열 하나, 이름 칸 아래는 접기 버튼(빈 칸 없음)', () {
      TreeNode n(String id, String? p, String name, int o) => TreeNode(
        createdAtMs: 0,
        id: id,
        parentId: p,
        name: name,
        inHeader: true,
        order: o,
      );
      final t = NodeTree([
        n('r', null, '영역', 0),
        n('m', 'r', '가운데', 0),
        n('a', 'm', '대상1', 0),
        n('b', 'm', '대상2', 1),
      ]);
      for (final key in ['A:영역', 'N:m']) {
        final hd = InfiniteHeader.build(t, t.roots, {key: true});
        expect(hd.rows, 3);
        final area = hd.areas.single;
        final blank = area.boxes.where(
          (b) => b.kind != HeaderBoxKind.fold && b.title.isEmpty,
        );
        expect(blank, isEmpty, reason: '$key: 이름 없는 칸 없음');
        final foldedId = key == 'A:영역' ? 'r' : 'm';
        final name = area.boxes.singleWhere(
          (b) => b.nodeId == foldedId && b.kind != HeaderBoxKind.fold,
        );
        // 접은 노드는 하위까지 통틀어 열 하나(뼈대 설계 '접힌 열': 1칸)
        final own = area.cols.where((c) => c.nodeId == foldedId).toList();
        expect(own, hasLength(1), reason: key);
        expect(
          own.single.kind,
          key == 'A:영역' ? HeaderColKind.foldedArea : HeaderColKind.foldedLine,
        );
        expect(own.single.drawsBars, isFalse);
        for (final id in ['a', 'b']) {
          expect(area.cols[area.colOfNode[id]!], own.single);
          expect(area.boxes.where((b) => b.nodeId == id), isEmpty);
        }
        expect(name.rowSpan, 1);
        expect(name.firstCol, name.lastCol);
        // 접기 버튼은 이름 칸 바로 아래부터 맨 아래 행까지 같은 열
        final fold = area.boxes.singleWhere(
          (b) => b.nodeId == foldedId && b.kind == HeaderBoxKind.fold,
        );
        expect(fold.row, name.row + 1);
        expect(fold.row + fold.rowSpan, hd.rows);
        expect(fold.firstCol, name.firstCol);
        expect(fold.lastCol, name.firstCol);
      }
    });

    testWidgets('화면: 다단계 영역을 접으면 1칸만 남는다(하위 열·계획 막대 없음)', (t) async {
      final h = await _open(t);
      final root = _deepRoot(h);
      // 화면에 그려진 계획 막대 수
      int bars() => t
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .where((w) => '${w.painter.runtimeType}' == '_PlanBarPolygonPainter')
          .length;
      final under = {
        root.id,
        for (final d in h.st.tree.descendants(root.id)) d.id,
      };
      final barsBefore = bars();
      expect(
        h.st.bars.where((b) => under.contains(b.laneId)),
        isNotEmpty,
        reason: '예시 데이터의 다단계 영역에 계획이 있어야 한다',
      );
      final foldBtn = find.byKey(ValueKey('inf_fold_${root.id}'));
      final before = t.getRect(foldBtn);
      h.n.toggleHeaderFold(InfiniteHeader.foldKey(root));
      await AppHarness.settle(t);
      expect(find.byTooltip('하위 펼치기'), findsOneWidget);
      // 접기 버튼은 같은 자리 1칸
      final after = t.getRect(foldBtn);
      expect(after.left, closeTo(before.left, 0.5));
      expect(after.width, closeTo(_cell, 0.5));
      expect(find.byKey(ValueKey('inf_leaf_dot_${root.id}')), findsNothing);
      // 그 영역의 계획 막대는 그리지 않는다
      expect(bars(), lessThan(barsBefore));
      // 다시 펼친다(접기 버튼)
      await t.tap(find.byTooltip('하위 펼치기'));
      await AppHarness.settle(t);
      expect(find.byTooltip('하위 펼치기'), findsNothing);
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  });
}
