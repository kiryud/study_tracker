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

Future<void> _tapVisible(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await _settle(t);
  await t.tap(f);
  await _settle(t);
}

void main() {
  testWidgets('동기부여 문구는 저장을 눌러야 반영되고 4번째 줄은 들어가지 않는다', (t) async {
    final st = await _launch(t, AppPage.settings);
    final before = st().motivationQuote;
    final field = find.widgetWithText(TextField, '동기부여 문구');
    await t.ensureVisible(field);
    await t.enterText(field, '하나\n둘\n셋\n넷');
    await _settle(t);

    final ctrl = t.widget<TextField>(field).controller!;
    expect(ctrl.text, '하나\n둘\n셋');
    expect(st().motivationQuote, before, reason: '저장 전에는 그대로');

    final save = find.descendant(
      of: find.ancestor(of: field, matching: find.byType(Column)).first,
      matching: find.widgetWithText(FilledButton, '저장'),
    );
    await _tapVisible(t, save);
    expect(st().motivationQuote, '하나\n둘\n셋');
    await _teardown(t);
  });
}
