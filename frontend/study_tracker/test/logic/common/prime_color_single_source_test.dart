import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/theme/app_theme.dart';

void main() {
  test('프라임 컬러는 한 곳(AppColors.primaryColor)에서 라이트·다크 공통', () {
    expect(AppColors.primaryColor, const Color(0xFF50BCDF));
    expect(AppColors.light.priC, const Color(0xFFDDF2F9));
    expect(AppColors.dark.priC, const Color(0xFF163A48));
    // 글자·아이콘용은 라이트에서 조금 진한 청록, 다크는 프라임 그대로
    expect(AppColors.light.priText, const Color(0xFF249FC6));
    expect(AppColors.dark.priText, AppColors.primaryColor);
    expect(AppColors.light.pri, AppColors.primaryColor);
    expect(AppColors.dark.pri, AppColors.primaryColor);
    expect(AppColors.light.onPri, AppColors.onPrimaryColor);
    expect(AppColors.dark.onPri, AppColors.onPrimaryColor);
    expect(AppTheme.light.colorScheme.primary, AppColors.primaryColor);
    expect(AppTheme.dark.colorScheme.primary, AppColors.primaryColor);
  });
}
