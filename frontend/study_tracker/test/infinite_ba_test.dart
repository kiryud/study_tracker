// issues_1208b BA: ∞ 보기 1·3·7 버튼은 접힘·열마다 칸 수를 모두 지우고 같은
// 칸 수로, 노란 점은 첫 줄까지 끌고 다시 끌 수 있고 위치는 왼쪽 고정 영역의
// 오른쪽 세로선 위, 접힌 노드는 1칸 열 하나(이름 칸 + 접기 버튼, 빈 칸 없음).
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
  for (final scale in [1.0, 1.3]) {
    testWidgets('1칸 폭 열: 머리는 색 점, 열 이름은 막대 안에 세로로 (s=$scale)', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final h = await _open(t);
      final btn = find.byKey(const ValueKey('inf_lane_cells'));
      while (h.st.infiniteLaneCells != 1) {
        await t.tap(btn);
        await AppHarness.settle(t);
      }
      final today = h.st.todayIndex;
      // 오늘부터 여러 주 이어지는, 화면에 보이는 계획
      final shown = [
        for (final b in h.st.bars)
          if (b.startDay <= today && b.endDay >= today + 21)
            if (find.byKey(ValueKey('inf_bar_stacked_${b.id}')).evaluate()
                case final e when e.isNotEmpty)
              (b, e.first),
      ];
      expect(shown, isNotEmpty, reason: '시드: 오늘부터 3주 넘게 이어지는 계획');
      final (bar, _) = shown.first;
      final stacked = find.byKey(ValueKey('inf_bar_stacked_${bar.id}'));
      expect(t.getSize(stacked).width, closeTo(_cell, 0.5));
      final chars = t
          .widgetList<Text>(
            find.descendant(of: stacked, matching: find.byType(Text)),
          )
          .map((x) => x.data!)
          .toList();
      expect(chars.every((ch) => ch.characters.length == 1), isTrue);
      // 열 이름(계획이 모이는 줄의 머리 이름)을 한 글자씩
      final names = {
        for (final n in h.st.tree.nodes)
          n.headerName.replaceAll(RegExp(r'\s+'), ''),
      };
      expect(names, contains(chars.join()));
      // 머리에는 그 줄의 색 점
      expect(
        find.byWidgetPredicate(
          (w) => switch (w.key) {
            ValueKey(value: final String v) => v.startsWith('inf_leaf_dot_'),
            _ => false,
          },
        ),
        findsWidgets,
      );
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }

  for (final unit in PlannerUnit.values) {
    testWidgets('기간 줄(주차·D-day)은 영역마다 한 줄: 가운데 단계에는 없음 (${unit.name})', (
      t,
    ) async {
      final h = await _open(t, unit: unit);
      final root = _deepRoot(h);
      final mid = _midOf(h, root);
      Finder span(TreeNode n) => find.byKey(ValueKey('inf_span_${n.id}'));
      // 오늘 걸친 계획이 그 영역 아래에 있어야 기간 줄이 화면에 있다
      final under = {
        root.id,
        for (final d in h.st.tree.descendants(root.id)) d.id,
      };
      final today = h.st.todayIndex;
      expect(
        h.st.bars.any(
          (b) =>
              under.contains(b.laneId) &&
              b.startDay <= today &&
              b.endDay >= today,
        ),
        isTrue,
        reason: '시드: 가장 깊은 영역에 오늘 걸친 계획',
      );
      expect(span(root), findsOne);
      expect(span(mid), findsNothing);
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }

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
