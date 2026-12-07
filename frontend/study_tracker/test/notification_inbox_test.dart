// 알림함·앱 바 도움말/알림·∞ 보기 처리할 것 개수 (2026-12-07 지시)
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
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

Future<void> _openInbox(WidgetTester t) async {
  await t.tap(find.byTooltip('알림'));
  await _settle(t);
  expect(find.text('알림'), findsOneWidget, reason: '알림함 제목');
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

  testWidgets('알림함: 구역·순서(사유 필요 먼저), 끈 구역은 숨김', (t) async {
    final (n, st) = await _launch(t);
    final last = st().openChecksSorted.last;
    n.cancelReasonAndMarkNeedReason(last.id);
    expect(st().openChecksSorted.first.id, last.id, reason: '사유 필요 먼저');
    await _openInbox(t);
    expect(find.text('처리할 것 3'), findsOneWidget);
    expect(find.text('복습 3'), findsOneWidget);
    expect(find.textContaining('루틴 '), findsNothing, reason: '루틴 알림 꺼짐');
    // 화면 순서도 사유 필요 먼저
    final ids = [for (final ck in st().openChecksSorted) ck.id];
    final ys = [
      for (final id in ids)
        t.getRect(find.byKey(ValueKey('inbox_check_$id'))).top,
    ];
    expect(ys, [...ys]..sort());
    await _teardown(t);
  });

  testWidgets('알림함: 확인 필요 했음 → 사라짐, 못 했음 → 플래너 사유 입력', (t) async {
    final (_, st) = await _launch(t);
    await _openInbox(t);
    final first = st().openChecksSorted.first;
    await t.tap(find.byKey(ValueKey('inbox_check_${first.id}')));
    await _settle(t);
    expect(find.textContaining('시간이 지났는데 기록이 없어요'), findsOneWidget);
    await t.tap(find.text('했음'));
    await _settle(t);
    expect(st().checks.firstWhere((c) => c.id == first.id).isOpen, isFalse);
    expect(find.byKey(ValueKey('inbox_check_${first.id}')), findsNothing);
    expect(find.text('처리할 것 2'), findsOneWidget);

    // 못 했음: 플래너로 가서 그 항목 사유 입력
    final next = st().openChecksSorted.first;
    await t.tap(find.byKey(ValueKey('inbox_check_${next.id}')));
    await _settle(t);
    await t.tap(find.text('못 했음'));
    await _settle(t);
    expect(st().mainTab, MainNavTab.planner);
    expect(st().pendingReasonCheckId, isNull, reason: '플래너가 받아서 비움');
    expect(find.text('사유 기록'), findsWidgets);
    expect(find.text('알림'), findsNothing, reason: '알림함은 닫힘');
    await _teardown(t);
  });

  testWidgets('알림함: 사유 필요는 창 없이 바로 플래너 사유 입력', (t) async {
    final (n, st) = await _launch(t);
    final ck = st().openChecksSorted.first;
    n.cancelReasonAndMarkNeedReason(ck.id);
    await _openInbox(t);
    await t.tap(find.byKey(ValueKey('inbox_check_${ck.id}')));
    await _settle(t);
    expect(find.textContaining('시간이 지났는데 기록이 없어요'), findsNothing);
    expect(st().mainTab, MainNavTab.planner);
    expect(find.text('사유 기록'), findsWidgets);
    await _teardown(t);
  });

  testWidgets('알림함: 복습 완료·미루기, 루틴 체크 → 사라짐(리마인더와 같은 결과)', (t) async {
    final (n, st) = await _launch(t);
    n.updateGeneralPlannerSettings(pushRoutine: true);
    await _openInbox(t);

    final r0 = st().inboxReviews[0];
    final r1 = st().inboxReviews[1];
    await t.tap(
      find.descendant(
        of: find.byKey(ValueKey('inbox_review_${r0.id}')),
        matching: find.text('완료'),
      ),
    );
    await _settle(t);
    expect(st().inboxReviews.map((v) => v.id), isNot(contains(r0.id)));
    expect(st().reviews.firstWhere((v) => v.id == r0.id).stage, r0.stage + 1);

    await t.tap(
      find.descendant(
        of: find.byKey(ValueKey('inbox_review_${r1.id}')),
        matching: find.text('미루기'),
      ),
    );
    await _settle(t);
    final after = st().reviews.firstWhere((v) => v.id == r1.id);
    expect(after.dueDay, greaterThan(st().todayIndex));
    expect(find.byKey(ValueKey('inbox_review_${r1.id}')), findsNothing);

    final plain = st().inboxRoutines.firstWhere((r) => !r.hasQty);
    final row = find.byKey(ValueKey('inbox_routine_${plain.id}'));
    await t.ensureVisible(row);
    await t.tap(find.descendant(of: row, matching: find.byType(Checkbox)));
    await _settle(t);
    expect(
      st().routines.firstWhere((r) => r.id == plain.id).doneOn(st().todayIndex),
      isTrue,
    );
    expect(row, findsNothing);

    // 수량 루틴: 리마인더와 같은 수량 시트
    final qty = st().inboxRoutines.firstWhere((r) => r.hasQty);
    await t.tap(find.text('${qty.qtyVal}/${qty.qtyGoal}${qty.qtyUnit}'));
    await _settle(t);
    expect(find.text('${qty.title} 수량'), findsOneWidget);
    await _teardown(t);
  });

  testWidgets('다 처리하면 "알림이 없어요." 배지도 없음', (t) async {
    final (n, st) = await _launch(t);
    for (final ck in st().openChecksSorted) {
      n.markCheckDone(ck.id);
    }
    n.updateGeneralPlannerSettings(pushReview: false);
    await _settle(t);
    expect(st().inboxCount, 0);
    expect(
      t
          .widget<Badge>(
            find.descendant(
              of: find.byTooltip('알림'),
              matching: find.byType(Badge),
            ),
          )
          .isLabelVisible,
      isFalse,
    );
    await _openInbox(t);
    expect(find.text('알림이 없어요.'), findsOneWidget);
    await _teardown(t);
  });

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

  testWidgets('플래너 도구 줄에 따로 사유 기록 추가 버튼 없음(사유는 확인 항목에서만)', (t) async {
    final (n, _) = await _launch(t);
    n.selectMainTab(.planner);
    await _settle(t);
    expect(find.byTooltip('사유 기록 추가'), findsNothing);
    expect(find.text('사유 기록'), findsNothing);
    await _teardown(t);
  });

  testWidgets('특이사항 목록: 확인 항목을 누르면 바로 했음이 아니라 처리 창', (t) async {
    final (_, st) = await _launch(t);
    appRouter.push(AppPage.specialList.path);
    await _settle(t);
    final ck = st().openChecksSorted.first;
    await t.tap(find.text(ck.title).first);
    await _settle(t);
    expect(find.textContaining('시간이 지났는데 기록이 없어요'), findsOneWidget);
    expect(st().checks.firstWhere((c) => c.id == ck.id).isOpen, isTrue);
    await t.tap(find.text('나중에'));
    await _settle(t);
    expect(st().checks.firstWhere((c) => c.id == ck.id).isOpen, isTrue);
    await _teardown(t);
  });
}
