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
  testWidgets('나에게 맞추기: 첫 실행이면 첫 단계에 이전이 없고 설명 건너뛰기도 없다', (t) async {
    await _launch(t, AppPage.onboarding);
    expect(find.text('이전'), findsNothing);
    expect(find.text('설명 건너뛰기'), findsNothing);
    await t.tap(find.text('다음'));
    await _settle(t);
    expect(find.text('설명 건너뛰기'), findsNothing);
    expect(find.textContaining('비워 두고 넘어가면'), findsNothing);
    await _teardown(t);
  });

  testWidgets('나에게 맞추기: 설정에서 들어오면 첫 단계 이전으로 설정에 돌아간다', (t) async {
    await _launch(t, AppPage.settings);
    appRouter.push(AppPage.onboarding.path);
    await _settle(t);
    expect(find.text('이전'), findsOneWidget);
    await t.tap(find.text('이전'));
    await _settle(t);
    expect(find.text('∞ 보기 반 칸 모양'), findsOneWidget);
    await _teardown(t);
  });
}
