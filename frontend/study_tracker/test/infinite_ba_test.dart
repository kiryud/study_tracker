// issues_1208b BA: ∞ 보기 1·3·7 버튼은 접힘·열마다 칸 수를 모두 지우고 같은
// 칸 수로, 노란 점은 첫 줄까지 끌고 다시 끌 수 있고 위치는 왼쪽 고정 영역의
// 오른쪽 세로선 위, 접힌 노드는 묶음 열 위에 빈 칸 없이 이름 칸이 병합.
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/infinite_header.dart';
import 'package:study_tracker/models/node_tree.dart';

import 'helpers/app_harness.dart';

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

Future<void> _dragDot(WidgetTester t, double dy) async {
  final g = await t.startGesture(
    t.getCenter(_dot),
    kind: PointerDeviceKind.mouse,
  );
  for (var i = 0; i < 10; i++) {
    await g.moveBy(Offset(0, dy / 10));
    await t.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await AppHarness.settle(t);
}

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

  group('BA-2 노란 점', () {
    testWidgets('머리 위까지 끌어 첫 줄(0)에 놓은 뒤에도 다시 끌 수 있다(마우스)', (t) async {
      final h = await _open(t);
      await _dragDot(t, 7 * _cell);
      expect(h.st.infiniteAnchorLine, 7);
      // 머리 위까지 끌어 올린다(점은 0번 줄에서 멈춤, 마우스는 머리 위)
      await _dragDot(t, -8 * _cell);
      expect(h.st.infiniteAnchorLine, 0);
      // 머리 버튼 위에 머문 마우스의 툴팁이 떠도 점을 덮지 않는다
      await t.pump(const Duration(seconds: 2));
      await _dragDot(t, 4 * _cell);
      expect(h.st.infiniteAnchorLine, 4, reason: '다시 끌림');
      await _dragDot(t, -4 * _cell);
      expect(h.st.infiniteAnchorLine, 0);
      await _dragDot(t, 1 * _cell);
      expect(h.st.infiniteAnchorLine, 1);
      expect(t.takeException(), isNull);
      await h.dispose();
    });

    testWidgets('머리 툴팁은 위로 떠 본문을 덮지 않는다', (t) async {
      final h = await _open(t);
      final fold = find.byTooltip('하위 접기').first;
      final g = await t.createGesture(kind: PointerDeviceKind.mouse);
      await g.addPointer(location: t.getCenter(fold));
      await t.pump();
      await g.moveTo(t.getCenter(fold) + const Offset(0, 1));
      await t.pump(const Duration(seconds: 2));
      final tip = find.text('하위 접기');
      expect(tip, findsOneWidget);
      final body = t.getRect(find.byKey(const ValueKey('inf_class_header')));
      expect(
        t.getRect(tip).bottom,
        lessThanOrEqualTo(body.bottom),
        reason: '툴팁은 머리 아래(본문)로 내려오지 않음',
      );
      await g.removePointer();
      await h.dispose();
    });
  });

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

  group('BA-4 접힌 노드 머리', () {
    test('접힌 영역·가운데 단계: 이름 없는 칸이 없고 이름 칸이 맨 아래 행까지', () {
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
        expect(name.row + name.rowSpan, hd.rows, reason: '맨 아래 행까지');
        final bundle = area.cols.indexWhere(
          (c) => c.kind == HeaderColKind.bundle,
        );
        expect(bundle, greaterThan(0));
        expect(name.lastCol, bundle, reason: '묶음 열까지');
        // 접기 버튼은 그 노드 접기 칸 아래 그대로
        final fold = area.boxes.singleWhere(
          (b) => b.nodeId == foldedId && b.kind == HeaderBoxKind.fold,
        );
        expect(fold.row, name.row + 1);
        expect(fold.firstCol, name.firstCol);
      }
    });

    testWidgets('화면: 다단계 영역을 접어도 묶음 열 위 빈 칸(색 점만 있는 칸)이 없다', (t) async {
      final h = await _open(t);
      final root = _deepRoot(h);
      h.n.toggleHeaderFold(InfiniteHeader.foldKey(root));
      await AppHarness.settle(t);
      expect(find.byTooltip('하위 펼치기'), findsOneWidget);
      // 묶음 열의 색 점(빈 칸에 있던 것)이 없다
      expect(find.byKey(ValueKey('inf_leaf_dot_${root.id}')), findsNothing);
      // 이름은 첫 행에 보인다
      final name = find.text(root.name);
      expect(name, findsWidgets);
      final header = t.getRect(find.byKey(const ValueKey('inf_class_header')));
      expect(t.getRect(name.first).top, lessThan(header.top + _cell));
      // 다시 펼친다(접기 버튼)
      await t.tap(find.byTooltip('하위 펼치기'));
      await AppHarness.settle(t);
      expect(find.byTooltip('하위 펼치기'), findsNothing);
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  });
}
