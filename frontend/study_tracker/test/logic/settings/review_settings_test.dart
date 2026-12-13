// 기능: 복습 설정: 주간 요일, 알림 시각
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:623, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:625, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:631, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:606, spec/decisions.md:106, spec/decisions.md:107
// 옮기기 전: test/am2_reviews_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AM2: 복습 세 종류(간격 / 일일 / 주간). 일일 목록·체크, 주간
// 요일·목록, 주간 놓침 → 안 함, 미루기 가능 범위, 설정, 알림함.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

void main() {
  tearDown(resetTestClock);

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
}
