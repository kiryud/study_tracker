// 감사(spec/audit_gemini_1207.md) 5단계: 데이터 정합성 재현 테스트
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/inbox.dart';
import 'package:study_tracker/models/plan_progress.dart';

import 'helpers/app_harness.dart';

void main() {
  group('중간 노드 포모도로 시간', () {
    testWidgets('구조 편집에 중간 노드 줄이 있고, 정한 값을 그 아래 대상이 물려받음', (t) async {
      final h = await AppHarness.launch(t, size: const Size(1280, 900));
      final leaf = h.st.lanes.first.id;
      final mid = h.st.tree.nodeOf(leaf)!.parentId!;
      expect(h.st.tree.nodeOf(mid)!.isRoot, isFalse, reason: '중간 노드');

      h.n.navigateTo(mainTab: .planner, plannerSub: .areas);
      await AppHarness.settle(t);
      await t.tap(find.text('구조 편집').first);
      await AppHarness.settle(t);
      // 트리는 영역만 펼쳐 열린다: 중간 노드까지 경로를 펼친다
      for (final a in h.st.tree.ancestors(mid).skip(1)) {
        if (a.id == mid) break;
        await t.tap(
          find.descendant(
            of: find.byKey(ValueKey('timer_row_${a.id}')),
            matching: find.byIcon(LucideIcons.chevronRight),
          ),
        );
        await AppHarness.settle(t);
      }
      expect(find.byKey(ValueKey('timer_row_$mid')), findsOneWidget);

      h.n.setNodeTimer(nodeId: mid, focusMin: 45, breakMin: 9);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.pomo);
      h.n.setTrackerTarget(TrackerTarget(nodeId: leaf));
      h.n.startOrTogglePauseTimer();
      expect((h.st.activeRun!.focusMin, h.st.activeRun!.breakMin), (45, 9));
      h.n.discardActiveTimer();

      h.n.resetNodeTimer(mid);
      expect(h.st.tree.nodeOf(mid)!.timer, isNull);
      await h.dispose();
    });
  });

  group('고르기 창 새 노드', () {
    testWidgets('깊은 노드에서 + 로 만들면 그 노드 바로 아래', (t) async {
      final h = await AppHarness.launch(t);
      // 가장 깊은 노드
      final deep = h.st.tree.nodes.reduce(
        (a, b) =>
            h.st.tree.ancestors(a.id).length >= h.st.tree.ancestors(b.id).length
            ? a
            : b,
      );
      final id = h.n.addNode(parentId: deep.id, name: '오답 분석');
      final made = h.st.tree.nodeOf(id)!;
      expect(made.parentId, deep.id);
      expect(
        h.st.tree.ancestors(id).length,
        h.st.tree.ancestors(deep.id).length + 1,
      );
      expect(h.st.lanes.any((l) => l.id == id), isTrue);
      expect(h.n.addNode(parentId: deep.id, name: '오답 분석'), id);
      await h.dispose();
    });
  });

  group('루틴 날짜 넘김', () {
    testWidgets('오늘 했음 표시는 다음 날 풀리고 알림함에 다시 뜸', (t) async {
      final h = await AppHarness.launch(t);
      h.n.updateGeneralPlannerSettings(pushRoutine: true);
      final r = h.st.inboxRoutines.firstWhere((r) => !r.hasQty);
      h.n.toggleRoutine(r.id, true);
      expect(h.st.inboxRoutines.any((x) => x.id == r.id), isFalse);
      h.jumpWallClock(24 * 3600 * 1000);
      await h.advance(1000);
      expect(
        h.st.inboxRoutines.any((x) => x.id == r.id),
        isTrue,
        reason: '어제 한 루틴이 오늘도 했음으로 남음',
      );
      await h.dispose();
    });
  });

  group('복습 미루기', () {
    testWidgets('어제 놓친 복습을 미루면 미룸은 한 번만 늘어남', (t) async {
      final h = await AppHarness.launch(t);
      final v = h.st.reviews.firstWhere(
        (r) => r.status == .inProgress && r.dueDay != null,
      );
      final before = v.postponements;
      // 기한 다음 날로
      h.jumpWallClock((v.dueDay! + 1 - h.st.todayIndex) * 24 * 3600 * 1000);
      await h.advance(1000);
      expect(
        h.st.reviews
            .firstWhere((r) => r.id == v.id)
            .isMissedAt(h.st.todayIndex),
        isTrue,
      );
      h.n.postponeReview(v.id);
      final after = h.st.reviews.firstWhere((r) => r.id == v.id);
      expect(after.postponements, before + 1);
      expect(after.effectivePostponementsAt(h.st.todayIndex), before + 1);
      await h.dispose();
    });
  });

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

  group('계획 진행 계산', () {
    testWidgets('계획에 이은 한 일 기록의 양(숫자, 없으면 1)이 진행에 더해짐', (t) async {
      final h = await AppHarness.launch(t);
      final bar = h.st.bars.firstWhere((b) => b.todoId == null && b.total > 0);
      final before = h.st.doneOf(bar);
      h.n.addPlannerRecordFromInput(
        day: h.st.todayIndex,
        laneId: bar.laneId,
        barId: bar.id,
        title: '',
        isUntimedDid: true,
        amountText: '3${bar.unit}',
      );
      expect(h.st.doneOf(bar), before + 3);
      h.n.addPlannerRecordFromInput(
        day: h.st.todayIndex,
        laneId: bar.laneId,
        barId: bar.id,
        title: '',
        isUntimedDid: true,
      );
      expect(h.st.doneOf(bar), before + 4, reason: '양이 없으면 1');
      expect(
        h.st.bars.firstWhere((b) => b.id == bar.id).done,
        bar.done,
        reason: '직접 넣은 양은 그대로(계산 값은 저장 안 함)',
      );
      await h.dispose();
    });
  });

  group('새 id', () {
    testWidgets('연달아 만든 계획·기록·루틴·투두의 id가 겹치지 않음', (t) async {
      final h = await AppHarness.launch(t);
      final lane = h.st.lanes.first.id;
      final today = h.st.todayIndex;
      for (var k = 0; k < 3; k++) {
        h.n.addPlanFromInput(
          laneId: lane,
          kind: '해야 하는 것',
          title: '계획 $k',
          startDay: today,
          endDay: today,
        );
        h.n.addPlannerRecordFromInput(
          day: today,
          laneId: lane,
          title: '기록 $k',
          isUntimedDid: true,
        );
        h.n.addRoutineEntry(title: '루틴 $k', dayRule: '매일');
        h.n.addTodoEntry('투두 $k');
      }
      Set<String> ids(Iterable<String> xs) => xs.toSet();
      expect(ids(h.st.bars.map((b) => b.id)).length, h.st.bars.length);
      expect(
        ids(h.st.plannerRecords.map((b) => b.id)).length,
        h.st.plannerRecords.length,
      );
      expect(ids(h.st.routines.map((b) => b.id)).length, h.st.routines.length);
      expect(ids(h.st.todos.map((b) => b.id)).length, h.st.todos.length);
      await h.dispose();
    });
  });
  group('확인 필요 자동 생성', () {
    testWidgets('기한이 지났는데 기록이 없는 계획은 확인 필요가 되고, 기록이 있으면 안 됨', (t) async {
      final h = await AppHarness.launch(t);
      final today = h.st.todayIndex;
      final lane = h.st.lanes.first;
      h.n.addPlanFromInput(
        laneId: lane.id,
        title: '기록 없는 계획',
        kind: '해야 하는 것',
        startDay: today,
        endDay: today,
      );
      h.n.addPlanFromInput(
        laneId: lane.id,
        title: '기록 있는 계획',
        kind: '해야 하는 것',
        startDay: today,
        endDay: today,
      );
      final empty = h.st.bars.firstWhere((b) => b.title == '기록 없는 계획');
      final done = h.st.bars.firstWhere((b) => b.title == '기록 있는 계획');
      h.n.addPlannerRecordFromInput(
        day: today,
        laneId: lane.id,
        barId: done.id,
        title: '',
        isUntimedDid: true,
      );
      expect(h.st.checks.where((c) => c.planId == empty.id), isEmpty);

      h.jumpWallClock(24 * 3600 * 1000);
      await h.advance(1000);
      final made = h.st.checks.where((c) => c.planId == empty.id).toList();
      expect(made.length, 1);
      expect(
        (made.single.day, made.single.status),
        (today, PlanCheckStatus.pending),
      );
      expect(h.st.checks.where((c) => c.planId == done.id), isEmpty);

      // 처리한 뒤에도 다시 만들지 않음
      h.n.markCheckDone(made.single.id);
      h.jumpWallClock(24 * 3600 * 1000);
      await h.advance(1000);
      expect(h.st.checks.where((c) => c.planId == empty.id).length, 1);
      await h.dispose();
    });
  });
}
