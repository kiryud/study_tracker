// 기능: 주간 복습: 정한 요일, 놓치면 안 함
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:623, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:625, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:631, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:606, spec/decisions.md:106, spec/decisions.md:107
// 옮기기 전: test/am2_reviews_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AM2: 복습 세 종류(간격 / 일일 / 주간). 일일 목록·체크, 주간
// 요일·목록, 주간 놓침 → 안 함, 미루기 가능 범위, 설정, 알림함.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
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

void main() {
  tearDown(resetTestClock);

  for (final size in _sizes) {
    for (final s in [1.0, 1.3]) {
      final tag = '${size.width.toInt()} s=$s';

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
}
