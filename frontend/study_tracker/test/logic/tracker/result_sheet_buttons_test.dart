import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/app_clock.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/models/app_state.dart';

import '../../flutter_test_config.dart';

extension on AppStateNotifier {}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<(AppStateNotifier, AppState Function())> _launch(
  WidgetTester t, {
  Size size = const Size(390, 844),
  FakeViewPadding padding = FakeViewPadding.zero,
  TrackerSubTab sub = TrackerSubTab.pomo,
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.view.padding = padding;
  t.view.viewPadding = padding;
  addTearDown(t.view.reset);
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  await _settle(t);
  final c = ProviderScope.containerOf(t.element(find.byType(StudyTrackerApp)));
  final n = c.read(appStateProvider.notifier);
  n.selectMainTab(.tracker);
  n.setTrackerSubTab(sub);
  n.setPomoView(.dial);
  await _settle(t);
  return (n, () => c.read(appStateProvider));
}

Future<void> _teardown(WidgetTester t) async {
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

Rect _rect(WidgetTester t, Key key) => t.getRect(find.byKey(key));

void main() {
  group('결과 창: 버튼이 보이고 overflow 없음', () {
    for (final size in const [
      Size(780, 360),
      Size(844, 390),
      Size(390, 844),
      Size(320, 640),
    ]) {
      final name = '${size.width.toInt()}x${size.height.toInt()}';
      void expectButtonsVisible(WidgetTester t) {
        final screen = Offset.zero & size;
        for (final label in ['등록 없이 넘기기', '플래너에 등록']) {
          final r = t.getRect(find.text(label));
          expect(screen.contains(r.center), isTrue, reason: label);
          // 버튼 위에 다른 것이 덮이지 않음
          expect(
            t
                .hitTestOnBinding(r.center)
                .path
                .any((e) => e.target == t.renderObject(find.text(label))),
            isTrue,
            reason: '$label 눌림',
          );
        }
      }

      for (final full in [false, true]) {
        testWidgets('$name: 시험 과목 6개${full ? '(모두 끝까지 씀)' : '(바로 멈춤)'}', (
          t,
        ) async {
          final (n, st) = await _launch(t, size: size, sub: TrackerSubTab.exam);
          final tpl = st().examTemplates.firstWhere(
            (x) => x.testOnlyItems.length >= 6,
          );
          n.startExam(tpl);
          if (full) {
            // 시험 시간이 다 지남: 과목마다 쓴 시간이 다 채워진 결과 창
            final total = tpl.items.fold<int>(0, (a, i) => a + i.durationMs);
            final end = AppClock.nowMs() + total;
            AppClock.nowMs = () => end;
            addTearDown(() => resetTestClock());
            n.refreshClock();
          } else {
            n.stopEntireExam();
          }
          await _settle(t);
          expect(
            find.byKey(const ValueKey('stop_result_dialog')),
            findsOneWidget,
          );
          expectButtonsVisible(t);
          expect(t.takeException(), isNull);
          await _teardown(t);
        });
      }

      testWidgets('$name: 스톱워치 구간 50개', (t) async {
        final (n, _) = await _launch(
          t,
          size: size,
          sub: TrackerSubTab.stopwatch,
        );
        n.startOrTogglePauseTimer();
        for (var i = 0; i < 50; i++) {
          n.recordStopwatchLap();
        }
        n.stopActiveTimer();
        await _settle(t);
        expectButtonsVisible(t);
        // 끝까지 스크롤해도 버튼 자리 그대로
        final before = _rect(t, const ValueKey('stop_result_buttons'));
        await t.drag(
          find.byKey(const ValueKey('stop_result_scroll')),
          const Offset(0, -5000),
        );
        await _settle(t);
        expect(_rect(t, const ValueKey('stop_result_buttons')), before);
        expectButtonsVisible(t);
        expect(t.takeException(), isNull);
        await _teardown(t);
      });
    }
  });
}
