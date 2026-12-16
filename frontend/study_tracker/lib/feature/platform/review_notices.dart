// 복습 OS 푸시 알림의 예약 목록(뼈대 (최신):66, 609 · 연결 (최신):52).
//
// 예약은 복습 데이터와 설정에서만 계산한다. 같은 상태면 늘 같은 목록이라
// 몇 번 다시 보내도 예약이 겹치지 않는다(네이티브는 목록을 통째로 바꾼다).
// - 간격 복습: 예정일의 간격 복습 알림 시각. 같은 날 것은 한 장으로 묶는다.
// - 일일 복습: 그날(미뤘으면 미룬 날)의 일일 복습 알림 시각.
// - 주간 복습: 주간 복습 요일의 주간 복습 알림 시각.
// 일일·주간 복습은 그날·그 주에 측정·기록한 노드가 있어야 생긴다(앱 안
// 알림함과 같은 규칙, periodic_review.dart). 놓친 복습은 알리지 않는다.
// '복습 알림'을 끄면 목록이 빈다.
import 'dart:convert';

import '../../core/enum/app_enums.dart';
import '../../models/app_state.dart';
import '../../models/periodic_review.dart';

/// 예약할 복습 알림 한 장
class ReviewNotice {
  const ReviewNotice({
    required this.kind,
    required this.day,
    required this.atMs,
    required this.title,
    required this.body,
  });

  final ReviewKind kind;

  /// 알림이 울리는 날
  final int day;

  /// 울리는 순간(epoch ms)
  final int atMs;
  final String title;
  final String body;

  /// 알림 식별값: 종류와 날이 같으면 같은 알림(다시 예약하면 바뀐다)
  int get id => _idBase + kind.index * _daysPerKind + day % _daysPerKind;

  /// 누르면 갈 곳(AppStateNotifier.openFromOutside)
  String get open => 'reminder_review:${kind.key}';

  Map<String, Object?> toJson() => {
    'id': id,
    'atMs': atMs,
    'title': title,
    'body': body,
    'open': open,
  };

  /// 측정 알림(1001)과 겹치지 않는 구간
  static const _idBase = 2000000;
  static const _daysPerKind = 100000;
}

/// 알림 본문에 이름을 잇는 글자
const _nameJoin = ' · ';

/// [st]에서 예약할 복습 알림 전부(시각 순). 오늘 것은 시각이 지났어도
/// 넣는다(지난 것은 네이티브가 예약하지 않는다): '지금'에 따라 목록이
/// 달라지지 않게.
List<ReviewNotice> reviewNoticesOf(AppState st) {
  if (!st.pushReviewEnabled) return const [];
  final today = st.todayIndex;
  final out = <ReviewNotice>[];

  // 간격 복습: 예정일마다 한 장
  final byDay = <int, List<String>>{};
  for (final r in st.reviews) {
    final due = r.dueDay;
    if (r.status != ReviewItemStatus.inProgress || due == null) continue;
    if (due < today) continue;
    (byDay[due] ??= []).add(r.title);
  }
  for (final MapEntry(key: day, value: titles) in byDay.entries) {
    out.add(
      ReviewNotice(
        kind: ReviewKind.interval,
        day: day,
        atMs: st.reviewAlarmMsOn(day, st.intervalReviewMinute),
        title: '${ReviewKind.interval.label} 복습 ${titles.length}개',
        body: titles.join(_nameJoin),
      ),
    );
  }

  // 일일 복습: 오늘 것과 미뤄서 뒤에 할 것(놓친 것은 빼고)
  final daily = [
    ...st.dueDailyReviews.where((r) => r.dueDay == today),
    ...st.upcomingDailyReviews,
  ];
  for (final r in daily) {
    out.add(_periodic(st, r, st.dailyReviewMinute));
  }

  // 주간 복습: 이번 주 것(정한 요일이 오늘이거나 아직 앞)
  final weekly = switch (st.dueWeeklyReview) {
    final r? when r.dueDay == today => r,
    _ => st.comingWeeklyReview,
  };
  if (weekly != null) out.add(_periodic(st, weekly, st.weeklyReviewMinute));

  return out..sort((a, b) {
    final c = a.atMs.compareTo(b.atMs);
    return c != 0 ? c : a.id.compareTo(b.id);
  });
}

ReviewNotice _periodic(AppState st, PeriodicReview r, int minute) =>
    ReviewNotice(
      kind: r.kind,
      day: r.dueDay,
      atMs: st.reviewAlarmMsOn(r.dueDay, minute),
      title: st.periodicReviewTitle(r),
      body: [
        for (final id in r.nodeIds)
          if (!r.checked.contains(id)) st.nodeLabel(id),
      ].join(_nameJoin),
    );

/// 네이티브에 넘기는 꼴
String reviewNoticesJson(List<ReviewNotice> list) =>
    jsonEncode([for (final n in list) n.toJson()]);
