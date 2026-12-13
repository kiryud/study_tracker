// 기능: 앱 바 오른쪽 버튼
// 근거: 근거 못 찾음
// 옮기기 전: test/notification_inbox_test.dart
//
// 옮기기 전 머리말:
// 알림함·앱 바 도움말/알림·∞ 보기 처리할 것 개수 (2026-12-07 지시)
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

Future<(AppStateNotifier, AppState Function())> _launch(
  WidgetTester t, {
  Size size = const Size(390, 844),
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  await _settle(t);
  final c = ProviderScope.containerOf(t.element(find.byType(StudyTrackerApp)));
  return (c.read(appStateProvider.notifier), () => c.read(appStateProvider));
}

Future<void> _teardown(WidgetTester t) async {
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

void main() {
  testWidgets('앱 바 오른쪽: 도움말 · 알림 · 프로필 · 전체 메뉴, 본문 위 떠 있는 ?는 없음', (t) async {
    await _launch(t);
    final xs = [
      for (final tip in ['도움말', '알림', '프로필', '전체 메뉴'])
        t.getCenter(find.byTooltip(tip)).dx,
    ];
    expect(xs, [...xs]..sort(), reason: '왼쪽부터 이 순서');
    for (final tip in ['도움말', '알림', '프로필', '전체 메뉴']) {
      expect(
        t.getRect(find.byTooltip(tip)).bottom,
        lessThanOrEqualTo(56 + 1),
        reason: '$tip은 앱 바 안',
      );
    }
    expect(find.text('?'), findsOneWidget, reason: '앱 바의 것 하나뿐');
    expect(
      find.descendant(of: find.byTooltip('도움말'), matching: find.text('?')),
      findsOneWidget,
    );

    // 도움말: 보고 있는 화면 도움말 시트
    await t.tap(find.byTooltip('도움말'));
    await _settle(t);
    expect(find.byType(BottomSheet), findsOneWidget);
    await _teardown(t);
  });
}
