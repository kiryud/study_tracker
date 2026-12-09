// 프라임 컬러·내비 선택 표시 통일·잘린 글자 전체 보기 검사 (2026-12-06 지시)
import 'package:flutter/gestures.dart';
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
import 'package:study_tracker/ui/widget/common/truncated_text_reveal.dart';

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
  test('프라임 컬러는 한 곳(AppColors.primaryColor)에서 라이트·다크 공통', () {
    expect(AppColors.primaryColor, const Color(0xFF50BCDF));
    expect(AppColors.light.priC, const Color(0xFFDDF2F9));
    expect(AppColors.dark.priC, const Color(0xFF163A48));
    // 글자·아이콘용은 라이트에서 조금 진한 청록, 다크는 프라임 그대로
    expect(AppColors.light.priText, const Color(0xFF249FC6));
    expect(AppColors.dark.priText, AppColors.primaryColor);
    expect(AppColors.light.pri, AppColors.primaryColor);
    expect(AppColors.dark.pri, AppColors.primaryColor);
    expect(AppColors.light.onPri, AppColors.onPrimaryColor);
    expect(AppColors.dark.onPri, AppColors.onPrimaryColor);
    expect(AppTheme.light.colorScheme.primary, AppColors.primaryColor);
    expect(AppTheme.dark.colorScheme.primary, AppColors.primaryColor);
  });

  testWidgets('하단 내비: 선택 칸은 프라임 배경 + 흰 아이콘·글자', (t) async {
    final n = await _launch(t, 400);
    for (final tab in MainNavTab.values) {
      n.selectMainTab(tab);
      await _settle(t);
      for (final other in MainNavTab.values) {
        final cell = find.descendant(
          of: find.byType(NavTabBar).last,
          matching: _cell(other.label),
        );
        expect(cell, findsOneWidget, reason: '하단 내비 ${other.label}');
      }
      _expectSelected(t, tab.label);
      for (final other in MainNavTab.values.where((x) => x != tab)) {
        _expectUnselected(t, other.label);
      }
    }
    await _teardown(t);
  });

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

  group('잘린 글자 전체 보기', () {
    const long = '아주 길어서 이 좁은 칸에는 다 들어가지 않는 과목 이름';
    var taps = 0;

    Future<void> pumpHost(WidgetTester t) async {
      taps = 0;
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => TruncatedTextReveal(child: child!),
          home: Scaffold(
            body: Column(
              children: [
                const SizedBox(height: 200),
                SizedBox(
                  width: 80,
                  child: TextButton(
                    onPressed: () => taps++,
                    child: const Text(
                      long,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                const Text('짧음', maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ),
      );
    }

    final bubble = find.byKey(const ValueKey('truncated-text-reveal'));

    testWidgets('길게 누르면 전체 글자, 떼면 잠시 뒤 닫힘', (t) async {
      await pumpHost(t);
      final g = await t.startGesture(t.getCenter(find.text(long)));
      await t.pump(const Duration(milliseconds: 600));
      // 다시 그릴 차례가 남아 있으면 그 프레임 뒤에 찾는다(한 프레임 늦음)
      await t.pump();
      expect(bubble, findsOneWidget);
      expect(t.widget<Text>(bubble).data, long);
      await g.up();
      await t.pump(const Duration(milliseconds: 100));
      expect(bubble, findsOneWidget, reason: '떼고 바로는 남아 있음');
      await t.pump(const Duration(seconds: 2));
      expect(bubble, findsNothing);
    });

    // 2026-12-10 사용자 화면(기기 미리보기 틀): 말풍선이 누른 자리에 안 뜸
    testWidgets('앱이 창 안의 틀에서 옮겨지고 줄어도 말풍선은 누른 자리 바로 위', (t) async {
      t.view.physicalSize = const Size(1000, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: 300, top: 400),
            child: Transform.scale(
              scale: 0.8,
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 390,
                height: 844,
                child: MaterialApp(
                  builder: (context, child) =>
                      TruncatedTextReveal(child: child!),
                  home: const Scaffold(
                    body: Padding(
                      padding: EdgeInsets.only(left: 150, top: 300),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: SizedBox(
                          width: 80,
                          child: Text(
                            long,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final at = t.getCenter(find.text(long));
      final g = await t.startGesture(at);
      await t.pump(const Duration(milliseconds: 600));
      await t.pump();
      expect(bubble, findsOneWidget);
      final r = t.getRect(bubble);
      expect(r.bottom, lessThanOrEqualTo(at.dy), reason: '손가락 위');
      expect(at.dy - r.bottom, lessThan(60));
      expect(r.left, lessThanOrEqualTo(at.dx));
      expect(r.right, greaterThanOrEqualTo(at.dx));
      await g.up();
      await t.pump(const Duration(seconds: 2));
    });

    testWidgets('잘리지 않은 글자는 말풍선 없음', (t) async {
      await pumpHost(t);
      final g = await t.startGesture(t.getCenter(find.text('짧음')));
      await t.pump(const Duration(milliseconds: 600));
      expect(bubble, findsNothing);
      await g.up();
      await t.pump(const Duration(seconds: 2));
    });

    testWidgets('짧게 누르면 버튼은 그대로 동작하고 말풍선 없음', (t) async {
      await pumpHost(t);
      await t.tap(find.text(long));
      await t.pump(const Duration(milliseconds: 600));
      expect(taps, 1);
      expect(bubble, findsNothing);
    });

    testWidgets('마우스를 올려 두면 전체 글자, 벗어나면 닫힘', (t) async {
      await pumpHost(t);
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(t.getCenter(find.text(long)));
      await t.pump(const Duration(milliseconds: 600));
      // 다시 그릴 차례가 남아 있으면 그 프레임 뒤에 찾는다(한 프레임 늦음)
      await t.pump();
      expect(bubble, findsOneWidget);
      await mouse.moveTo(t.getCenter(find.text('짧음')));
      await t.pump(const Duration(milliseconds: 100));
      expect(bubble, findsNothing);
      await t.pump(const Duration(milliseconds: 600));
      expect(bubble, findsNothing, reason: '잘리지 않은 글자 위');
    });
  });
}
