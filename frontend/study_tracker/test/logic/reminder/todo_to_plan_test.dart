// 기능: 투두 기한 → 플래너 계획
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:609, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:359
// 옮기기 전: test/audit_stage5_test.dart
//
// 옮기기 전 머리말:
// 감사(spec/audit_gemini_1207.md) 5단계: 데이터 정합성 재현 테스트
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/plan_progress.dart';

import '../../helpers/app_harness.dart';

void main() {
  group('투두 ↔ 플래너 계획', () {
    testWidgets('기한 창에서 명칭·기간·노드로 계획을 만들고, 완료는 양쪽이 같음', (t) async {
      final h = await AppHarness.launch(t, size: const Size(1280, 900));
      final todo = h.st.todos.firstWhere(
        (x) => !x.done && h.st.todoPlanOf(x.id) == null,
      );
      final lane = h.st.lanes.last;
      h.n.navigateTo(mainTab: .reminder, reminderBranch: .todo);
      await AppHarness.settle(t);
      final row = find
          .ancestor(of: find.text(todo.title), matching: find.byType(Row))
          .first;
      await t.tap(find.descendant(of: row, matching: find.text('기한 정하기')));
      await AppHarness.settle(t);
      expect(find.byKey(const ValueKey('todo_plan_name')), findsOneWidget);
      expect(find.byKey(const ValueKey('todo_plan_시작')), findsOneWidget);
      expect(find.byKey(const ValueKey('todo_plan_기한')), findsOneWidget);
      expect(find.byKey(const ValueKey('todo_plan_node')), findsOneWidget);
      // 노드를 안 고르면 저장 못 함
      final save = find.byKey(const ValueKey('todo_plan_save'));
      expect(t.widget<FilledButton>(save).onPressed, isNull);
      Navigator.of(t.element(save)).pop();
      await AppHarness.settle(t);

      final today = h.st.todayIndex;
      h.n.setTodoPlan(
        todo.id,
        title: '새 명칭',
        startDay: today,
        endDay: today + 2,
        laneId: lane.id,
      );
      final plan = h.st.todoPlanOf(todo.id)!;
      expect(
        (plan.laneId, plan.startDay, plan.endDay, plan.title),
        (lane.id, today, today + 2, '새 명칭'),
      );
      expect(h.st.todos.firstWhere((x) => x.id == todo.id).title, '새 명칭');
      expect(h.st.doneOf(plan), 0);
      // 리마인더에서 체크하면 계획도 완료
      h.n.toggleTodo(todo.id, true);
      expect(h.st.doneOf(h.st.todoPlanOf(todo.id)!), 1);
      // 기한을 다시 정해도 계획은 하나
      h.n.setTodoPlan(
        todo.id,
        title: '새 명칭',
        startDay: today,
        endDay: today,
        laneId: lane.id,
      );
      expect(h.st.bars.where((b) => b.todoId == todo.id).length, 1);
      h.n.clearTodoPlan(todo.id);
      expect(h.st.todoPlanOf(todo.id), isNull);
      await h.dispose();
    });
  });
}
