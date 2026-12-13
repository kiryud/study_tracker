// 기능: 나에게 맞추기: 단계, 기본값, 미리보기, 둘러보기
// 근거: 근거 못 찾음
// 옮기기 전: test/onboarding_o_test.dart
//
// 옮기기 전 머리말:
// issues_1208 O: 나에게 맞추기(예시 노드 자동 주입 없음, 기본값 미리 채움,
// 단계별 미리보기, 첫 영역 하위 노드, 앱 둘러보기 페이지)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/utils/app_clock.dart';
import 'package:study_tracker/ui/pages/auth/onboarding_page.dart';
import 'package:study_tracker/ui/widget/common/help_texts.dart';
import 'package:study_tracker/ui/widget/common/motivation_band.dart';
import 'package:study_tracker/ui/widget/common/preview_frame.dart';

import '../../helpers/app_harness.dart';

final _next = find.byKey(const ValueKey('onb_next'));

Future<AppHarness> _open(WidgetTester t, {Size? size}) async {
  final h = await AppHarness.launch(t, size: size ?? const Size(390, 844));
  appRouter.go(AppPage.onboarding.path);
  await AppHarness.settle(t);
  return h;
}

/// [title] 단계가 보일 때까지 다음
Future<void> _goTo(WidgetTester t, String title) async {
  String now() => t.widget<Text>(find.byKey(const ValueKey('onb_title'))).data!;
  for (var i = 0; i < 20 && now() != title; i++) {
    await t.tap(_next);
    await AppHarness.settle(t);
  }
  expect(now(), title);
}

Future<void> _type(WidgetTester t, String key, String text) async {
  final f = _textField(key);
  await t.ensureVisible(f);
  await AppHarness.settle(t);
  await t.enterText(f, text);
  await AppHarness.settle(t);
}

Future<void> _finish(WidgetTester t) async {
  await _goTo(t, '공부하는 이유');
  await t.tap(_next);
  await AppHarness.settle(t);
}

String _field(WidgetTester t, String key) =>
    t.widget<TextField>(_textField(key)).controller!.text;

Finder _textField(String key) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.byType(TextField),
  matchRoot: true,
);

