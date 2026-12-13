// 기능: 설정 상단 칩: 폭 전체에 펼치고, 모자라면 한 줄 가로 스크롤
// 근거: CLAUDE.md:48
// 옮기기 전: test/settings_behavior_test.dart
//
// 옮기기 전 머리말:
// 설정·나에게 맞추기 동작 검사 (2026-12-06 사용자 지시 반영분)
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/models/app_state.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// 앱을 띄우고 [path]로 이동한 뒤 상태를 읽을 수 있는 함수를 돌려준다.
Future<AppState Function()> _launch(WidgetTester t, AppPage page) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(1280, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  await _settle(t);
  if (page != AppPage.home) {
    appRouter.go(page.path);
    await _settle(t);
  }
  final container = ProviderScope.containerOf(
    t.element(find.byType(StudyTrackerApp)),
  );
  return () => container.read(appStateProvider);
}

/// 앱을 내리고 남은 타이머를 흘려보낸다.
Future<void> _teardown(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

void main() {
  testWidgets('설정 상단 칩: 들어가면 폭 전체에 펼치고, 모자라면 한 줄 가로 스크롤', (t) async {
    for (final w in [600.0, 395.0, 320.0]) {
      await _launch(t, AppPage.settings);
      t.platformDispatcher.textScaleFactorTestValue = w == 395 ? 1.3 : 1.0;
      t.view.physicalSize = Size(w, 800);
      await _settle(t);
      final first = find.widgetWithText(ActionChip, '앱 전체');
      final last = find.widgetWithText(ActionChip, '리마인더');
      final scroll = find.ancestor(
        of: first,
        matching: find.byWidgetPredicate(
          (wd) => wd is Scrollable && wd.axisDirection == AxisDirection.right,
        ),
      );
      final extent = t.state<ScrollableState>(scroll).position.maxScrollExtent;
      expect(t.getTopLeft(first).dy, t.getTopLeft(last).dy, reason: '한 줄');
      if (extent == 0) {
        final bodyW = math.min(w, 640.0);
        final left = (w - bodyW) / 2;
        expect(t.getTopLeft(first).dx, closeTo(left + 12, 0.5), reason: 'w=$w');
        expect(
          t.getTopRight(last).dx,
          closeTo(left + bodyW - 12, 0.5),
          reason: 'w=$w',
        );
      }
      if (w == 600) expect(extent, 0, reason: '넓으면 펼침');
      if (w == 320) expect(extent, greaterThan(0), reason: '좁으면 스크롤');
      t.platformDispatcher.clearAllTestValues();
      await _teardown(t);
    }
  });
}
