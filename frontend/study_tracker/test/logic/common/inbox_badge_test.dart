// 기능: 알림 배지 숫자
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
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/inbox.dart';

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

/// 배지 글자
Finder _badge(String text) =>
    find.descendant(of: find.byTooltip('알림'), matching: find.text(text));

void main() {
  test('배지 숫자: 100 이상은 99+', () {
    expect(badgeText(1), '1');
    expect(badgeText(99), '99');
    expect(badgeText(100), '99+');
  });

  testWidgets('배지: 알림함 개수, 설정 스위치를 따라 바뀜', (t) async {
    final (n, st) = await _launch(t);
    // 예시: 확인 필요 3, 복습(오늘·지난) 3, 루틴 알림은 꺼져 있음
    expect(st().openChecksSorted.length, 3);
    expect(st().inboxReviews.length, 3);
    expect(st().inboxRoutines, isEmpty);
    expect(_badge('6'), findsOneWidget);

    n.updateGeneralPlannerSettings(pushRoutine: true);
    await _settle(t);
    expect(st().inboxRoutines.length, 3);
    expect(_badge('9'), findsOneWidget);

    n.updateGeneralPlannerSettings(pushReview: false);
    await _settle(t);
    expect(_badge('6'), findsOneWidget);

    // 색: 진한 회색 바탕(∞ 보기 개수와 같은 mute), 글자는 바탕색
    final badge = t.widget<Badge>(
      find.descendant(of: find.byTooltip('알림'), matching: find.byType(Badge)),
    );
    final c = Theme.of(t.element(find.byTooltip('알림'))).extension<AppColors>()!;
    expect(badge.backgroundColor, c.mute);
    expect(badge.textColor, c.bg);
    await _teardown(t);
  });
}
