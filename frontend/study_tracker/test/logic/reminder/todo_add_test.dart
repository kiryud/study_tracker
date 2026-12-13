// 기능: 리마인더 추가: 투두
// 근거: 근거 못 찾음
// 옮기기 전: test/reminder_input_u_test.dart
//
// 옮기기 전 머리말:
// issues_1208 U: 리마인더 추가 화면(투두·루틴·복습)과 입력 화면 공통 틀
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/app_clock.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/node_tree.dart';
import 'package:study_tracker/models/plan_progress.dart';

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

  group('투두', () {
    testWidgets('이름만이면 기한 없는 투두, 노드는 고르면 저장', (t) async {
      final h = await _open(t, '투두');
      final node = _deep(h.st);
      await _name(t, '노드만 투두');
      await _pickNode(t, h.st, node.id);
      expect(find.text(h.st.nodePath(node.id)), findsOneWidget);
      await _save(t);
      final todo = h.st.todos.last;
      expect(todo.title, '노드만 투두');
      expect(todo.nodeId, node.id);
      expect(h.st.todoPlanOf(todo.id), isNull);
    });

    testWidgets('기한을 넣으면 노드가 있어야 저장, 저장하면 바로 플래너 계획(일시)', (t) async {
      final h = await _open(t, '투두');
      await _name(t, '기한 투두');
      await t.tap(find.byKey(const ValueKey('todo_deadline')));
      await AppHarness.settle(t);
      // 일시 고르기 창: 그대로 확인(오늘 하루 끝)
      await t.tap(find.text('확인').last);
      await AppHarness.settle(t);
      expect(
        find.byKey(const ValueKey('reminder_input_problem')),
        findsOneWidget,
      );
      expect(
        t
            .widget<FilledButton>(find.byKey(const ValueKey('input_save')))
            .onPressed,
        isNull,
      );
      final node = _deep(h.st);
      await _pickNode(t, h.st, node.id);
      expect(
        find.byKey(const ValueKey('reminder_input_problem')),
        findsNothing,
      );
      await _save(t);
      final todo = h.st.todos.last;
      final plan = h.st.todoPlanOf(todo.id)!;
      expect(plan.laneId, node.id);
      expect(plan.isTimed, isTrue);
      expect(plan.startMs, AppClock.nowMs());
      expect(plan.endMs, greaterThan(AppClock.nowMs()));
      expect(plan.kind, '투두');
    });
  });
}
