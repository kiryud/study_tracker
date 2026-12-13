// 기능: '오늘 공부 시간' 그래프 세 가지
// 근거: spec/decisions.md:78
// 옮기기 전: test/today_study_graphs_an_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AN: 대시보드 '오늘 공부 시간' 그래프 세 가지(막대·도넛·시간 축).
// 배치, 영역 → 하위 → 위로, 빈 상태, 4가지 폭 × 글자 배율 1.3.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/day_window.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/node_tree.dart';
import 'package:study_tracker/ui/pages/dashboard/today_study_graphs.dart';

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

String _level(WidgetTester t, String k) =>
    t.widget<Text>(find.byKey(ValueKey('g_${k}_level'))).data!;

void main() {
  test('칸 계산: 영역 단계, 하위 단계(부모 직접 시간은 부모 이름 칸)', () {
    final st = _withToday(AppState.initial());
    final segs = [
      for (final l in st.trackerLogs)
        TimerSegment(nodeId: l.nodeId, startMs: l.startMs, endMs: l.endMs!),
    ];
    final top = todayGraphSlices(st, segs, null);
    expect(
      [for (final s in top) (s.nodeId, s.seconds / 60, s.canOpen)],
      [('A', 90.0, true), ('B', 60.0, false)],
    );
    final inA = todayGraphSlices(st, segs, 'A');
    expect([for (final s in inA) (s.nodeId, s.seconds / 60)], [('x', 90.0)]);
    final inX = todayGraphSlices(st, segs, 'x');
    expect(
      [for (final s in inX) (s.nodeId, s.seconds / 60, s.canOpen)],
      [('x1', 60.0, false), ('x', 30.0, false)],
    );
    // 시간 축: 구간이 속하는 칸
    expect(todayGraphSliceOf(st, segs[0], null), 'A');
    expect(todayGraphSliceOf(st, segs[0], 'A'), 'x');
    expect(todayGraphSliceOf(st, segs[1], 'x'), 'x');
    expect(todayGraphSliceOf(st, segs[2], 'A'), isNull);
  });

  testWidgets('세 위젯 배치, 영역 → 하위 → 위로', (t) async {
    final h = await _dash(t, const Size(390, 844));
    for (final (i, k) in _kinds.indexed) {
      final card = find.byKey(ValueKey('dash_card_${_ids[i]}'));
      await t.ensureVisible(card);
      await AppHarness.settle(t);
      expect(find.byKey(ValueKey('g_$k')), findsOneWidget);
      expect(_level(t, k), startsWith('오늘 '));
      expect(find.byKey(ValueKey('g_${k}_up')), findsNothing);
      // 하위가 없는 영역 B는 칩이 아닌 범례
      expect(find.byKey(ValueKey('g_${k}_leg_B')), findsOneWidget);
      expect(find.byKey(ValueKey('g_${k}_open_B')), findsNothing);

      await t.tap(find.byKey(ValueKey('g_${k}_open_A')));
      await AppHarness.settle(t);
      expect(_level(t, k), '영역A 1시간 30분');
      expect(find.byKey(ValueKey('g_${k}_up')), findsOneWidget);
      await t.tap(find.byKey(ValueKey('g_${k}_open_x')));
      await AppHarness.settle(t);
      expect(_level(t, k), '노드x 1시간 30분');
      expect(find.byKey(ValueKey('g_${k}_leg_x1')), findsOneWidget);
      expect(find.byKey(ValueKey('g_${k}_leg_x')), findsOneWidget);
      // 칩을 눌러도 화면은 대시보드 그대로
      expect(h.st.mainTab, MainNavTab.dash);

      await t.tap(find.byKey(ValueKey('g_${k}_up')));
      await AppHarness.settle(t);
      expect(_level(t, k), '영역A 1시간 30분');
      await t.tap(find.byKey(ValueKey('g_${k}_up')));
      await AppHarness.settle(t);
      expect(_level(t, k), startsWith('오늘 '));
    }
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('그래프 면을 누르면 트래커 기록의 오늘 목록으로', (t) async {
    final h = await _dash(t, const Size(1280, 900));
    await t.tap(find.byKey(const ValueKey('g_donut')));
    await AppHarness.settle(t);
    expect(h.st.mainTab, MainNavTab.tracker);
    expect(h.st.trackerSubTab, TrackerSubTab.log);
    await h.dispose();
  });

  testWidgets('빈 상태: 0분과 빈 그래프, 칩 없음', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.setForTest(
      h.st.copyWith(trackerLogs: const [], plannerRecords: const []),
    );
    h.n.setDashboardWidgets(_ids);
    h.n.selectMainTab(.dash);
    await AppHarness.settle(t);
    for (final k in _kinds) {
      await t.ensureVisible(find.byKey(ValueKey('g_$k')));
      expect(_level(t, k), '오늘 0분');
    }
    expect(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.contains('_open_'),
      ),
      findsNothing,
    );
    expect(t.takeException(), isNull);
    await h.dispose();
  });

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
