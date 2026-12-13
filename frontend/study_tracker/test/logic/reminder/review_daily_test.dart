// 기능: 일일 복습: 오늘 기록한 노드 목록, 체크, 미루기
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:623, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:625, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:631, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:606, spec/decisions.md:106, spec/decisions.md:107
// 옮기기 전: test/am2_reviews_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AM2: 복습 세 종류(간격 / 일일 / 주간). 일일 목록·체크, 주간
// 요일·목록, 주간 놓침 → 안 함, 미루기 가능 범위, 설정, 알림함.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';
import 'package:study_tracker/models/periodic_review.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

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
    }
  }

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
}
