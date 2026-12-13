// 기능: 대시보드 위젯: 투두·내 영역·분석 위젯, 기간·비교, 빈 상태
// 근거: 근거 못 찾음
// 옮기기 전: test/dashboard_widgets_s_test.dart
//
// 옮기기 전 머리말:
// issues_1208 S: 대시보드 위젯 카탈로그(투두·내 영역·분석 위젯, 기간·비교,
// 빈 상태 안내)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/widget/common/app_select.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';
import 'package:study_tracker/models/app_stats.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/plan_progress.dart';
import 'package:study_tracker/models/reminder_today.dart';
import 'package:study_tracker/ui/pages/dashboard/dashboard_more_widgets.dart';
import 'package:study_tracker/ui/pages/dashboard/dashboard_page.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

Finder _card(String id) => find.byKey(ValueKey('dash_card_$id'));

Future<AppHarness> _dash(
  WidgetTester t,
  List<String> ids, {
  Size size = const Size(390, 844),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.setDashboardWidgets(ids);
  h.n.selectMainTab(.dash);
  await AppHarness.settle(t);
  return h;
}

/// 가로로 스크롤되는 분류 칩 누르기
Future<void> _chip(WidgetTester t, String label) async {
  final f = find.widgetWithText(ChoiceChip, label);
  await t.ensureVisible(f);
  await AppHarness.settle(t);
  await t.tap(f);
  await AppHarness.settle(t);
}

String _text(WidgetTester t, String key) =>
    t.widget<Text>(find.byKey(ValueKey(key))).data!;

void main() {
  tearDown(resetTestClock);

  testWidgets('설정의 배치되지 않은 위젯에 새 위젯이 분류대로 나오고 넣으면 배치된다', (t) async {
    final h = await _dash(t, const ['study']);
    appRouter.push(AppPage.dashboardSettings.path);
    await AppHarness.settle(t);
    // 분류 칩마다 그 분류의 새 위젯이 보인다
    for (final (chip, ids) in const [
      ('리마인더', ['todo']),
      ('플래너', ['areas']),
    ]) {
      await _chip(t, chip);
      for (final id in ids) {
        expect(
          find.text(dashboardWidgetCatalog[id]!.name),
          findsOneWidget,
          reason: id,
        );
      }
    }
    // 분석 분류에 분석 위젯과 '일주일 기록'(S-1)
    await _chip(t, '분석');
    for (final id in const ['week', 'a_time', 'a_plan', 'a_area', 'stat']) {
      expect(find.text(dashboardWidgetCatalog[id]!.name), findsOneWidget);
    }
    expect(find.text('오늘의 투두'), findsNothing);
    final row = find.ancestor(
      of: find.text('공부 시간'),
      matching: find.byType(Row),
    );
    await t.tap(find.descendant(of: row.first, matching: find.byTooltip('넣기')));
    await AppHarness.settle(t);
    expect(h.st.dashboardWidgets, ['study', 'a_time']);
    await h.dispose();
  });

  testWidgets('일주일 기록은 분석 소속, 누르면 분석으로', (t) async {
    final h = await _dash(t, const ['week']);
    expect(dashboardWidgetCatalog['week']!.pageKey, MainNavTab.analysis);
    await t.tap(find.text('일주일 기록'));
    await AppHarness.settle(t);
    expect(h.st.mainTab, MainNavTab.analysis);
    await h.dispose();
  });

  testWidgets('오늘의 투두: 오늘 할 투두를 보이고 위젯 안에서 체크, 누르면 리마인더 투두', (t) async {
    final h = await _dash(t, const ['todo']);
    final list = h.st.todayTodos;
    expect(list, isNotEmpty, reason: '예시 데이터에 기한 없는 투두가 있다');
    final first = list.first;
    expect(find.byKey(ValueKey('dash_todo_${first.id}')), findsOneWidget);
    await t.tap(
      find.descendant(
        of: find.byKey(ValueKey('dash_todo_${first.id}')),
        matching: find.byType(Checkbox),
      ),
    );
    await AppHarness.settle(t);
    expect(h.st.todos.firstWhere((x) => x.id == first.id).done, isTrue);
    // 기한 없는 투두는 하면 목록에서 빠진다
    if (h.st.todoPlanOf(first.id) == null) {
      expect(find.byKey(ValueKey('dash_todo_${first.id}')), findsNothing);
    }
    await t.tap(find.text('오늘의 투두'));
    await AppHarness.settle(t);
    expect(h.st.mainTab, MainNavTab.reminder);
    expect(h.st.reminderBranch, ReminderBranch.todo);
    await h.dispose();
  });

  testWidgets('오늘의 투두: 기한이 오늘에 걸친 것은 한 뒤에도 남고, 미래 기한은 안 보임', (t) async {
    final h = await _dash(t, const ['todo']);
    final lane = h.st.lanes.firstWhere((l) => h.st.isPickableNode(l.id));
    h.n.addTodoEntry('오늘 기한');
    final today = h.st.todos.last.id;
    h.n.setTodoPlan(
      today,
      title: '오늘 기한',
      startDay: h.st.todayIndex,
      endDay: h.st.todayIndex,
      laneId: lane.id,
    );
    h.n.addTodoEntry('다음 주 기한');
    final later = h.st.todos.last.id;
    h.n.setTodoPlan(
      later,
      title: '다음 주 기한',
      startDay: h.st.todayIndex + 7,
      endDay: h.st.todayIndex + 8,
      laneId: lane.id,
    );
    await AppHarness.settle(t);
    expect(h.st.todayTodos.first.id, today, reason: '기한 있는 것이 먼저');
    expect(find.byKey(ValueKey('dash_todo_$today')), findsOneWidget);
    expect(find.byKey(ValueKey('dash_todo_$later')), findsNothing);
    h.n.toggleTodo(today, true);
    await AppHarness.settle(t);
    expect(find.byKey(ValueKey('dash_todo_$today')), findsOneWidget);
    await h.dispose();
  });

  testWidgets('내 영역: 만료 안 된 영역마다 이번 주 시간·오늘 계획 수', (t) async {
    final h = await _dash(t, const ['areas']);
    final st = h.st;
    final areas = st
        .areaRootsAt(st.todayIndex)
        .where((r) => !r.isExpired)
        .toList();
    expect(areas, isNotEmpty);
    final week = dashSpan(st, 'week', 0);
    final byArea = <String?, double>{};
    for (final d in minutesByDayAndArea(st, week.s, st.todayIndex).values) {
      for (final e in d.entries) {
        byArea[e.key] = (byArea[e.key] ?? 0) + e.value;
      }
    }
    final a = areas.first;
    final plans = st.bars
        .where(
          (b) =>
              b.startDay <= st.todayIndex &&
              b.endDay >= st.todayIndex &&
              st.shownOn(b.laneId, st.todayIndex) &&
              st.tree.rootOf(b.laneId)?.id == a.id,
        )
        .length;
    expect(
      _text(t, 'dash_area_stat_${a.id}'),
      '오늘 계획 $plans · 이번 주 '
      '${StudyDateUtils.formatDurationMinutes((byArea[a.id] ?? 0).round())}',
    );
    await h.dispose();
  });

  testWidgets('내 영역: 줄을 누르면 영역 관리의 그 영역 그래프', (t) async {
    final h = await _dash(t, const ['areas']);
    final areas = h.st
        .areaRootsAt(h.st.todayIndex)
        .where((r) => !r.isExpired)
        .toList();
    final target = areas.last;
    // 위젯 높이를 넘는 줄은 목록 안에서 스크롤해 닿는다
    await t.ensureVisible(find.byKey(ValueKey('dash_area_${target.id}')));
    await AppHarness.settle(t);
    await t.tap(find.byKey(ValueKey('dash_area_${target.id}')));
    await AppHarness.settle(t);
    expect(h.st.mainTab, MainNavTab.planner);
    expect(h.st.plannerSubTab, PlannerSubTab.areas);
    expect(h.st.goalGraphAreaId, target.id);
    expect(h.st.plannerRequest, isNull, reason: '받은 요청은 비운다');
    expect(
      t.widget<Text>(find.byKey(const ValueKey('goal_crumb_root'))).data,
      target.name,
    );
    await h.dispose();
  });

  testWidgets('내 영역: [영역 추가]는 구조 편집의 새 영역 칸을 열고 바로 적는다', (t) async {
    final h = await _dash(t, const ['areas']);
    await t.tap(find.byKey(const ValueKey('dash_area_add')));
    await AppHarness.settle(t);
    expect(h.st.plannerSubTab, PlannerSubTab.areas);
    expect(find.byKey(const ValueKey('tree_list')), findsOneWidget);
    final field = find.descendant(
      of: find.byKey(const ValueKey('tree_list')),
      matching: find.byType(TextField),
    );
    expect(field, findsOneWidget);
    expect(
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<TextField>(),
      isNotNull,
    );
    final before = h.st.tree.roots.length;
    await t.enterText(field, '새 영역 S');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await AppHarness.settle(t);
    expect(h.st.tree.roots.length, before + 1);
    await h.dispose();
  });

  testWidgets('내 영역: [계획 추가]는 노드 고르기를 열고, 고르면 그 노드로 계획 입력', (t) async {
    final h = await _dash(t, const ['areas']);
    await t.tap(find.byKey(const ValueKey('dash_plan_add')));
    await AppHarness.settle(t);
    expect(find.text('계획을 세울 노드'), findsOneWidget);
    // 고른 뒤의 흐름: 요청이 플래너 계획 입력을 그 노드로 연다
    Navigator.of(t.element(find.text('계획을 세울 노드'))).pop();
    await AppHarness.settle(t);
    final lane = h.st.lanes.firstWhere((l) => h.st.isPickableNode(l.id));
    expect(h.n.requestPlanner(PlanInputRequest(lane.id)), isNull);
    await AppHarness.settle(t);
    expect(h.st.mainTab, MainNavTab.planner);
    expect(h.st.plannerRequest, isNull);
    expect(find.text('계획 입력'), findsOneWidget);
    final dropdown = t.widget<AppSelect<String?>>(
      find.byKey(const ValueKey('plan_lane')),
    );
    expect(dropdown.value, lane.id);
    await h.dispose();
  });

  testWidgets('분석 위젯: 분석과 같은 계산, 기간을 바꾸면 따라 바뀐다', (t) async {
    final h = await _dash(t, const ['a_time', 'a_plan', 'a_area']);
    final st = h.st;
    final week = dashSpan(st, 'week', 0);
    final mins = totalMinutes(st, week.s, st.todayIndex).round();
    if (mins > 0) {
      expect(
        _text(t, 'dash_a_time_value'),
        StudyDateUtils.formatDurationMinutes(mins),
      );
    }
    final checks = planCheckCounts(st, week.s, week.e);
    if (checks.planned > 0) {
      expect(
        _text(t, 'dash_a_plan_value'),
        '${percentOf(checks.done, checks.planned)}%',
      );
    }
    h.n.setDashboardWidgetPeriod('a_time', 'month');
    await AppHarness.settle(t);
    final month = dashSpan(h.st, 'month', 0);
    expect(month.label, '이번 달');
    final mm = totalMinutes(h.st, month.s, h.st.todayIndex).round();
    if (mm > 0) {
      expect(
        _text(t, 'dash_a_time_value'),
        StudyDateUtils.formatDurationMinutes(mm),
      );
    }
    await h.dispose();
  });

  testWidgets('비교 대상: 지난 기간 대비를 고르면 차이 줄이 나온다', (t) async {
    final h = await _dash(t, const ['a_time', 'stat', 'week']);
    expect(find.byKey(const ValueKey('dash_a_time_compare')), findsNothing);
    for (final id in const ['a_time', 'stat', 'week']) {
      h.n.setDashboardWidgetCompare(id, DashCompare.previous);
    }
    await AppHarness.settle(t);
    final st = h.st;
    final now = dashSpan(st, 'week', 0), prev = dashSpan(st, 'week', -1);
    final line = compareLine(
      prev,
      signedDuration(dashSpanMinutes(st, now) - dashSpanMinutes(st, prev)),
    );
    if (dashSpanMinutes(st, now) > 0) {
      expect(_text(t, 'dash_a_time_compare'), line);
    }
    expect(_text(t, 'dash_week_bottom'), line);
    expect(_text(t, 'dash_stat_compare'), startsWith('2주 전보다 '));
    await h.dispose();
  });

  testWidgets('설정에서 기간·비교 칩을 고른다', (t) async {
    final h = await _dash(t, const ['a_time']);
    appRouter.push(AppPage.dashboardSettings.path);
    await AppHarness.settle(t);
    await t.tap(find.byKey(const ValueKey('dash_period_a_time_7d')));
    await t.tap(find.byKey(const ValueKey('dash_compare_a_time_previous')));
    await AppHarness.settle(t);
    expect(h.st.dashboardPeriods['a_time'], '7d');
    expect(h.st.dashboardCompare['a_time'], 'previous');
    await h.dispose();
  });

  testWidgets('빈 상태: 한 줄 안내만, 위젯을 누르면 그 화면으로', (t) async {
    final h = await AppHarness.launch(
      t,
      overrides: [
        ...AppHarness.offlineServer,
        appSeedLoaderProvider.overrideWithValue(
          () async => <String, dynamic>{},
        ),
      ],
    );
    h.n.setDashboardWidgets(const ['todo', 'a_time', 'a_plan', 'a_area']);
    h.n.selectMainTab(.dash);
    await AppHarness.settle(t);
    expect(find.text('오늘 할 투두가 없어요'), findsOneWidget);
    expect(find.text('이번 주 공부 기록이 없어요'), findsOneWidget);
    expect(find.text('이번 주 확인할 계획이 없어요'), findsOneWidget);
    expect(find.text('이번 주 영역별 기록이 없어요'), findsOneWidget);
    // 이동 버튼은 따로 없고 위젯을 누르면 그 화면으로 간다
    for (final id in const ['todo', 'a_time', 'a_plan', 'a_area']) {
      expect(
        find.descendant(of: _card(id), matching: find.byType(TextButton)),
        findsNothing,
        reason: id,
      );
    }
    await t.tap(find.text('오늘 할 투두가 없어요'));
    await AppHarness.settle(t);
    expect(h.st.mainTab, MainNavTab.reminder);
    expect(h.st.reminderBranch, ReminderBranch.todo);
    await h.dispose();
  });
}
