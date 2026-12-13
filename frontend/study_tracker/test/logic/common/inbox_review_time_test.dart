// 기능: 알림함: 복습 알림은 정한 시각부터
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:623, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:625, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:631, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:606, spec/decisions.md:106, spec/decisions.md:107
// 옮기기 전: test/am2_reviews_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AM2: 복습 세 종류(간격 / 일일 / 주간). 일일 목록·체크, 주간
// 요일·목록, 주간 놓침 → 안 함, 미루기 가능 범위, 설정, 알림함.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/inbox.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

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

void main() {
  tearDown(resetTestClock);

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
