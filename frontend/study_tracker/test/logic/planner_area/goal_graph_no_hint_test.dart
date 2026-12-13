// 기능: 목표 그래프: 안내 문장 없음, 2층 경로
// 근거: CLAUDE.md:13, spec/decisions.md:30
// 옮기기 전: test/cleanup_j_test.dart
//
// 옮기기 전 머리말:
// issues_1208 J-1·J-2: 목표 그래프 아래 안내 문장 없음·2층 경로 표시,
// '오늘 남은 것'은 리마인더가 아니라 대시보드 리마인더 카드에.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('J-1 목표 그래프: 안내 문장 없음, 2층 경로는 (2층)', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    h.n.navigateTo(mainTab: .planner, plannerSub: .areas);
    await AppHarness.settle(t);
    expect(find.textContaining('실선 화살표'), findsNothing);
    // 범례: 그래프에 있는 것만(목업 .gl)
    final st = h.st;
    final edges1 = st.goalEdges.where((e) => e.layer == 1);
    expect(
      find.byKey(const ValueKey('goal_legend_seq')),
      edges1.any((e) => e.isSequence) ? findsOneWidget : findsNothing,
    );
    expect(
      find.byKey(const ValueKey('goal_legend_rel')),
      edges1.any((e) => !e.isSequence) ? findsOneWidget : findsNothing,
    );
    final zoom = find.text('2층 해야 할 일 보기 →');
    expect(zoom, findsWidgets, reason: '예시 데이터에 2층이 있는 노드');
    await t.tap(zoom.first);
    await AppHarness.settle(t);
    final crumb = t.widget<Text>(find.byKey(const ValueKey('goal_crumb_rest')));
    expect(crumb.data, endsWith(' (2층)'));
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
