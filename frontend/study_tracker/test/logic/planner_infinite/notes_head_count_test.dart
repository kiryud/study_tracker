// 기능: ∞ 보기 특이사항 머리: 처리할 것 개수
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:483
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

void main() {
  testWidgets('∞ 보기 특이사항 머리: 처리할 것 개수(진한 회색), 0이면 숫자 없음', (t) async {
    final (n, st) = await _launch(t);
    n.selectMainTab(.planner);
    await _settle(t);
    final count = find.byKey(const ValueKey('special_count'));
    final text = t.widget<Text>(
      find.descendant(of: count, matching: find.byType(Text)),
    );
    expect(text.data, '${st().openChecksSorted.length}');
    final c = Theme.of(t.element(count)).extension<AppColors>()!;
    expect(text.style!.color, c.mute);
    // 숫자가 머리 칸(30) 안
    final cell = t.getRect(find.byTooltip('특이사항 목록'));
    final r = t.getRect(count);
    expect(
      cell.contains(r.topLeft) &&
          cell.contains(r.bottomRight - const Offset(0.01, 0.01)),
      isTrue,
    );

    n.markCheckDone(st().openChecksSorted.first.id);
    await _settle(t);
    expect(
      t
          .widget<Text>(find.descendant(of: count, matching: find.byType(Text)))
          .data,
      '${st().openChecksSorted.length}',
    );
    for (final ck in st().openChecksSorted) {
      n.markCheckDone(ck.id);
    }
    await _settle(t);
    expect(count, findsNothing);
    await _teardown(t);
  });
}
