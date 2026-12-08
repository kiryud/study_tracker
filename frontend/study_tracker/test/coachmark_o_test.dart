// issues_1208 O-9: ∞ 보기 처음 사용 안내(코치마크)와 ? 도움말
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';
import 'package:study_tracker/ui/widget/common/coachmark.dart';
import 'package:study_tracker/ui/widget/common/help_texts.dart';

import 'helpers/app_harness.dart';

final _overlay = find.byKey(const ValueKey('coach_overlay'));
final _next = find.byKey(const ValueKey('coach_next'));

Future<AppHarness> _launch(
  WidgetTester t, {
  Size size = const Size(390, 844),
  bool empty = false,
}) async {
  CoachmarkAutoStart.enabled = true;
  addTearDown(() => CoachmarkAutoStart.enabled = false);
  return AppHarness.launch(
    t,
    size: size,
    overrides: [
      ...AppHarness.offlineServer,
      if (empty)
        appSeedLoaderProvider.overrideWithValue(
          () async => <String, dynamic>{},
        ),
    ],
  );
}

Future<void> _openInfinite(AppHarness h) async {
  h.n.navigateTo(mainTab: .planner, plannerSub: .calendar);
  h.n.setCalendarViewMode(.infinite);
  await AppHarness.settle(h.t);
}

String _title(WidgetTester t) =>
    t.widget<Text>(find.byKey(const ValueKey('coach_title'))).data!;

/// 안내를 끝까지 넘기며 보인 단계 제목과 설명 상자 자리를 모은다
Future<List<(String, Rect)>> _walk(WidgetTester t) async {
  final seen = <(String, Rect)>[];
  for (var i = 0; i < 20 && _overlay.evaluate().isNotEmpty; i++) {
    final tip = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('coach_tip_'),
    );
    seen.add((_title(t), t.getRect(tip)));
    await t.tap(_next);
    await AppHarness.settle(t);
  }
  return seen;
}

void main() {
  testWidgets('처음 들어오면 안내, 끝까지 보면 다시 안 뜸(저장), ? → 다시 보기로 다시 뜸', (t) async {
    final h = await _launch(t);
    await _openInfinite(h);
    expect(_overlay, findsOneWidget);
    expect(_title(t), infiniteTourSteps.first.title);
    final shown = await _walk(t);
    expect(_overlay, findsNothing);
    // 있는 대상은 목록 순서대로 모두
    final titles = [for (final s in infiniteTourSteps) s.title];
    expect(shown.length, greaterThanOrEqualTo(titles.length - 1));
    var last = -1;
    for (final (title, _) in shown) {
      final i = titles.indexOf(title);
      expect(i, greaterThan(last), reason: title);
      last = i;
    }
    expect(h.st.seenCoachmarks, contains(infiniteTourId));

    // 다른 칸에 갔다 와도 다시 안 뜸
    h.n.selectMainTab(.dash);
    await AppHarness.settle(t);
    await _openInfinite(h);
    expect(_overlay, findsNothing);

    // ? 도움말: 같은 목록 + 다시 보기
    await t.tap(find.byTooltip('도움말'));
    await AppHarness.settle(t);
    for (final s in infiniteTourSteps) {
      expect(find.textContaining(s.text), findsOneWidget, reason: s.title);
    }
    await t.tap(find.byKey(const ValueKey('coach_replay')));
    await AppHarness.settle(t);
    expect(_overlay, findsOneWidget);
    expect(_title(t), infiniteTourSteps.first.title);
    await h.dispose();
  });

  testWidgets('건너뛰면 저장되고 다시 열어도 안 뜸, 데이터 초기화하면 다시 뜸', (t) async {
    final h = await _launch(t);
    await _openInfinite(h);
    expect(_overlay, findsOneWidget);
    await t.tap(find.byKey(const ValueKey('coach_skip')));
    await AppHarness.settle(t);
    expect(_overlay, findsNothing);
    expect(h.st.seenCoachmarks, [infiniteTourId]);

    final h2 = await h.relaunch();
    await _openInfinite(h2);
    expect(_overlay, findsNothing);

    await h2.n.resetAppData();
    await AppHarness.settle(t);
    expect(h2.st.seenCoachmarks, isEmpty);
    await _openInfinite(h2);
    expect(_overlay, findsOneWidget);
    await h2.dispose();
  });

  testWidgets('미리보기(나에게 맞추기 둘러보기) 안에서는 안 뜸', (t) async {
    final h = await _launch(t);
    appRouter.go(AppPage.onboarding.path);
    await AppHarness.settle(t);
    expect(find.text('플래너'), findsWidgets);
    expect(_overlay, findsNothing);
    expect(h.st.seenCoachmarks, isEmpty);
    await h.dispose();
  });

  testWidgets('데이터가 없어도: 없는 대상은 건너뛰고 오류 없음', (t) async {
    final h = await _launch(t, empty: true);
    await _openInfinite(h);
    final shown = await _walk(t);
    expect(shown, isNotEmpty);
    expect(t.takeException(), isNull);
    expect(h.st.seenCoachmarks, contains(infiniteTourId));
    await h.dispose();
  });

  for (final size in const [
    Size(320, 640),
    Size(600, 900),
    Size(840, 1000),
    Size(1280, 800),
    Size(844, 390),
  ]) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets('${size.width.toInt()}×${size.height.toInt()} 배율 $scale: '
          '설명 상자는 늘 화면 안', (t) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await _launch(t, size: size);
        await _openInfinite(h);
        final shown = await _walk(t);
        expect(shown, isNotEmpty);
        final screen = Offset.zero & size;
        for (final (title, r) in shown) {
          expect(
            screen.contains(r.topLeft) &&
                screen.contains(r.bottomRight - const Offset(0.01, 0.01)),
            isTrue,
            reason: '$title $r',
          );
        }
        expect(t.takeException(), isNull);
        await h.dispose();
      });
    }
  }
}
