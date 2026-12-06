// 설정·나에게 맞추기 동작 검사 (2026-12-06 사용자 지시 반영분)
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

  testWidgets('타이머 기본값: ±는 1분씩, 숫자를 누르면 기존 값이 든 입력 창(커서 끝)', (t) async {
    final st = await _launch(t, AppPage.settings);
    final focus0 = st().defaultFocusMin;
    final row = _rowOf('집중 시간 (기본값)');

    await _tapVisible(
      t,
      find.descendant(of: row, matching: find.byType(IconButton)).first,
    );
    expect(st().defaultFocusMin, focus0 - 1);
    await _tapVisible(
      t,
      find.descendant(of: row, matching: find.byType(IconButton)).last,
    );
    expect(st().defaultFocusMin, focus0);

    await _tapVisible(
      t,
      find.descendant(of: row, matching: find.text('$focus0분')),
    );
    final input = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    final dialogSave = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, '저장'),
    );
    final ctrl = t.widget<TextField>(input).controller!;
    expect(ctrl.text, '$focus0');
    expect(ctrl.selection, TextSelection.collapsed(offset: '$focus0'.length));

    // 범위 밖이면 저장되지 않고 창이 남는다.
    await t.enterText(input, '999');
    await t.tap(dialogSave);
    await _settle(t);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(st().defaultFocusMin, focus0);

    await t.enterText(input, '40');
    await t.tap(dialogSave);
    await _settle(t);
    expect(find.byType(AlertDialog), findsNothing);
    expect(st().defaultFocusMin, 40);
    await _teardown(t);
  });

  testWidgets('복습 간격: 숫자 입력 + 추가, 미루는 간격: 숫자 입력 + 저장', (t) async {
    final st = await _launch(t, AppPage.settings);
    expect(find.textContaining('+ 2일'), findsNothing);

    final add = find.widgetWithText(TextField, '간격 추가 (일)');
    await t.ensureVisible(add);
    await t.enterText(add, '${st().reviewIntervals.first}');
    await _tapVisible(t, find.widgetWithText(FilledButton, '추가'));
    expect(find.text('이미 있는 간격이에요.'), findsOneWidget);

    await t.enterText(add, '45');
    await _tapVisible(t, find.widgetWithText(FilledButton, '추가'));
    expect(st().reviewIntervals, contains(45));

    final delay = find.widgetWithText(TextField, '미루거나 놓친 복습을 미루는 간격 (일)');
    final delaySave = find.descendant(
      of: find.ancestor(of: delay, matching: find.byType(Row)).first,
      matching: find.widgetWithText(FilledButton, '저장'),
    );
    await t.ensureVisible(delay);
    await t.enterText(delay, '9');
    await _tapVisible(t, delaySave);
    expect(find.text('1~7일 사이로 적어 주세요.'), findsOneWidget);

    final next = st().missDelayDays == 3 ? 4 : 3;
    await t.enterText(delay, '$next');
    await _tapVisible(t, delaySave);
    expect(st().missDelayDays, next);
    await _teardown(t);
  });

  testWidgets('타이머 배속 전환 칩과 튜토리얼 다시 보기 항목이 없다', (t) async {
    await _launch(t, AppPage.home);
    expect(find.text('1×'), findsNothing);
    expect(find.text('60×'), findsNothing);
    appRouter.go(AppPage.settings.path);
    await _settle(t);
    expect(find.text('튜토리얼 다시 보기'), findsNothing);
    appRouter.go(AppPage.profile.path);
    await _settle(t);
    expect(find.text('튜토리얼 다시 보기'), findsNothing);
    expect(find.text('나에게 맞추기'), findsOneWidget);
    await _teardown(t);
  });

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