void main() {
  testWidgets('O-1·O-6: 첫 영역과 적은 하위 노드만 만들고 자동 노드·줄은 없다', (t) async {
    final h = await _open(t);
    final nodesBefore = h.st.nodes.length;
    final lanesBefore = h.st.lanes.length;
    await _goTo(t, '첫 영역 만들기');
    await _type(t, 'onb_area_name', '건강');
    for (final k in ['줄넘기', '물 마시기']) {
      await _type(t, 'onb_kid_input', k);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await AppHarness.settle(t);
    }
    // 미리보기에 바로 보인다
    final preview = find.byKey(const ValueKey('onb_preview'));
    for (final name in ['건강', '줄넘기', '물 마시기']) {
      expect(
        find.descendant(of: preview, matching: find.text(name)),
        findsOneWidget,
      );
    }
    await _finish(t);

    final tree = h.st.tree;
    final root = tree.roots.singleWhere((r) => r.name == '건강');
    final kids = tree.kidsOf(root.id);
    expect([for (final k in kids) k.name], ['줄넘기', '물 마시기']);
    final now = AppClock.nowMs();
    for (final n in [root, ...kids]) {
      expect(n.createdAtMs, now, reason: n.name);
    }
    expect(h.st.nodes.length, nodesBefore + 3);
    expect(h.st.nodes.where((n) => n.name == '기본 학습'), isEmpty);
    // 줄은 사용자가 만든 하위 노드 것만(영역 자체는 줄 없음)
    expect(h.st.lanes.length, lanesBefore + 2);
    expect(h.st.lanes.where((l) => l.shortLabel.endsWith(' 기본')), isEmpty);
    await h.dispose();
  });

  testWidgets('O-1: 영역 이름을 비우면 노드를 하나도 만들지 않는다', (t) async {
    final h = await _open(t);
    final before = h.st.nodes.length;
    await _finish(t);
    expect(h.st.nodes.length, before);
    expect(h.st.hasCompletedOnboarding, isTrue);
    await h.dispose();
  });

  testWidgets('O-2: 입력 칸에 지금 기본값이 들어 있고 그대로 넘기면 그 값이 저장된다', (t) async {
    final h = await _open(t);
    final st0 = h.st;
    await _goTo(t, '포모도로');
    expect(_field(t, 'onb_focus'), '${st0.defaultFocusMin}');
    expect(_field(t, 'onb_break'), '${st0.defaultBreakMin}');
    expect(find.text('분'), findsNWidgets(2));
    await _goTo(t, '복습 간격');
    expect(_field(t, 'onb_rev'), st0.reviewIntervals.join(', '));
    await _goTo(t, '공부하는 이유');
    final lines = st0.motivationQuote.split('\n');
    for (var i = 0; i < 3; i++) {
      expect(_field(t, 'onb_band_$i'), i < lines.length ? lines[i] : '');
    }
    await t.tap(_next);
    await AppHarness.settle(t);
    expect(h.st.defaultFocusMin, st0.defaultFocusMin);
    expect(h.st.defaultBreakMin, st0.defaultBreakMin);
    expect(h.st.reviewIntervals, st0.reviewIntervals);
    expect(h.st.motivationQuote, st0.motivationQuote);
    expect(h.st.weekStartDay, st0.weekStartDay);
    expect(h.st.dayStartTime, st0.dayStartTime);
    await h.dispose();
  });

  testWidgets('O-3: 이유는 세 칸, 1줄은 강조·2·3줄은 연하게, 미리보기 띠에 바로 반영', (t) async {
    final h = await _open(t);
    await _goTo(t, '공부하는 이유');
    for (var i = 0; i < 3; i++) {
      expect(find.byKey(ValueKey('onb_band_$i')), findsOneWidget);
    }
    final ctx = t.element(find.byKey(const ValueKey('onb_band_0')));
    TextStyle? styleOf(int i) =>
        t.widget<TextField>(find.byKey(ValueKey('onb_band_$i'))).style;
    expect(styleOf(0), motivationLineStyle(ctx, 0));
    expect(styleOf(1), motivationLineStyle(ctx, 1));
    expect(styleOf(2), motivationLineStyle(ctx, 2));
    expect(styleOf(0)!.color!.a, greaterThan(styleOf(1)!.color!.a));
    await _type(t, 'onb_band_0', '첫 줄');
    await _type(t, 'onb_band_1', '');
    await _type(t, 'onb_band_2', '셋째 줄');
    expect(
      t.widget<MotivationBand>(find.byType(MotivationBand)).quote,
      '첫 줄\n셋째 줄',
    );
    await t.tap(_next);
    await AppHarness.settle(t);
    expect(h.st.motivationQuote, '첫 줄\n셋째 줄');
    await h.dispose();
  });

  testWidgets('O-7: 미리보기는 누를 수 없고 값을 바꾸면 바로 바뀐다', (t) async {
    final h = await _open(t);
    await _goTo(t, '포모도로');
    final preview = find.byKey(const ValueKey('onb_preview'));
    final ignoring = t
        .widgetList<IgnorePointer>(
          find.descendant(of: preview, matching: find.byType(IgnorePointer)),
        )
        .any((w) => w.ignoring);
    expect(ignoring, isTrue);
    await _type(t, 'onb_focus', '50');
    await _type(t, 'onb_break', '10');
    // 한 사이클 막대: 집중:휴식 = 50:10(issues_1208b AH)
    final fw = t.getSize(find.byKey(const ValueKey('cycle_focus'))).width;
    final bw = t.getSize(find.byKey(const ValueKey('cycle_break'))).width;
    expect(fw / bw, closeTo(5, 0.1));
    expect(find.text(onboardingStepHelp['pomo']!), findsOneWidget);
    await t.tap(_next);
    await AppHarness.settle(t);
    await _finish(t);
    expect(h.st.defaultFocusMin, 50);
    expect(h.st.defaultBreakMin, 10);
    await h.dispose();
  });

  testWidgets('O-7: 주 시작 요일을 바꾸면 미리보기 주 달력 첫 칸이 바뀐다', (t) async {
    final h = await _open(t);
    await _goTo(t, '한 주와 하루의 경계');
    final preview = find.byKey(const ValueKey('onb_preview'));
    Offset at(String w) =>
        t.getTopLeft(find.descendant(of: preview, matching: find.text(w)));
    expect(at('월').dx, lessThan(at('일').dx));
    await t.tap(find.text('월요일').last);
    await AppHarness.settle(t);
    await t.tap(find.text('일요일').last);
    await AppHarness.settle(t);
    expect(at('일').dx, lessThan(at('월').dx));
    await h.dispose();
  });

  testWidgets('O-7: 측정 방식 탭을 누르면 설명이 바뀐다', (t) async {
    final h = await _open(t);
    await _goTo(t, '측정 방식');
    String help() =>
        t.widget<Text>(find.byKey(const ValueKey('onb_measure_help'))).data!;
    expect(help(), measurePomoHelp);
    await t.tap(find.text('스톱워치'));
    await AppHarness.settle(t);
    expect(help(), measureStopwatchHelp);
    await t.tap(find.text('시험'));
    await AppHarness.settle(t);
    expect(help(), measureExamHelp);
    // 고르는 값이 없는 단계라 '지금 정하는 것' 상자는 없다(issues_1208b AZ-8)
    expect(find.byKey(const ValueKey('onb_purpose')), findsNothing);
    expect(find.text('지금 정하는 것'), findsNothing);
    await h.dispose();
  });

  testWidgets('O-8: 둘러보기는 목록 순서대로, 점 표시, 건너뛰기는 마지막 페이지로', (t) async {
    final h = await _open(t);
    String name() =>
        t.widget<Text>(find.byKey(const ValueKey('onb_tour_name'))).data!;
    for (var i = 0; i < onboardingTourPages.length; i++) {
      expect(find.byKey(ValueKey('onb_tour_dot_$i')), findsOneWidget);
    }
    expect(name(), onboardingTourPages.first.tab.label);
    expect(find.text(onboardingTourPages.first.text), findsOneWidget);
    await t.tap(_next);
    await AppHarness.settle(t);
    expect(name(), onboardingTourPages[1].tab.label);
    await t.tap(find.byKey(const ValueKey('onb_skip')));
    await AppHarness.settle(t);
    expect(name(), onboardingTourPages.last.tab.label);
    expect(find.byKey(const ValueKey('onb_skip')), findsNothing);
    // 미리보기 안에서는 실제 화면이 그려지고 처음 안내 같은 것은 뜨지 않는다
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('onb_preview')),
        matching: find.byType(PreviewScope),
      ),
      findsOneWidget,
    );
    await t.tap(_next);
    await AppHarness.settle(t);
    expect(
      t.widget<Text>(find.byKey(const ValueKey('onb_title'))).data,
      '화면 테마',
    );
    await t.tap(find.byKey(const ValueKey('onb_prev')));
    await AppHarness.settle(t);
    expect(name(), onboardingTourPages.last.tab.label);
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  for (final size in const [
    Size(320, 640),
    Size(600, 900),
    Size(840, 1000),
    Size(1280, 800),
    Size(844, 390),
  ]) {
    testWidgets('O-7: ${size.width.toInt()}×${size.height.toInt()} 모든 단계에서 '
        '버튼은 화면 안에 고정', (t) async {
      final h = await _open(t, size: size);
      for (var i = 0; i < 12; i++) {
        final r = t.getRect(_next);
        expect(r.bottom, lessThanOrEqualTo(size.height), reason: 'step $i');
        expect(t.takeException(), isNull, reason: 'step $i');
        if (find.text('대시보드로').evaluate().isNotEmpty) break;
        await t.tap(_next);
        await AppHarness.settle(t);
      }
      expect(find.text('대시보드로'), findsOneWidget);
      await h.dispose();
    });
  }
}
