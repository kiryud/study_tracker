// 기능: 플래너 도구 줄: 사유 추가 버튼 없음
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
  testWidgets('플래너 도구 줄에 따로 사유 기록 추가 버튼 없음(사유는 확인 항목에서만)', (t) async {
    final (n, _) = await _launch(t);
    n.selectMainTab(.planner);
    await _settle(t);
    expect(find.byTooltip('사유 기록 추가'), findsNothing);
    expect(find.text('사유 기록'), findsNothing);
    await _teardown(t);
  });
}
