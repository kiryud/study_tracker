import 'dart:async';

import 'package:study_tracker/core/utils/app_clock.dart';

/// 모든 테스트의 '지금'을 2026-12-01(화) 09:41 KST로 고정한다.
/// 예시 데이터(assets/seed/app_state_seed.json)가 이 날짜 주변이다.
final fixedTestNowMs = DateTime.utc(2026, 12, 1, 0, 41).millisecondsSinceEpoch;

/// 테스트 기기의 단조 시계(부팅 뒤 3일째)와 부팅
const fixedTestMonoMs = 3 * 24 * 3600 * 1000;
const testBoot = BootId.exact('test-boot-1');

/// 테스트 기기의 시간대(KST). 시간대를 바꾸는 테스트는 [AppClock.utcOffsetAt]를 따로 둔다.
const testUtcOffset = Duration(hours: 9);

/// 시계 셋을 처음 값으로(테스트 끝에 시계를 움직였으면 부른다).
/// 단조 시계는 벽시계를 따라 흐른다(테스트가 벽시계를 움직이면 같이 흐름).
/// 기기 시각을 바꾸는 경우는 테스트에서 [AppClock.monoMs]를 따로 둔다.
void resetTestClock() {
  AppClock.nowMs = () => fixedTestNowMs;
  AppClock.monoMs = () => fixedTestMonoMs + AppClock.nowMs() - fixedTestNowMs;
  AppClock.bootId = () => testBoot;
  AppClock.utcOffsetAt = (_) => testUtcOffset;
}

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  resetTestClock();
  await testMain();
}
