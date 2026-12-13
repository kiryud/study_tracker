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

Finder _rowOf(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(Row)).first;

void main() {
  // issues_1208b BE: 숫자 휠 대신 숫자 입력칸. 평소에는 값만, 누르면 지금
  // 값이 든 숫자 키보드 입력, 범위 밖 값은 저장할 때 최소·최대로 되돌린다.
  Finder fieldOf(String key) => find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(TextField),
  );
  Future<void> fieldType(WidgetTester t, String key, String text) async {
    final f = fieldOf(key);
    await t.ensureVisible(f);
    await _settle(t);
    await t.tap(f);
    await _settle(t);
    await t.enterText(f, text);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await _settle(t);
  }

  testWidgets('미루기 제한 횟수·미루는 간격: 숫자 입력칸, 범위 밖은 최대로', (t) async {
    final st = await _launch(t, AppPage.settings);
    for (final (key, label, read, range) in [
      (
        'settings_max_postpone',
        '연속 미루기 제한 횟수',
        () => st().maxPostponements,
        AppState.maxPostponementsRange,
      ),
      (
        'settings_miss_delay',
        '미루거나 놓친 복습을 미루는 간격',
        () => st().missDelayDays,
        AppState.missDelayDaysRange,
      ),
    ]) {
      expect(
        find.descendant(of: _rowOf(label), matching: find.byType(IconButton)),
        findsNothing,
      );
      final next = read() == 2 ? 3 : 2;
      await fieldType(t, key, '$next');
      expect(read(), next);
      await fieldType(t, key, '${range.max + 1}');
      expect(read(), range.max);
    }
    await _teardown(t);
  });
}
