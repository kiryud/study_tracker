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

/// 칩의 × (M3 기본 Icons.clear, M2 Icons.cancel)
final _chipDeleteIcon = find.byWidgetPredicate(
  (w) => w is Icon && (w.icon == Icons.clear || w.icon == Icons.cancel),
);

Future<void> _tapVisible(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await _settle(t);
  await t.tap(f);
  await _settle(t);
}

void main() {
  testWidgets('복습 간격: 숫자 입력 + 추가, 다 지우면 안내 문구, 간격 없이 복습 등록', (t) async {
    final st = await _launch(t, AppPage.settings);
    final notifier = ProviderScope.containerOf(
      t.element(find.byType(StudyTrackerApp)),
    ).read(appStateProvider.notifier);
    expect(find.textContaining('+ 2일'), findsNothing);

    final add = find.widgetWithText(TextField, '간격 추가 (일)');
    await t.ensureVisible(add);
    await t.enterText(add, '${st().reviewIntervals.first}');
    await _tapVisible(t, find.widgetWithText(FilledButton, '추가'));
    expect(find.text('이미 있는 간격이에요.'), findsOneWidget);

    await t.enterText(add, '45');
    await _tapVisible(t, find.widgetWithText(FilledButton, '추가'));
    expect(st().reviewIntervals, contains(45));

    // 칩 ×로 전부 지울 수 있다.
    while (st().reviewIntervals.isNotEmpty) {
      final d = st().reviewIntervals.first;
      final chip = find.widgetWithText(InputChip, '$d일');
      await _tapVisible(
        t,
        find.descendant(of: chip, matching: _chipDeleteIcon),
      );
    }
    expect(find.text('복습 알림이 작동하지 않아요'), findsOneWidget);

    // 간격 없이 등록해도 죽지 않고 다음 날짜가 비어 있다.
    notifier.addReviewEntry(title: '간격 없는 복습');
    expect(
      st().reviews.firstWhere((r) => r.title == '간격 없는 복습').dueDay,
      isNull,
    );
    await _teardown(t);
  });
}
