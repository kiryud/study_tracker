// 기능: 간격 복습 목록: 성공·진행 중·만료
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:623, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:625, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:631, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:606, spec/decisions.md:106, spec/decisions.md:107
// 옮기기 전: test/am2_reviews_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AM2: 복습 세 종류(간격 / 일일 / 주간). 일일 목록·체크, 주간
// 요일·목록, 주간 놓침 → 안 함, 미루기 가능 범위, 설정, 알림함.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/reminder_today.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

void main() {
  tearDown(resetTestClock);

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
}
