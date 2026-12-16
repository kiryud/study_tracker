// 기능: 복습 OS 푸시 알림의 예약 계산
// 근거: 뼈대 (최신):66(설정: 간격·일일·주간 복습 알림 시각), 뼈대 (최신):609
//       (간격 복습은 예정일의 정한 시각, 일일 복습은 정한 시각, 주간 복습은
//       정한 요일의 정한 시각, 켜기·끄기는 복습 알림 설정 하나),
//       spec/notify_widget_1216.md B
// 승인: spec/notify_widget_1216.md 테스트 1번(2026-12-16 사용자 승인)
//
// 위치: 리마인더 복습 · reviewNoticesOf(상태 → 예약 목록)와 PlatformBridgeHost가
//       네이티브로 보내는 'reviewSet'
// 전제: 복습 알림이 켜져 있고, 앱이 뜨면서 지금 상태의 예약 목록을 한 번 보냈다
// 동작: 알림 시각 셋을 정하고 간격 복습을 하나 더함 → 상관없는 화면 이동 →
//       복습 알림 끔
// 안쪽: 예약 목록이 종류별로 그 날 그 시각이고, 두 번 계산해도 같고, 끄면 빈다
// 바깥쪽: 네이티브로 간 마지막 예약이 그 목록과 같고(끄면 빈 목록), 상관없는
//         변화에는 다시 보내지 않는다
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/feature/platform/platform_bridge.dart';
import 'package:study_tracker/feature/platform/review_notices.dart';
import 'package:study_tracker/models/periodic_review.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

const _intervalAt = 7 * 60 + 10; // 07:10
const _dailyAt = 20 * 60 + 30; // 20:30
const _weeklyAt = 9 * 60; // 09:00
const _newReview = '예약 계산용 복습';

/// 테스트 기기 시간대(KST)에서 [ms]의 시계 분
int _clockMinute(int ms) =>
    DateTime.fromMillisecondsSinceEpoch(
      ms,
      isUtc: true,
    ).add(testUtcOffset).let((d) => d.hour * 60 + d.minute);

extension<T> on T {
  R let<R>(R Function(T) f) => f(this);
}

void main() {
  testWidgets('복습 알림 예약: 종류별로 그 날 그 시각, 두 번 계산해도 같음, 끄면 없음', (t) async {
    PlatformBridge.enabled = true;
    addTearDown(() => PlatformBridge.enabled = false);
    final sent = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      PlatformBridge.channel,
      (call) async {
        if (call.method == 'reviewSet') {
          sent.add((call.arguments as Map)['list'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        PlatformBridge.channel,
        null,
      ),
    );
    final h = await AppHarness.launch(t);

    // 전제
    expect(h.st.pushReviewEnabled, isTrue);
    expect(sent, isNotEmpty, reason: '앱이 뜨면서 예약 목록을 보냄');
    expect(sent.last, reviewNoticesJson(reviewNoticesOf(h.st)));
    expect(h.st.reviews.where((r) => r.title == _newReview), isEmpty);

    // 동작 1: 알림 시각 셋을 정하고 간격 복습을 하나 더함
    h.n.updateReminderSettings(
      intervalReviewMinute: _intervalAt,
      dailyReviewMinute: _dailyAt,
      weeklyReviewMinute: _weeklyAt,
    );
    h.n.addReviewEntry(title: _newReview);
    await AppHarness.settle(t);
    final added = h.st.reviews.singleWhere((r) => r.title == _newReview);
    final today = h.st.todayIndex;

    // 안쪽: 종류별 날과 시각
    final list = reviewNoticesOf(h.st);
    final interval = list.where((n) => n.kind == ReviewKind.interval).toList();
    expect(interval, isNotEmpty);
    for (final n in interval) {
      expect(n.day, greaterThanOrEqualTo(today), reason: '놓친 복습은 알리지 않음');
      expect(_clockMinute(n.atMs), _intervalAt);
      expect(h.st.dayOf(n.atMs), n.day, reason: '예정일 안의 시각');
    }
    final mine = interval.singleWhere((n) => n.day == added.dueDay);
    expect(mine.body, contains(_newReview));
    expect(mine.open, 'reminder_review:interval');

    final daily = list.where((n) => n.kind == ReviewKind.daily).toList();
    expect(
      daily.map((n) => n.day).toSet(),
      {
        ...h.st.dueDailyReviews
            .where((r) => r.dueDay == today)
            .map((r) => r.dueDay),
        ...h.st.upcomingDailyReviews.map((r) => r.dueDay),
      },
      reason: '오늘 할 일일 복습과 미뤄서 뒤에 할 일일 복습',
    );
    for (final n in daily) {
      expect(_clockMinute(n.atMs), _dailyAt);
      expect(n.open, 'reminder_review:daily');
    }

    final weekly = list.where((n) => n.kind == ReviewKind.weekly).toList();
    expect(weekly.length, lessThanOrEqualTo(1));
    for (final n in weekly) {
      expect(_clockMinute(n.atMs), _weeklyAt);
      expect(n.day, h.st.weeklyReviewDayOf(h.st.weekStartOf(today)));
      expect(n.open, 'reminder_review:weekly');
    }
    expect(
      daily.length + weekly.length,
      greaterThan(0),
      reason: '예시 데이터에는 오늘·이번 주에 측정한 기록이 있어 일일·주간 복습이 생김',
    );

    // 안쪽: 두 번 계산해도 같고, 한 목록 안에 같은 알림이 둘 없음
    expect(
      reviewNoticesJson(reviewNoticesOf(h.st)),
      reviewNoticesJson(list),
    );
    expect(list.map((n) => n.id).toSet().length, list.length);

    // 바깥쪽: 네이티브로 간 마지막 예약이 그 목록
    expect(sent.last, reviewNoticesJson(list));
    expect(
      (jsonDecode(sent.last) as List).map((e) => (e as Map)['title']),
      list.map((n) => n.title),
    );

    // 동작 2: 복습과 상관없는 변화(화면 이동) → 다시 보내지 않음
    final sentBefore = sent.length;
    h.n.selectMainTab(.tracker);
    await AppHarness.settle(t);
    h.n.selectMainTab(.reminder);
    await AppHarness.settle(t);
    expect(sent.length, sentBefore);

    // 동작 3: 복습 알림 끔
    h.n.updateGeneralPlannerSettings(pushReview: false);
    await AppHarness.settle(t);
    expect(h.st.pushReviewEnabled, isFalse);
    expect(reviewNoticesOf(h.st), isEmpty);
    expect(sent.last, '[]');

    await h.dispose();
  });
}
