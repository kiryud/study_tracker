// issues_1208b AM2: 복습 세 종류(간격 / 일일 / 주간). 일일 목록·체크, 주간
// 요일·목록, 주간 놓침 → 안 함, 미루기 가능 범위, 설정, 알림함.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';
import 'package:study_tracker/models/inbox.dart';
import 'package:study_tracker/models/periodic_review.dart';
import 'package:study_tracker/models/reminder_today.dart';

import 'flutter_test_config.dart';
import 'helpers/app_harness.dart';

const _sizes = [
  Size(320, 640),
  Size(600, 900),
  Size(840, 900),
  Size(1280, 900),
];
const _dayMs = 24 * 3600 * 1000;

Future<AppHarness> _launch(WidgetTester t, Size size, double scale) {
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  return AppHarness.launch(t, size: size);
}

/// 오늘 "한 일" 기록을 고를 수 있는 노드 두 개에 남긴다
List<String> _recordTwoToday(AppHarness h) {
  final lanes = h.st.lanes
      .where((l) => h.st.isPickableNode(l.id))
      .take(2)
      .map((l) => l.id)
      .toList();
  for (final id in lanes) {
    h.n.addPlannerRecordFromInput(
      day: h.st.todayIndex,
      laneId: id,
      title: 'AM2 기록',
    );
  }
  return lanes;
}

Future<void> _openReviews(AppHarness h, WidgetTester t, ReviewKind k) async {
  h.n.selectMainTab(.reminder);
  h.n.setReminderBranch(.review);
  h.n.setReminderReviewKind(k);
  await AppHarness.settle(t);
}

Finder _checkboxOf(String rowKey) => find.descendant(
  of: find.byKey(ValueKey(rowKey)),
  matching: find.byType(Checkbox),
);

