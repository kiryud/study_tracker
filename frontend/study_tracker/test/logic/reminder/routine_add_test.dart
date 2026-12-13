// 기능: 리마인더 추가: 루틴
// 근거: 근거 못 찾음
// 옮기기 전: test/reminder_input_u_test.dart
//
// 옮기기 전 머리말:
// issues_1208 U: 리마인더 추가 화면(투두·루틴·복습)과 입력 화면 공통 틀
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/node_tree.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

/// 리마인더에서 [button] 묶음(루틴·복습·투두)의 추가 화면을 연다
Future<AppHarness> _open(
  WidgetTester t,
  String button, {
  Size size = const Size(390, 844),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.reminder);
  await AppHarness.settle(t);
  final add = find.widgetWithText(TextButton, button);
  await t.ensureVisible(add);
  await AppHarness.settle(t);
  await t.tap(add);
  await AppHarness.settle(t);
  return h;
}

/// 노드 고르기 창에서 [node]까지 내려가 고른다
Future<void> _pickNode(WidgetTester t, AppState st, String nodeId) async {
  await t.tap(find.byKey(const ValueKey('reminder_node')));
  await AppHarness.settle(t);
  for (final n in st.tree.ancestors(nodeId)) {
    await t.tap(find.byKey(ValueKey('picker_kid_${n.id}')));
    await AppHarness.settle(t);
  }
  await t.tap(find.text('이 노드로'));
  await AppHarness.settle(t);
}

Future<void> _name(WidgetTester t, String name) async {
  await t.enterText(find.byType(TextField).first, name);
  await AppHarness.settle(t);
}

Future<void> _save(WidgetTester t) async {
  await t.tap(find.byKey(const ValueKey('input_save')));
  await AppHarness.settle(t);
}

/// 깊이 2 이상, 줄이 있는 만료 안 된 노드
TreeNode _deep(AppState st) => st.tree.nodes.firstWhere(
  (n) =>
      st.isPickableNode(n.id) &&
      st.laneById(n.id) != null &&
      st.tree.ancestors(n.id).length >= 3,
);

void main() {
  tearDown(resetTestClock);

  group('루틴', () {
    testWidgets('수량 목표: 라벨은 짧게, 비우면 단위 막힘, 넣으면 단위 기본값', (t) async {
      final h = await _open(t, '루틴');
      expect(find.text('수량 목표'), findsOneWidget);
      TextField unit() =>
          t.widget<TextField>(find.byKey(const ValueKey('routine_unit')));
      expect(unit().enabled, isFalse);
      expect(unit().controller!.text, '');
      await t.enterText(find.byKey(const ValueKey('routine_goal')), '30');
      await AppHarness.settle(t);
      expect(unit().enabled, isTrue);
      expect(unit().controller!.text, '개');
      // 폰은 두 칸을 위아래로
      final g = t.getRect(find.byKey(const ValueKey('routine_goal')));
      final u = t.getRect(find.byKey(const ValueKey('routine_unit')));
      expect(u.top, greaterThan(g.bottom));
      await _name(t, '수량 루틴');
      await _save(t);
      final r = h.st.routines.last;
      expect(r.qtyGoal, 30);
      expect(r.qtyUnit, '개');
    });

    testWidgets('수량을 비우면 단위는 저장하지 않음', (t) async {
      final h = await _open(t, '루틴');
      await _name(t, '수량 없는 루틴');
      await _save(t);
      final r = h.st.routines.last;
      expect(r.qtyGoal, isNull);
      expect(r.qtyUnit, isNull);
    });

    testWidgets('요일 7칸은 좁은 폰에서도 한 줄에 모두, 폭이 같음', (t) async {
      await _open(t, '루틴', size: const Size(320, 700));
      final rects = [
        for (var d = 0; d < 7; d++)
          t.getRect(find.byKey(ValueKey('routine_day_$d'))),
      ];
      for (final r in rects) {
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(320));
        expect(r.width, closeTo(rects.first.width, 0.5));
      }
    });

    testWidgets('요일: 프리셋은 요일을 한 번에, 직접 바꾸면 프리셋 선택이 풀림', (t) async {
      final h = await _open(t, '루틴');
      bool chip(String key) =>
          t.widget<ChoiceChip>(find.byKey(ValueKey(key))).selected;
      bool day(int d) =>
          t.widget<FilterChip>(find.byKey(ValueKey('routine_day_$d'))).selected;
      expect(chip('routine_preset_매일'), isTrue);
      await t.tap(find.byKey(const ValueKey('routine_preset_평일')));
      await AppHarness.settle(t);
      expect(
        [for (var d = 0; d < 7; d++) day(d)],
        [true, true, true, true, true, false, false],
      );
      expect(chip('routine_preset_평일'), isTrue);
      // 요일 칩은 주 시작 요일부터
      final first = t
          .getRect(find.byKey(ValueKey('routine_day_${h.st.weekStartDay}')))
          .left;
      for (var d = 0; d < 7; d++) {
        expect(
          t.getRect(find.byKey(ValueKey('routine_day_$d'))).left,
          greaterThanOrEqualTo(first),
        );
      }
      final sat = find.byKey(const ValueKey('routine_day_5'));
      await t.ensureVisible(sat);
      await AppHarness.settle(t);
      await t.tap(sat);
      await AppHarness.settle(t);
      expect(chip('routine_preset_평일'), isFalse);
      expect(chip('routine_preset_매일'), isFalse);
      await _name(t, '평일+토 루틴');
      await _save(t);
      expect(h.st.routines.last.weekdays, {0, 1, 2, 3, 4, 5});
    });

    testWidgets('연결할 노드', (t) async {
      final h = await _open(t, '루틴');
      final node = _deep(h.st);
      await _name(t, '노드 루틴');
      await _pickNode(t, h.st, node.id);
      await _save(t);
      expect(h.st.routines.last.nodeId, node.id);
    });
  });
}
