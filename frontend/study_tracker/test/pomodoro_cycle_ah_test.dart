// issues_1208b AH: 나에게 맞추기 포모도로 단계의 그림은 한 사이클 가로 막대
// 두 줄(휴식 켬: 집중·휴식 비율, 휴식 끔: 합친 길이 한 칸을 집중 색으로).
// 원판은 없고, 색은 설정의 포모도로 색 쌍.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/ui/widget/common/help_texts.dart';
import 'package:study_tracker/ui/widget/common/pomodoro_cycle_bars.dart';
import 'package:study_tracker/ui/widget/common/pomodoro_pair_editor.dart';

import 'helpers/app_harness.dart';

Future<AppHarness> _pomo(WidgetTester t, Size size) async {
  final h = await AppHarness.launch(t, size: size);
  appRouter.go(AppPage.onboarding.path);
  await AppHarness.settle(t);
  String now() => t.widget<Text>(find.byKey(const ValueKey('onb_title'))).data!;
  for (var i = 0; i < 20 && now() != '포모도로'; i++) {
    await t.tap(find.byKey(const ValueKey('onb_next')));
    await AppHarness.settle(t);
  }
  expect(now(), '포모도로');
  return h;
}

Future<void> _type(WidgetTester t, String key, String text) async {
  final f = find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(TextField),
  );
  await t.ensureVisible(f);
  await AppHarness.settle(t);
  await t.enterText(f, text);
  await AppHarness.settle(t);
}

double _w(WidgetTester t, String key) =>
    t.getSize(find.byKey(ValueKey(key))).width;

Color? _color(WidgetTester t, String key) =>
    t.widget<Container>(find.byKey(ValueKey(key))).color;

void main() {
  testWidgets('원판 없음, 두 줄 막대, 입력을 바꾸면 비율이 바뀐다, 색은 색 쌍', (t) async {
    final h = await _pomo(t, const Size(390, 844));
    expect(find.byType(PomodoroPairPreview), findsNothing);
    expect(find.byType(PomodoroCycleBars), findsOneWidget);
    final f = h.st.defaultFocusMin, b = h.st.defaultBreakMin;
    expect(_w(t, 'cycle_focus') / _w(t, 'cycle_break'), closeTo(f / b, 0.05));
    expect(find.text('$f분'), findsOneWidget);
    expect(find.text('$b분'), findsOneWidget);
    expect(find.text('${f + b}분'), findsOneWidget);
    expect(_color(t, 'cycle_focus'), h.st.pomoPair.main);
    expect(_color(t, 'cycle_break'), h.st.pomoPair.sub);
    // 휴식 끔은 한 칸 전부 집중 색, 길이는 휴식 켬 줄 전체와 같다
    expect(_color(t, 'cycle_whole'), h.st.pomoPair.main);
    expect(
      _w(t, 'cycle_whole'),
      closeTo(_w(t, 'cycle_focus') + _w(t, 'cycle_break'), 0.5),
    );
    await _type(t, 'onb_focus', '45');
    await _type(t, 'onb_break', '15');
    expect(_w(t, 'cycle_focus') / _w(t, 'cycle_break'), closeTo(3, 0.05));
    expect(find.text('60분'), findsOneWidget);
    // 지금 정하는 것: 휴식 켜고 끄기 + 노드마다 따로
    final help = onboardingStepHelp['pomo']!;
    expect(help, contains('끄면 집중과 휴식을 합친 시간이 한 사이클'));
    expect(help, contains('노드마다 따로'));
    expect(find.text(help), findsOneWidget);
    // 휴식 켜기/끄기 입력은 이 단계에 없다
    expect(find.byType(Switch), findsNothing);
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('휴식 0분: 집중 한 칸만, 깨지지 않는다', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: SizedBox(
            width: 320,
            child: PomodoroCycleBars(
              focusMin: 25,
              breakMin: 0,
              main: Color(0xFF2F63D8),
              sub: Color(0xFF43A047),
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('cycle_break')), findsNothing);
    expect(_w(t, 'cycle_focus'), closeTo(_w(t, 'cycle_whole'), 0.5));
    expect(find.text('25분'), findsNWidgets(2));
    expect(t.takeException(), isNull);
  });

  for (final w in [320.0, 600.0, 840.0, 1280.0]) {
    testWidgets('$w 폭 · 글자 1.3: 넘치지 않음', (t) async {
      final h = await _pomo(t, Size(w, 800));
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      await AppHarness.settle(t);
      await _type(t, 'onb_focus', '999');
      await _type(t, 'onb_break', '1');
      expect(t.takeException(), isNull);
      t.platformDispatcher.clearTextScaleFactorTestValue();
      await h.dispose();
    });
  }
}
