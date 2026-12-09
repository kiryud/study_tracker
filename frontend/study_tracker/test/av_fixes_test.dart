// issues_1208b AV: AL 점검에서 나온 바로 고칠 것 — 대시보드 설정 왼쪽 손잡이·
// 끌어내려 빼기, 계획/기록 칸 선택 표시, 상수 색을 테마로, 4/8 하위 입력칸
// 포커스 유지.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';
import 'package:study_tracker/ui/pages/dashboard/today_study_levels.dart';

import 'flutter_test_config.dart';
import 'helpers/app_harness.dart';

Future<AppHarness> _dashSettings(WidgetTester t, List<String> ids) async {
  final h = await AppHarness.launch(t, size: const Size(390, 844));
  h.n.setDashboardWidgets(ids);
  h.n.selectMainTab(.dash);
  await AppHarness.settle(t);
  appRouter.push(AppPage.dashboardSettings.path);
  await AppHarness.settle(t);
  return h;
}

/// 손잡이를 잡고 [dy]만큼 천천히 끈 뒤 놓는다
Future<void> _dragGrip(WidgetTester t, String id, double dy) async {
  final g = await t.startGesture(
    t.getCenter(find.byKey(ValueKey('dash_grip_$id'))),
  );
  await t.pump(const Duration(milliseconds: 50));
  const steps = 20;
  for (var i = 0; i < steps; i++) {
    await g.moveBy(Offset(0, dy / steps));
    await t.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await AppHarness.settle(t);
}

void main() {
  tearDown(resetTestClock);

  group('대시보드 설정', () {
    testWidgets('기본 끌기 손잡이 없이 왼쪽 손잡이 하나, 손잡이로 순서 바꾸기', (t) async {
      final h = await _dashSettings(t, const ['study', 'check', 'move']);
      final list = t.widget<ReorderableListView>(
        find.byType(ReorderableListView),
      );
      expect(list.buildDefaultDragHandles, isFalse);
      expect(find.byIcon(Icons.drag_handle), findsNothing);
      // 손잡이는 줄 왼쪽(× 버튼과 떨어져 있음)
      final grip = t.getRect(find.byKey(const ValueKey('dash_grip_check')));
      final x = t.getRect(find.byTooltip('확인 필요 빼기').first);
      expect(grip.right, lessThan(x.left));
      // 'move'를 맨 위로
      final rowH = t.getRect(find.byKey(const ValueKey('study'))).height;
      await _dragGrip(t, 'move', -rowH * 2.2);
      expect(h.st.dashboardWidgets.first, 'move');
      expect(h.st.dashboardWidgets.toSet(), {'study', 'check', 'move'});
      expect(t.takeException(), isNull);
      await h.dispose();
    });

    testWidgets('배치된 위젯을 목록 아래(배치되지 않은 구역)로 끌어내려 놓으면 빠진다', (t) async {
      final h = await _dashSettings(t, const ['study', 'check']);
      final unplacedTitle = t.getRect(find.text('배치되지 않은 위젯'));
      final from = t.getCenter(find.byKey(const ValueKey('dash_grip_study')));
      await _dragGrip(t, 'study', unplacedTitle.bottom + 20 - from.dy);
      expect(h.st.dashboardWidgets, ['check']);
      // 빠진 위젯은 배치되지 않은 구역에 '넣기'로 다시 보인다
      expect(find.byKey(const ValueKey('dash_grip_study')), findsNothing);
      expect(t.takeException(), isNull);
      await h.dispose();
    });

    testWidgets('목록 안에서 놓으면 빠지지 않는다', (t) async {
      final h = await _dashSettings(t, const ['study', 'check']);
      final rowH = t.getRect(find.byKey(const ValueKey('study'))).height;
      await _dragGrip(t, 'study', rowH * 0.9);
      expect(h.st.dashboardWidgets.toSet(), {'study', 'check'});
      await h.dispose();
    });
  });

  testWidgets('캘린더 계획/기록 칸: 켜진 칸은 프라임 바탕 + 흰 글자, 굵기 차이 없음', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.planner);
    h.n.setCalendarViewMode(CalendarViewMode.month);
    await AppHarness.settle(t);
    final c = AppColors.light;
    for (final key in ['cal_show_plans', 'cal_show_records']) {
      final f = find.byKey(ValueKey(key));
      expect(f, findsOneWidget);
      final box = t.widget<Container>(
        find.descendant(of: f, matching: find.byType(Container)).first,
      );
      final text = t.widget<Text>(
        find.descendant(of: f, matching: find.byType(Text)),
      );
      final on = box.color == c.pri;
      expect(text.style!.fontWeight, isNull, reason: '$key 굵기 없음');
      expect(text.style!.color, on ? c.onPri : c.mute);
    }
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  test('측정 중 점·∞ 기준 점 색은 테마에 있고 다크 값이 따로 있다', () {
    expect(AppColors.light.measuring, isNot(AppColors.dark.measuring));
    expect(AppColors.light.anchorDot, isNot(AppColors.dark.anchorDot));
    final mid = AppColors.light.lerp(AppColors.dark, 0.5);
    expect(mid.measuring, isNotNull);
    expect(
      AppColors.light.copyWith(anchorDot: AppColors.dark.anchorDot).anchorDot,
      AppColors.dark.anchorDot,
    );
  });

  for (final theme in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('${theme.name}: 측정 중 점과 노란 점이 테마 색을 쓴다', (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [AppColors.light]),
          darkTheme: ThemeData(extensions: const [AppColors.dark]),
          themeMode: theme,
          home: const Scaffold(body: Center(child: MeasuringDot())),
        ),
      );
      final ctx = t.element(find.byType(MeasuringDot));
      final box = t.widget<Container>(
        find.descendant(
          of: find.byType(MeasuringDot),
          matching: find.byType(Container),
        ),
      );
      expect((box.decoration! as BoxDecoration).color, ctx.colors.measuring);
      expect(
        ctx.colors.measuring,
        theme == ThemeMode.dark
            ? AppColors.dark.measuring
            : AppColors.light.measuring,
      );
    });
  }

  testWidgets('∞ 보기 노란 점은 AppColors.anchorDot', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.planner);
    h.n.setCalendarViewMode(.infinite);
    await AppHarness.settle(t);
    final dot = find.byKey(const ValueKey('inf_anchor_dot'));
    expect(dot, findsOneWidget);
    final colors = find
        .descendant(of: dot, matching: find.byType(Container))
        .evaluate()
        .map((e) => (e.widget as Container).decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.color);
    expect(colors, contains(AppColors.light.anchorDot));
    await h.dispose();
  });

  testWidgets('나에게 맞추기 4/8: Enter로 하위를 넣은 뒤에도 입력칸 포커스 유지', (t) async {
    final h = await AppHarness.launch(
      t,
      size: const Size(390, 844),
      overrides: AppHarness.offlineServer,
    );
    appRouter.go(AppPage.onboarding.path);
    await AppHarness.settle(t);
    final next = find.byKey(const ValueKey('onb_next'));
    String now() =>
        t.widget<Text>(find.byKey(const ValueKey('onb_title'))).data!;
    for (var i = 0; i < 20 && now() != '첫 영역 만들기'; i++) {
      await t.tap(next);
      await AppHarness.settle(t);
    }
    Finder field(String key) => find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byType(EditableText),
      matchRoot: true,
    );
    await t.enterText(field('onb_area_name'), '새영역');
    await AppHarness.settle(t);
    await t.ensureVisible(find.byKey(const ValueKey('onb_kid_input')));
    await t.enterText(field('onb_kid_input'), '하나');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await AppHarness.settle(t);
    final kid = t.widget<EditableText>(field('onb_kid_input'));
    expect(kid.controller.text, isEmpty, reason: '넣은 뒤 칸은 비워짐');
    expect(kid.focusNode.hasFocus, isTrue, reason: '포커스는 그대로');
    // 바로 다음 하위를 친다
    t.testTextInput.enterText('둘');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await AppHarness.settle(t);
    expect(find.text('하나'), findsWidgets);
    expect(find.text('둘'), findsWidgets);
    expect(kid.focusNode.hasFocus, isTrue);
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
