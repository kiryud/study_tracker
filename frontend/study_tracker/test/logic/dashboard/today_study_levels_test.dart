// 기능: '오늘 공부 시간' 위젯: 계층별 목록
// 근거: 근거 못 찾음
// 옮기기 전: test/dashboard_study_levels_r_test.dart
//
// 옮기기 전 머리말:
// issues_1208 R: 대시보드 '오늘 공부 시간' 위젯의 계층별 목록
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/node_tree.dart';
import 'package:study_tracker/ui/pages/dashboard/today_study_levels.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

/// [m]분 흐르게(1분씩)
Future<void> _wait(AppHarness h, int m) => h.advance(m * 60000, stepMs: 60000);

Finder _row(String id) => find.byKey(ValueKey('study_level_$id'));

String _time(WidgetTester t, String id) =>
    t.widget<Text>(find.byKey(ValueKey('study_level_time_$id'))).data!;

/// 깊이 2 이상인(영역 › 하위 › 그 아래) 만료되지 않은 노드
TreeNode _deepNode(AppState st) => st.tree.nodes.firstWhere(
  (n) =>
      !n.isExpired &&
      st.isPickableNode(n.id) &&
      st.tree.ancestors(n.id).length >= 3,
);

Future<AppHarness> _measure(
  WidgetTester t, {
  Size size = const Size(390, 844),
}) async {
  final h = await AppHarness.launch(t, size: size);
  final node = _deepNode(h.st);
  h.n.setTrackerTarget(TrackerTarget(nodeId: node.id));
  h.n.startOrTogglePauseTimer();
  await _wait(h, 10);
  h.n.selectMainTab(.dash);
  await AppHarness.settle(t);
  return h;
}

void main() {
  tearDown(resetTestClock);

  testWidgets('오늘 기록이 있는 노드만, 처음은 영역만 펼침, 상위 시간 = 하위 합', (t) async {
    final h = await _measure(t);
    final st = h.st;
    final rows = todayLevelTimes(st);
    expect(rows, isNotEmpty);
    for (final l in rows) {
      expect(l.seconds, greaterThan(0), reason: '0인 노드는 안 보임');
    }
    // 영역(깊이 0)과 그 바로 아래(깊이 1)만 보이고 더 깊은 줄은 접혀 있음
    for (final l in rows) {
      expect(
        _row(l.node.id),
        l.depth <= 1 ? findsOneWidget : findsNothing,
        reason: '${l.node.name} 깊이 ${l.depth}',
      );
    }
    // 줄 시간 = 자기와 하위 기록의 합(levelTimes). 측정 중인 노드의 조상은
    // 모두 그 측정 시간을 품는다.
    final measured = rows.firstWhere((l) => l.node.id == _deepNode(st).id);
    for (final l in rows.where((l) => l.depth <= 1)) {
      expect(
        _time(t, l.node.id),
        StudyDateUtils.formatDurationMinutes((l.seconds / 60).floor()),
        reason: l.node.name,
      );
      if (st.tree.isDescendant(measured.node.id, l.node.id)) {
        expect(l.seconds, greaterThanOrEqualTo(measured.seconds));
      }
    }
    await h.dispose();
  });

  testWidgets('펼쳐서 측정 중인 노드까지: 측정 중 표시, 시간이 실시간으로 늘어남', (t) async {
    final h = await _measure(t);
    final node = _deepNode(h.st);
    final chain = h.st.tree.ancestors(node.id).map((n) => n.id).toList();
    // 영역 아래 단계를 차례로 편다
    for (final id in chain.skip(1).take(chain.length - 2)) {
      await t.tap(find.byKey(ValueKey('study_level_toggle_$id')));
      await AppHarness.settle(t);
    }
    expect(_row(node.id), findsOneWidget);
    expect(find.byKey(ValueKey('study_level_live_${node.id}')), findsOneWidget);
    final before = _time(t, node.id);
    await _wait(h, 5);
    await AppHarness.settle(t);
    final after = _time(t, node.id);
    expect(before, isNot(after));
    final l = todayLevelTimes(h.st).firstWhere((x) => x.node.id == node.id);
    expect(
      after,
      StudyDateUtils.formatDurationMinutes((l.seconds / 60).floor()),
    );
    // 다시 접으면 숨는다
    await t.tap(find.byKey(ValueKey('study_level_toggle_${chain[1]}')));
    await AppHarness.settle(t);
    expect(_row(node.id), findsNothing);
    h.n.stopActiveTimer();
    await h.dispose();
  });

  testWidgets('만료된 노드라도 오늘 기록이 있으면 보인다', (t) async {
    final h = await _measure(t);
    final node = _deepNode(h.st);
    final area = h.st.tree.ancestors(node.id).first;
    h.n.stopActiveTimer();
    final pending = h.st.pendingStopResult;
    if (pending != null) {
      h.n.finalizeStopResult(
        registerToPlanner: false,
        chosenTarget: pending.target,
      );
    }
    await AppHarness.settle(t);
    expect(h.n.expireNodeNow(area.id), isNull);
    await AppHarness.settle(t);
    expect(h.st.tree.nodeOf(area.id)?.isExpired, isTrue);
    expect(_row(area.id), findsOneWidget);
    await h.dispose();
  });

  for (final size in const [
    Size(320, 640),
    Size(600, 900),
    Size(840, 1000),
    Size(1280, 800),
    Size(844, 390),
  ]) {
    testWidgets('${size.width.toInt()}×${size.height.toInt()} 배율 1.3: '
        '목록이 길어도 위젯 크기는 그대로, 목록만 스크롤', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final h = await AppHarness.launch(t, size: size);
      h.n.selectMainTab(.dash);
      await AppHarness.settle(t);
      final card = find.byKey(const ValueKey('dash_card_study'));
      final empty = t.getRect(card);
      // 노드를 바꿔 가며 여럿 잰다
      final nodes = h.st.tree.nodes
          .where((n) => !n.isExpired && h.st.isPickableNode(n.id))
          .take(12);
      for (final n in nodes) {
        h.n.setTrackerTarget(TrackerTarget(nodeId: n.id));
        h.n.startOrTogglePauseTimer();
        await _wait(h, 3);
        h.n.stopActiveTimer();
        h.n.finalizeStopResult(
          registerToPlanner: false,
          chosenTarget: h.st.pendingStopResult?.target,
        );
      }
      await AppHarness.settle(t);
      expect(todayLevelTimes(h.st).length, greaterThan(4));
      expect(t.getRect(card), empty);
      final list = t.getRect(find.byKey(const ValueKey('study_levels')));
      expect(list.bottom, lessThanOrEqualTo(empty.bottom));
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }
}
