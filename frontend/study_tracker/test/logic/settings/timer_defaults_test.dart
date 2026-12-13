import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/ui/widget/common/app_number_field.dart';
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

  testWidgets('타이머 기본값: 숫자 입력칸, 휠·−/+ 없음, 범위 밖은 최소·최대로', (t) async {
    final st = await _launch(t, AppPage.settings);
    final focus0 = st().defaultFocusMin;
    final row = _rowOf('집중 시간');
    expect(
      find.descendant(of: row, matching: find.byType(IconButton)),
      findsNothing,
    );
    expect(
      find.descendant(of: row, matching: find.byType(ListWheelScrollView)),
      findsNothing,
    );
    final field = fieldOf('settings_focus_min');
    // 평소: 값만(테두리 없음), 위아래 숫자 없음
    expect(t.widget<TextField>(field).controller!.text, '$focus0');
    expect(
      t.widget<TextField>(field).decoration!.enabledBorder!.borderSide,
      BorderSide.none,
    );
    expect(
      find.descendant(of: row, matching: find.text('${focus0 + 1}')),
      findsNothing,
    );
    await t.ensureVisible(field);
    await _settle(t);
    await t.tap(field);
    await _settle(t);
    expect(t.widget<TextField>(field).keyboardType, TextInputType.number);
    await t.enterText(field, '40');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await _settle(t);
    expect(st().defaultFocusMin, 40);
    await fieldType(t, 'settings_focus_min', '999');
    expect(st().defaultFocusMin, AppState.focusMinRange.max);
    await fieldType(t, 'settings_focus_min', '1');
    expect(st().defaultFocusMin, AppState.focusMinRange.min);
    // 되돌린 값이 칸에도 보인다
    expect(
      t.widget<TextField>(field).controller!.text,
      '${AppState.focusMinRange.min}',
    );
    // 비우고 마치면 원래 값
    await fieldType(t, 'settings_focus_min', '');
    expect(st().defaultFocusMin, AppState.focusMinRange.min);
    expect(
      t.widget<TextField>(field).controller!.text,
      '${AppState.focusMinRange.min}',
    );
    // 완료를 누르지 않아도 적는 대로 들어간다
    await t.tap(field);
    await _settle(t);
    await t.enterText(field, '33');
    await _settle(t);
    expect(st().defaultFocusMin, 33);
    FocusManager.instance.primaryFocus?.unfocus();
    await _settle(t);
    await fieldType(t, 'settings_break_min', '0');
    expect(st().defaultBreakMin, AppState.breakMinRange.min);
    expect(AppNumberField.maxValue, 999);
    await _teardown(t);
  });
}
