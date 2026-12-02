import 'package:flutter/material.dart';
import '../../app/theme/app_theme.dart';

extension BuildContextExtensions on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>() ?? AppColors.light;

  Size get screenSize => MediaQuery.sizeOf(this);
  double get screenWidth => screenSize.width;
  double get screenHeight => screenSize.height;

  /// < 600dp: 스마트폰 세로 화면 / 태블릿 좁은 분할 화면 (하단 내비 + 상단 미니 내비)
  bool get isPhoneLayout => screenWidth < 600;

  /// >= 600dp: 태블릿 / 폴더블 / 스마트폰 가로 화면 (start drawer / rail)
  bool get isTabletLayout => screenWidth >= 600;

  /// >= 840dp: 태블릿 가로 대화면 (사이드 패널 동시 표시 등)
  bool get isExpandedLayout => screenWidth >= 840;

  /// ver.1.0.1 스낵바 규칙:
  /// - 토스트를 쓰지 않고 화면 아래 4초 스낵바로 통일
  /// - 폰: 좌우 여백을 두고 가로로 꽉 차게
  /// - 태블릿: 왼쪽 아래에 고정 폭으로 배치
  /// - '되돌리기' 등 액션 1개 부착 가능
  void showAppSnackBar(
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(this);
    if (messenger == null) return;
    messenger.clearSnackBars();

    final isTablet = isTabletLayout;
    final c = colors;

    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.ink,
        width: isTablet ? 400 : null,
        margin: isTablet
            ? null
            : const EdgeInsets.fromLTRB(12, 0, 12, 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        content: Text(
          message,
          style: TextStyle(color: c.bg, fontSize: 14),
        ),
        action: (actionLabel != null && onAction != null)
            ? SnackBarAction(
                label: actionLabel,
                textColor: Theme.of(this).brightness == Brightness.dark
                    ? const Color(0xFF3150D0)
                    : const Color(0xFFA8C7FF),
                onPressed: onAction,
              )
            : null,
      ),
    );
  }
}
