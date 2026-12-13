// 기능: 대시보드 오늘 공부 시간 그래프: 폭·글자 1.3에서 넘침 없음
// 근거: spec/decisions.md:78
// 옮기기 전: test/today_study_graphs_an_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AN: 대시보드 '오늘 공부 시간' 그래프 세 가지(막대·도넛·시간 축).
// 배치, 영역 → 하위 → 위로, 빈 상태, 4가지 폭 × 글자 배율 1.3.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/day_window.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/node_tree.dart';

import '../../helpers/app_harness.dart';

extension on AppStateNotifier {
  // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
  void setForTest(AppState s) => state = s;
}

const _ids = ['study_bar', 'study_donut', 'study_axis'];
const _kinds = ['bar', 'donut', 'axis'];

/// 영역 A(아래 x, x 아래 x1)·B, 오늘 기록: x1 1시간, x 30분(직접), B 1시간
AppState _withToday(AppState st) {
  final w = DayWindow.of(st, st.todayIndex);
  int at(double h) => w.fromMs + (h * 3600000).round();
  TrackerLogEntry log(String id, double a, double b, String node) =>
      TrackerLogEntry(id: id, startMs: at(a), endMs: at(b), nodeId: node);
  return st.copyWith(
    nodes: const [
      TreeNode(createdAtMs: 0, id: 'A', parentId: null, name: '영역A'),
      TreeNode(createdAtMs: 0, id: 'x', parentId: 'A', name: '노드x'),
      TreeNode(createdAtMs: 0, id: 'x1', parentId: 'x', name: '노드x1'),
      TreeNode(createdAtMs: 0, id: 'B', parentId: null, name: '영역B', order: 1),
    ],
    lanes: const [],
    plannerRecords: const [],
    trackerLogs: [
      log('l1', 1, 2, 'x1'),
      log('l2', 2, 2.5, 'x'),
      log('l3', 3, 4, 'B'),
    ],
  );
}

Future<AppHarness> _dash(WidgetTester t, Size size, {bool data = true}) async {
  final h = await AppHarness.launch(t, size: size);
  if (data) h.n.setForTest(_withToday(h.st));
  h.n.setDashboardWidgets(_ids);
  h.n.selectMainTab(.dash);
  await AppHarness.settle(t);
  return h;
}

void main() {
  for (final w in [320.0, 600.0, 840.0, 1280.0]) {
    testWidgets('폭 $w · 글자 1.3: 넘침 없음, 1×1 안에 그래프', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final h = await _dash(t, Size(w, 900));
      for (final (i, k) in _kinds.indexed) {
        final card = find.byKey(ValueKey('dash_card_${_ids[i]}'));
        await t.ensureVisible(card);
        await AppHarness.settle(t);
        final cardRect = t.getRect(card);
        final g = t.getRect(find.byKey(ValueKey('g_$k')));
        expect(g.height, greaterThan(0), reason: k);
        expect(
          cardRect.contains(g.topLeft) && cardRect.contains(g.bottomRight),
          isTrue,
          reason: k,
        );
        await t.tap(find.byKey(ValueKey('g_${k}_open_A')));
        await AppHarness.settle(t);
      }
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }
}
