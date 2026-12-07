import 'dart:async';

import 'package:study_tracker/core/utils/app_clock.dart';

/// 모든 테스트의 '지금'을 2026-12-01(화) 09:41 KST로 고정한다.
/// 예시 데이터(assets/seed/app_state_seed.json)가 이 날짜 주변이다.
final fixedTestNowMs = DateTime.utc(2026, 12, 1, 0, 41).millisecondsSinceEpoch;

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppClock.nowMs = () => fixedTestNowMs;
  await testMain();
}
