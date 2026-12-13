// 기능: 노드 생성·만료·삭제
// 근거: 근거 못 찾음
// 옮기기 전: test/node_lifecycle_n_test.dart
//
// 옮기기 전 머리말:
// issues_1208 N: 노드 생성·만료·삭제(앱 상태·화면)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/node_lifecycle.dart';
import 'package:study_tracker/models/node_tree.dart';

import '../../helpers/app_harness.dart';

/// 계획과 기록이 둘 다 있는, 만료되지 않은 끝 노드
String _busyLeaf(AppState st) => st.tree.nodes
    .where(
      (n) =>
          !n.isExpired &&
          st.tree.allKidsOf(n.id).isEmpty &&
          st.bars.any((b) => b.laneId == n.id) &&
          st.trackerLogs.any((l) => l.nodeId == n.id),
    )
    .first
    .id;

void main() {
  testWidgets('새 노드는 만든 실제 시각을 갖고, 추정값이 아니다', (t) async {
    final h = await AppHarness.launch(t);
    final root = h.st.tree.roots.firstWhere((r) => !r.isExpired);
    final id = h.n.addNode(parentId: root.id, name: '새 노드');
    final n = h.st.tree.nodeOf(id)!;
    expect(n.createdAtMs, h.wallNow);
    expect(n.createdAtEstimated, isFalse);
    expect(n.isExpired, isFalse);
    await h.dispose();
  });

  testWidgets('예시의 기간 지난 노드는 켤 때 끝난 다음 날 하루 시작으로 자동 만료', (t) async {
    final h = await AppHarness.launch(t);
    final st = h.st;
    final ended = st.tree.nodes.where((n) {
      final p = st.tree.effectivePeriod(n.id);
      return p != null && st.dayStartMsOf(p.e + 1) <= st.nowEpochMs;
    }).toList();
    expect(ended, isNotEmpty, reason: '예시에 기간이 끝난 노드가 있어야 함');
    for (final n in ended) {
      final p = st.tree.effectivePeriod(n.id)!;
      expect(n.expiredAtMs, lessThanOrEqualTo(st.dayStartMsOf(p.e + 1)));
      expect(n.isExpired, isTrue);
    }
    await h.dispose();
  });

  testWidgets('직접 만료 → 대상 고르기에서 빠지고, 되돌리면 다시 고를 수 있음', (t) async {
    final h = await AppHarness.launch(t);
    final id = _busyLeaf(h.st);
    expect(h.n.expireNodeNow(id), isNull);
    expect(h.st.tree.nodeOf(id)!.expiredAtMs, h.wallNow);
    expect(h.st.isPickableNode(id), isFalse);
    h.n.setTrackerTarget(TrackerTarget(nodeId: id));
    expect(h.st.trackerTarget?.nodeId, isNot(id), reason: '만료 노드는 측정 대상 불가');
    // 기록은 그대로 남는다
    expect(h.st.trackerLogs.any((l) => l.nodeId == id), isTrue);
    expect(h.n.restoreExpiredNode(id), isNull);
    expect(h.st.isPickableNode(id), isTrue);
    h.n.setTrackerTarget(TrackerTarget(nodeId: id));
    expect(h.st.trackerTarget?.nodeId, id);
    await h.dispose();
  });

  testWidgets('측정 중인 노드가 만료되면 그 시각에 측정을 멈추고 기록으로 저장', (t) async {
    final h = await AppHarness.launch(t);
    final id = _busyLeaf(h.st);
    final parent = h.st.tree.nodeOf(id)!.parentId!;
    h.n.setTrackerSubTab(.stopwatch);
    h.n.setTrackerTarget(TrackerTarget(nodeId: id));
    h.n.startOrTogglePauseTimer();
    final sid = h.st.activeRun!.sessionId;
    await h.advance(60000);
    // 삭제는 막힌다(조상도)
    expect(h.n.deleteNode(parent), NodeDeleteBlock.measuring);
    h.n.expireNodeNow(parent);
    expect(h.st.activeRun, isNull);
    expect(h.st.pendingStopResult, isNull);
    final log = h.st.trackerLogs.where((l) => l.sessionId == sid).single;
    expect(log.nodeId, id);
    expect(log.endMs, h.st.tree.nodeOf(id)!.expiredAtMs);
    await h.dispose();
  });

  testWidgets('삭제: 하위·계획·기록이 함께 지워지고 다른 노드 기록은 그대로', (t) async {
    final h = await AppHarness.launch(t);
    final leaf = _busyLeaf(h.st);
    final target = h.st.tree.nodeOf(leaf)!.parentId!;
    final ids = h.st.subtreeIds(target);
    final counts = h.st.deletionCountsOf(target);
    expect(counts.descendants, ids.length - 1);
    expect(counts.plans, greaterThan(0));
    expect(counts.records, greaterThan(0));
    final otherLogs = h.st.trackerLogs
        .where((l) => !ids.contains(l.nodeId))
        .toList();
    final otherBars = h.st.bars.where((b) => !ids.contains(b.laneId)).toList();
    expect(h.n.deleteNode(target), isNull);
    final st = h.st;
    expect(st.nodes.any((n) => ids.contains(n.id)), isFalse);
    expect(st.lanes.any((l) => ids.contains(l.id)), isFalse);
    expect(st.bars.any((b) => ids.contains(b.laneId)), isFalse);
    expect(st.trackerLogs.any((l) => ids.contains(l.nodeId)), isFalse);
    expect(st.plannerRecords.any((r) => ids.contains(r.laneId)), isFalse);
    expect(st.checks.any((c) => ids.contains(c.laneId)), isFalse);
    expect(st.trackerLogs, otherLogs);
    expect(st.bars, otherBars);
    await h.dispose();
  });

  testWidgets('구조 편집 ⋯ 삭제: 개수를 적은 확인 창, 대신 만료하기', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.areas);
    await AppHarness.settle(t);
    await t.tap(find.text('구조 편집').first);
    await AppHarness.settle(t);
    final root = h.st.tree.roots.firstWhere((r) => !r.isExpired);
    final k = h.st.deletionCountsOf(root.id);
    await t.tap(find.byKey(ValueKey('tree_more_${root.id}')));
    await AppHarness.settle(t);
    await t.tap(find.byKey(const ValueKey('tree_menu_delete')));
    await AppHarness.settle(t);
    expect(
      find.textContaining(
        '하위 노드 ${k.descendants}개, 계획 ${k.plans}개, 기록 ${k.records}개',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('만료와 달리'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('node_delete_expire_instead')));
    await AppHarness.settle(t);
    expect(h.st.tree.nodeOf(root.id)!.isExpired, isTrue);
    expect(h.st.tree.descendants(root.id).every((d) => d.isExpired), isTrue);
    // 만료된 노드 메뉴에는 되돌리기
    await t.tap(find.byKey(ValueKey('tree_more_${root.id}')));
    await AppHarness.settle(t);
    expect(find.byKey(const ValueKey('tree_menu_restore')), findsOneWidget);
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('다시 켜도 만료 값이 남는다(저장)', (t) async {
    final h = await AppHarness.launch(t);
    final id = _busyLeaf(h.st);
    h.n.expireNodeNow(id);
    final at = h.st.tree.nodeOf(id)!.expiredAtMs;
    final h2 = await h.relaunch();
    final TreeNode n = h2.st.tree.nodeOf(id)!;
    expect(n.expiredAtMs, at);
    expect(n.expiredAuto, isFalse);
    await h2.dispose();
  });
}