void main() {
  tearDown(resetTestClock);

  for (final size in _sizes) {
    for (final s in [1.0, 1.3]) {
      final tag = '${size.width.toInt()} s=$s';

      testWidgets('일일: 오늘 기록한 노드 목록, 하나씩 체크, 다 하면 성공 ($tag)', (t) async {
        final h = await _launch(t, size, s);
        final added = _recordTwoToday(h);
        final today = h.st.todayIndex;
        await _openReviews(h, t, .daily);

        final r = h.st.dueDailyReviews.single;
        expect(r.day, today);
        expect(r.nodeIds, containsAll(added));
        expect(find.byKey(ValueKey('review_block_daily_$today')), findsOne);
        for (final id in r.nodeIds) {
          expect(
            find.byKey(ValueKey('review_node_daily_${today}_$id')),
            findsOne,
          );
        }
        // 일일 복습은 미룰 수 있다
        expect(find.byKey(ValueKey('review_postpone_daily_$today')), findsOne);

        for (final id in r.nodeIds) {
          final box = _checkboxOf('review_node_daily_${today}_$id');
          await t.ensureVisible(box);
          await t.tap(box);
          await AppHarness.settle(t);
        }
        expect(h.st.dailyReviews.single.status, ReviewItemStatus.succeeded);
        // 다 한 것도 목록에 남는다: '성공' 아래 머리 줄만(노드 줄은 접음)
        expect(find.byKey(ValueKey('review_block_daily_$today')), findsOne);
        expect(
          find.byKey(ValueKey('review_node_daily_${today}_${r.nodeIds.first}')),
          findsNothing,
        );
        expect(find.text(ReviewItemStatus.succeeded.label), findsOne);
        expect(find.text('오늘 일일 복습을 다 했어요.'), findsOne);
        expect(find.text('오늘 할 일일 복습이 없어요.'), findsNothing);
        expect(find.textContaining('성공 1'), findsOne);
        expect(t.takeException(), isNull);
      });

      testWidgets('주간: 정한 요일부터 보이고 미루기 없음 ($tag)', (t) async {
        final h = await _launch(t, size, s);
        _recordTwoToday(h);
        final today = h.st.todayIndex;
        final ws = h.st.weekStartOf(today);
        // 정한 요일이 내일이면 아직 없다
        h.n.updateReminderSettings(weeklyReviewWeekday: (today + 1) % 7);
        await _openReviews(h, t, .weekly);
        expect(h.st.dueWeeklyReview, isNull);
        expect(find.text('이번 주에 할 주간 복습이 없어요.'), findsOne);

        // 오늘 요일로 바꾸면 이번 주에 측정·기록한 노드 목록이 나온다
        h.n.updateReminderSettings(weeklyReviewWeekday: today % 7);
        await AppHarness.settle(t);
        final r = h.st.dueWeeklyReview!;
        expect(r.day, ws);
        expect(find.byKey(ValueKey('review_block_weekly_$ws')), findsOne);
        for (final id in r.nodeIds) {
          expect(
            find.byKey(ValueKey('review_node_weekly_${ws}_$id')),
            findsOne,
          );
        }
        // 주간 복습은 미룰 수 없다
        expect(
          find.byKey(ValueKey('review_postpone_weekly_$ws')),
          findsNothing,
        );
        expect(find.text('미루기'), findsNothing);
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('끝낸 투두도 목록에 남는다(숨기기 버튼 없음)', (t) async {
    final h = await AppHarness.launch(t, size: const Size(600, 900));
    h.n.selectMainTab(.reminder);
    h.n.setReminderBranch(.all);
    await AppHarness.settle(t);
    final todo = h.st.todos.firstWhere((x) => !x.done);
    h.n.toggleTodo(todo.id, true);
    await AppHarness.settle(t);
    expect(find.text(todo.title), findsOne);
    expect(find.text('끝낸 것 보기'), findsNothing);
    h.n.setReminderBranch(.todo);
    await AppHarness.settle(t);
    expect(find.text(todo.title), findsOne);
    expect(find.text('끝낸 것 보기'), findsNothing);
  });

  testWidgets('간격: 성공·진행 중·만료 모두 목록에, 오늘 할 것이 없으면 다 했어요', (t) async {
    final h = await AppHarness.launch(t, size: const Size(600, 1600));
    h.n.selectMainTab(.reminder);
    h.n.setReminderBranch(.all);
    h.n.setReminderReviewKind(.interval);
    await AppHarness.settle(t);
    final today = h.st.todayIndex;
    for (final v in h.st.dueReviews) {
      h.n.completeReview(v.id);
    }
    await AppHarness.settle(t);
    expect(h.st.dueReviews, isEmpty);
    expect(h.st.reviews, isNotEmpty);
    expect(find.text('오늘 복습을 다 했어요.'), findsOne);
    expect(find.text('오늘 할 복습이 없어요.'), findsNothing);
    // 전체 탭에서도 상태와 무관하게 모든 복습이 한 줄씩 보인다
    for (final v in h.st.reviews) {
      expect(find.text(v.title), findsWidgets, reason: v.status.label);
    }
    for (final s in ReviewItemStatus.values) {
      final has = h.st.reviews.any((v) => v.status == s);
      if (s != .inProgress) {
        expect(find.text(s.label), has ? findsOne : findsNothing);
      }
    }
    final upcoming = h.st.reviews.any(
      (v) => v.status == .inProgress && (v.dueDay ?? today + 1) > today,
    );
    expect(find.text('다가오는 복습'), upcoming ? findsOne : findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('주간: 그 주가 지나도록 다 안 하면 안 함으로 남음', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    _recordTwoToday(h);
    final today = h.st.todayIndex;
    final ws = h.st.weekStartOf(today);
    h.n.updateReminderSettings(weeklyReviewWeekday: today % 7);
    final first = h.st.dueWeeklyReview!;
    h.n.toggleReviewNode(.weekly, ws, first.nodeIds.first, true);

    h.jumpWallClock(7 * _dayMs);
    h.n.refreshClock();
    await _openReviews(h, t, .weekly);

    final past = h.st.weeklyReviews.firstWhere((r) => r.day == ws);
    expect(past.status, ReviewItemStatus.skipped);
    expect(past.checkedCount, 1);
    expect(find.byKey(ValueKey('review_block_weekly_$ws')), findsOne);
    expect(find.text(ReviewItemStatus.skipped.label), findsOne);
    expect(find.textContaining('안 함 1'), findsOne);
  });

  testWidgets('미루기: 일일만, 미룬 날로 옮겨지고 제한을 넘기면 만료', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    _recordTwoToday(h);
    final today = h.st.todayIndex;
    await _openReviews(h, t, .daily);

    await t.tap(find.byKey(ValueKey('review_postpone_daily_$today')));
    await AppHarness.settle(t);
    final r = h.st.dailyReviews.single;
    expect(r.dueDay, today + h.st.missDelayDays);
    expect(r.postponements, 1);
    expect(h.st.dueDailyReviews, isEmpty);
    expect(h.st.upcomingDailyReviews.single.day, today);
    expect(find.text('다가오는 복습'), findsOne);

    for (var i = 1; i < h.st.maxPostponements; i++) {
      h.n.postponeDailyReview(today);
    }
    expect(h.st.dailyReviews.single.status, ReviewItemStatus.inProgress);
    h.n.postponeDailyReview(today);
    expect(h.st.dailyReviews.single.status, ReviewItemStatus.expired);

    // 주간 복습 기록에는 미루기 칸이 없다
    expect(
      () => PeriodicReviewMark(kind: .weekly, day: 0, postponements: 1),
      throwsA(isA<AssertionError>()),
    );
  });

  testWidgets('놓친 일일 복습은 미룬 것으로 센다', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    _recordTwoToday(h);
    final day = h.st.todayIndex;
    h.jumpWallClock(_dayMs);
    h.n.refreshClock();
    await _openReviews(h, t, .daily);
    final missed = h.st.dueDailyReviews.firstWhere((x) => x.day == day);
    expect(missed.isMissedAt(h.st.todayIndex), isTrue);
    expect(missed.effectivePostponementsAt(h.st.todayIndex), 1);
    // 설명 문구는 두지 않는다(미룬 횟수와 경고 색으로만)
    expect(find.textContaining('미룬 것으로 셈'), findsNothing);
    final sub = find.textContaining(
      '미룸 1/${h.st.maxPostponements}',
      findRichText: true,
    );
    expect(sub, findsOne);
    // 서로 다른 정보는 색이 다르다: 노드 수는 회색, 미룬 횟수만 주황
    final colors = t.element(sub).colors;
    final spans = <(String, Color?)>[];
    t.widget<RichText>(sub).text.visitChildren((s) {
      if (s is TextSpan && s.text != null) {
        spans.add((s.text!, s.style?.color));
      }
      return true;
    });
    final postponed = spans.singleWhere((x) => x.$1.startsWith('미룸'));
    final nodes = spans.singleWhere((x) => x.$1.startsWith('노드'));
    expect(postponed.$2, colors.amber);
    expect(nodes.$2, isNot(colors.amber));
  });

  testWidgets('설정: 주간 복습 요일·일일·주간 알림 시각, 다시 켜도 남음', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    appRouter.go(AppPage.settings.path);
    await AppHarness.settle(t);
    for (final k in [
      'settings_weekly_review_day',
      'settings_daily_review_time',
      'settings_weekly_review_time',
    ]) {
      await t.scrollUntilVisible(
        find.byKey(ValueKey(k)),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byKey(ValueKey(k)), findsOne);
    }
    h.n.updateReminderSettings(
      weeklyReviewWeekday: 2,
      dailyReviewMinute: 22 * 60 + 30,
      weeklyReviewMinute: 8 * 60,
    );
    final h2 = await h.relaunch();
    expect(h2.st.weeklyReviewWeekday, 2);
    expect(h2.st.dailyReviewMinute, 22 * 60 + 30);
    expect(h2.st.weeklyReviewMinute, 8 * 60);
    expect(t.takeException(), isNull);
  });

  testWidgets('알림함: 정한 시각부터, 복습 알림을 끄면 없음', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    _recordTwoToday(h);
    // 지금 09:41. 일일 알림 시각이 그 뒤면 아직 없다
    h.n.updateReminderSettings(dailyReviewMinute: 10 * 60);
    expect(h.st.inboxPeriodicReviews, isEmpty);
    h.n.updateReminderSettings(dailyReviewMinute: 9 * 60);
    expect(h.st.inboxPeriodicReviews.single.kind, ReviewKind.daily);
    // 주간: 정한 요일의 정한 시각부터
    h.n.updateReminderSettings(
      weeklyReviewWeekday: h.st.todayIndex % 7,
      weeklyReviewMinute: 9 * 60,
    );
    expect(h.st.inboxPeriodicReviews.map((r) => r.kind), [
      ReviewKind.daily,
      ReviewKind.weekly,
    ]);
    h.n.updateGeneralPlannerSettings(pushReview: false);
    expect(h.st.inboxPeriodicReviews, isEmpty);
  });
}
