import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/ui/widget/common/nav_tab_bar.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<AppStateNotifier> _launch(WidgetTester t, double width) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = Size(width, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  await _settle(t);
  return ProviderScope.containerOf(
    t.element(find.byType(StudyTrackerApp)),
  ).read(appStateProvider.notifier);
}

Future<void> _teardown(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

/// [label] 탭 칸
Finder _cell(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(NavTabCell));

/// 탭 칸의 배경색·아이콘색·글자색
(Color?, Color?, Color?) _cellColors(WidgetTester t, String label) {
  final cell = _cell(label).first;
  final bg = t
      .widget<Material>(
        find.descendant(of: cell, matching: find.byType(Material)).first,
      )
      .color;
  final icon = t
      .widget<Icon>(find.descendant(of: cell, matching: find.byType(Icon)))
      .color;
  final text = t.widget<Text>(
    find.descendant(of: cell, matching: find.text(label)),
  );
  return (bg, icon, text.style?.color);
}

void _expectSelected(WidgetTester t, String label) {
  final (bg, icon, text) = _cellColors(t, label);
  expect(bg, AppColors.primaryColor, reason: '$label 선택 배경');
  expect(icon, AppColors.onPrimaryColor, reason: '$label 선택 아이콘');
  expect(text, AppColors.onPrimaryColor, reason: '$label 선택 글자');
}

void _expectUnselected(WidgetTester t, String label) {
  final (bg, icon, _) = _cellColors(t, label);
  expect(bg, Colors.transparent, reason: '$label 미선택 배경');
  expect(icon, isNot(AppColors.onPrimaryColor), reason: '$label 미선택 아이콘');
}

void _expectIcons(WidgetTester t, Map<String, IconData> icons) {
  for (final MapEntry(key: label, value: icon) in icons.entries) {
    expect(
      find.descendant(of: _cell(label), matching: find.byIcon(icon)),
      findsOneWidget,
      reason: '$label 아이콘',
    );
  }
}

void main() {
  testWidgets('미니 탭: 캡슐, 아이콘 옆 이름 한 줄, 선택 표시 통일, 제안한 아이콘', (t) async {
    final n = await _launch(t, 400);

    n.selectMainTab(.planner);
    n.setPlannerSubTab(.areas);
    await _settle(t);
    _expectIcons(t, {
      PlannerSubTab.planner.label: LucideIcons.calendarDays,
      PlannerSubTab.areas.label: LucideIcons.network,
      PlannerSubTab.templates.label: LucideIcons.calendarRange,
    });
    _expectSelected(t, PlannerSubTab.areas.label);
    _expectUnselected(t, PlannerSubTab.planner.label);
    // 캡슐 안, 아이콘이 이름 왼쪽 같은 줄, 캡슐 높이는 34
    final cell = _cell(PlannerSubTab.areas.label);
    expect(
      find.ancestor(of: cell, matching: find.byType(NavCapsuleBar)),
      findsOneWidget,
    );
    final iconC = t.getCenter(
      find.descendant(of: cell, matching: find.byType(Icon)),
    );
    final textC = t.getCenter(
      find.descendant(of: cell, matching: find.text(PlannerSubTab.areas.label)),
    );
    expect(iconC.dx, lessThan(textC.dx));
    expect((iconC.dy - textC.dy).abs(), lessThan(2));
    // 선택 칸이 캡슐을 위아래 빈틈 없이 채움
    final capsule = find.ancestor(
      of: cell,
      matching: find.byType(NavCapsuleBar),
    );
    final capsuleRect = t.getRect(
      find.descendant(of: capsule, matching: find.byType(Container)).first,
    );
    expect(t.getRect(cell).top, capsuleRect.top);
    expect(t.getRect(cell).bottom, capsuleRect.bottom);
    expect(t.getSize(cell).height, NavCapsuleBar.capsuleHeight);

    n.selectMainTab(.reminder);
    n.setReminderBranch(.review);
    await _settle(t);
    _expectIcons(t, {
      ReminderBranch.all.label: LucideIcons.list,
      ReminderBranch.routine.label: LucideIcons.repeat,
      ReminderBranch.review.label: LucideIcons.rotateCcw,
      ReminderBranch.todo.label: LucideIcons.squareCheck,
    });
    _expectSelected(t, ReminderBranch.review.label);
    _expectUnselected(t, ReminderBranch.all.label);

    n.selectMainTab(.analysis);
    n.setAnalysisSubTab(.retro);
    await _settle(t);
    _expectIcons(t, {
      AnalysisSubTab.views.label: LucideIcons.chartNoAxesColumn,
      AnalysisSubTab.graph.label: LucideIcons.share2,
      AnalysisSubTab.retro.label: LucideIcons.notebookPen,
    });
    _expectSelected(t, AnalysisSubTab.retro.label);
    _expectUnselected(t, AnalysisSubTab.views.label);

    n.selectMainTab(.tracker);
    // 트래커 위 캡슐: 포모도로 | 스톱워치 | 시험 | 기록
    n.setTrackerSubTab(.stopwatch);
    await _settle(t);
    _expectIcons(t, {
      TrackerSubTab.pomo.label: LucideIcons.clock,
      TrackerSubTab.stopwatch.label: LucideIcons.timer,
      TrackerSubTab.exam.label: LucideIcons.clipboardClock,
      TrackerSubTab.log.label: LucideIcons.history,
    });
    _expectSelected(t, TrackerSubTab.stopwatch.label);
    _expectUnselected(t, TrackerSubTab.pomo.label);
    // 포모도로 칸 아래 캡슐: 포모도로(원판) | 카운트다운
    n.setTrackerSubTab(.pomo);
    n.setPomoView(.countdown);
    await _settle(t);
    // 아래 보기 캡슐은 아이콘만: 이름은 툴팁으로 찾는다
    final viewBar = find.byType(NavCapsuleBar).last;
    expect(
      find.descendant(
        of: viewBar,
        matching: find.text(PomoView.countdown.label),
      ),
      findsNothing,
    );
    Material bgOf(String label) => t.widget<Material>(
      find
          .descendant(
            of: find.descendant(of: viewBar, matching: find.byTooltip(label)),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(bgOf(PomoView.countdown.label).color, AppColors.primaryColor);
    expect(bgOf(PomoView.dial.label).color, Colors.transparent);

    // 탭을 눌러도 바뀐다
    n.selectMainTab(.planner);
    await _settle(t);
    await t.tap(_cell(PlannerSubTab.templates.label));
    await _settle(t);
    _expectSelected(t, PlannerSubTab.templates.label);
    await _teardown(t);
  });

  testWidgets('좌측 레일·서랍: 선택 행은 프라임 배경 + 흰 글자, 알약 없음', (t) async {
    final n = await _launch(t, 1280);
    n.selectMainTab(.planner);
    await _settle(t);
    final label = find.text(MainNavTab.planner.label);
    final selectedText = t
        .widgetList<Text>(label)
        .where((w) => w.style?.color == AppColors.onPrimaryColor);
    expect(selectedText, isNotEmpty, reason: '레일의 선택 글자는 흰색');
    final rowBox = t
        .widgetList<Container>(
          find.ancestor(of: label, matching: find.byType(Container)),
        )
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .where((d) => d.color == AppColors.primaryColor);
    expect(rowBox, isNotEmpty, reason: '레일의 선택 행은 프라임 배경');
    final pill = rowBox.first.borderRadius as BorderRadius;
    expect(pill.topLeft.x, lessThan(20), reason: '알약(999) 아님');

    // 접힌 레일도 같은 표시
    n.toggleRailCollapsed();
    await _settle(t);
    final icon = find.byWidgetPredicate(
      (w) => w is Icon && w.color == AppColors.onPrimaryColor,
    );
    expect(icon, findsWidgets, reason: '접힌 레일 선택 아이콘 흰색');
    await _teardown(t);
  });
}
