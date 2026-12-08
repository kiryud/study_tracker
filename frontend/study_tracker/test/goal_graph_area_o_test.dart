// issues_1208 O-4: 목표 그래프 영역 고르기(저장, 빈칸 없음), '› 1층 학습 대상'
// 삭제, 목표 칸과 영역의 연결(트리 노드 → 루트, 없으면 경로 글자)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/goal_graph.dart';

import 'helpers/app_harness.dart';

Future<AppHarness> _open(
  WidgetTester t, {
  Size size = const Size(1280, 900),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.navigateTo(mainTab: .planner, plannerSub: .areas);
  await AppHarness.settle(t);
  return h;
}

String _shownArea(WidgetTester t) =>
    t.widget<Text>(find.byKey(const ValueKey('goal_crumb_root'))).data!;

void main() {
  testWidgets('처음에는 첫 영역, 고르면 그 영역 그래프와 이름, 다시 열어도 그대로', (t) async {
    final h = await _open(t);
    final areas = goalGraphAreas(h.st);
    expect(areas.length, greaterThan(1), reason: '예시 데이터에 영역이 여럿');
    expect(h.st.goalGraphAreaId, isNull);
    expect(_shownArea(t), areas.first.name);
    expect(find.text('› 1층 학습 대상'), findsNothing);
    expect(find.byKey(const ValueKey('goal_crumb_rest')), findsNothing);

    // 첫 영역 그래프: 그 영역 칸만
    final first = goalGraphVisible(h.st, 1, areas.first.id).nodes;
    expect(first, isNotEmpty);
    for (final n in first) {
      expect(find.text(n.title), findsWidgets, reason: n.title);
    }

    await t.tap(find.byKey(const ValueKey('goal_area_picker')));
    await AppHarness.settle(t);
    for (final r in areas) {
      expect(find.byKey(ValueKey('goal_area_${r.id}')), findsOneWidget);
    }
    final other = areas.firstWhere(
      (r) => goalGraphVisible(h.st, 1, r.id).nodes.isEmpty,
    );
    await t.tap(find.byKey(ValueKey('goal_area_${other.id}')));
    await AppHarness.settle(t);
    expect(h.st.goalGraphAreaId, other.id);
    expect(_shownArea(t), other.name);
    for (final n in first) {
      expect(find.text(n.title), findsNothing, reason: '다른 영역 칸은 안 보임');
    }

    final h2 = await h.relaunch();
    expect(h2.st.goalGraphAreaId, other.id);
    h2.n.navigateTo(mainTab: .planner, plannerSub: .areas);
    await AppHarness.settle(t);
    expect(_shownArea(t), other.name);
    await h2.dispose();
  });

  testWidgets('고른 영역이 만료되면 빈칸 대신 첫 영역', (t) async {
    final h = await _open(t);
    final areas = goalGraphAreas(h.st);
    h.n.setGoalGraphArea(areas[1].id);
    await AppHarness.settle(t);
    expect(_shownArea(t), areas[1].name);
    expect(h.n.expireNodeNow(areas[1].id), isNull);
    await AppHarness.settle(t);
    expect(goalGraphAreas(h.st).map((r) => r.id), isNot(contains(areas[1].id)));
    expect(_shownArea(t), areas.first.name);
    await h.dispose();
  });

  testWidgets('영역 이름을 바꾸면: 트리 노드에 이어진 칸은 남고 경로 글자뿐인 칸은 빠진다', (t) async {
    final h = await _open(t);
    final root = goalGraphArea(h.st)!;
    final before = goalGraphVisible(h.st, 1, root.id).nodes;
    final linked = [
      for (final n in before)
        if (h.st.tree.contains(n.nodeIdInTree)) n.id,
    ];
    final pathOnly = [
      for (final n in before)
        if (!h.st.tree.contains(n.nodeIdInTree)) n.id,
    ];
    expect(linked, isNotEmpty);
    expect(pathOnly, isNotEmpty, reason: '예시 데이터에 트리 노드 없는 칸이 있음');
    // 앱에 이름 바꾸기가 없어 상태를 직접 바꾼다
    final renamed = h.st.copyWith(
      nodes: [
        for (final n in h.st.nodes)
          n.id == root.id ? n.copyWith(name: '${root.name}2') : n,
      ],
    );
    final after = {
      for (final n in goalGraphVisible(renamed, 1, root.id).nodes) n.id,
    };
    expect(after, containsAll(linked));
    for (final id in pathOnly) {
      expect(after, isNot(contains(id)), reason: id);
    }
    await h.dispose();
  });

  for (final w in const [320.0, 600.0]) {
    testWidgets('$w 폭 1.3배: 영역 이름 칸이 비지 않고 넘치지 않음', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final h = await _open(t, size: Size(w, 800));
      expect(_shownArea(t), isNotEmpty);
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }
}
