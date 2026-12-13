import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/theme/app_theme.dart';

import '../../flutter_test_config.dart';

void main() {
  tearDown(resetTestClock);

  test('측정 중 점·∞ 기준 점 색은 테마에 있고 다크 값이 따로 있다', () {
    expect(AppColors.light.measuring, isNot(AppColors.dark.measuring));
    expect(AppColors.light.anchorDot, isNot(AppColors.dark.anchorDot));
    final mid = AppColors.light.lerp(AppColors.dark, 0.5);
    expect(mid.measuring, isNotNull);
    expect(
      AppColors.light.copyWith(anchorDot: AppColors.dark.anchorDot).anchorDot,
      AppColors.dark.anchorDot,
    );
  });
}
