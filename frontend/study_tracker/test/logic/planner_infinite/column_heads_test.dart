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

/// 가운데 단계(하위가 있는 영역 아래 노드) 하나
TreeNode _midOf(AppHarness h, TreeNode root) => InfiniteHeader.visibleKids(
  h.st.tree,
  root.id,
).firstWhere((k) => InfiniteHeader.visibleKids(h.st.tree, k.id).isNotEmpty);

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
}
