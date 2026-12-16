import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../app/theme/app_theme.dart';

/// 창 폭 구간. 앱 전체에서 이 정의만 쓴다.
/// - compact  (< 600): 하단 내비 + 상단 미니 내비
/// - medium   (600–839): 왼쪽 서랍/레일
/// - expanded (>= 840): 사이드 패널 동시 표시 가능
enum WindowSize {
  compact,
  medium,
  expanded;

  static const double mediumMin = 600;
  static const double expandedMin = 840;

  /// 앱이 받쳐 주는 최소 폭. 이보다 좁은 창은 가로 스크롤로 받는다.
  static const double minSupportedWidth = 320;

  /// 화면 폭 또는 LayoutBuilder가 준 본문 폭으로 구간을 정한다.
  static WindowSize ofWidth(double width) {
    if (width >= expandedMin) return expanded;
    if (width >= mediumMin) return medium;
    return compact;
  }

  bool get isCompact => this == compact;
  bool get isMedium => this == medium;
  bool get isExpanded => this == expanded;

  /// medium 이상 (compact가 아님)
  bool get atLeastMedium => this != compact;
}

/// 창 높이 구간. 가로로 눕힌 폰처럼 낮은 창은 heightCompact.
enum WindowHeight {
  compact,
  regular;

  /// 이 높이보다 낮으면 heightCompact (Material 3 기준)
  static const double compactMax = 480;

  static WindowHeight ofHeight(double height) =>
      height < compactMax ? compact : regular;

  bool get isCompact => this == compact;
}

/// 앱 셸이 LayoutBuilder로 잰 페이지 본문 폭(레일·서랍 제외)을 아래로 내려 준다.
/// 페이지 안 배치는 [BuildContextExtensions.bodyWindowSize]로 이 값을 쓴다.
class BodyWidthScope extends InheritedWidget {
  const BodyWidthScope({super.key, required this.width, required super.child});

  final double width;

  static double? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BodyWidthScope>()?.width;

  @override
  bool updateShouldNotify(BodyWidthScope oldWidget) => width != oldWidget.width;
}

/// [child]를 LayoutBuilder로 재서 [BodyWidthScope]로 감싼다.
class BodyWidthProvider extends StatelessWidget {
  const BodyWidthProvider({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        BodyWidthScope(width: constraints.maxWidth, child: child),
  );
}

/// 창이 [WindowSize.minSupportedWidth]보다 좁으면 그 폭으로 그리고 가로 스크롤로 받는다.
class MinWidthFrame extends StatelessWidget {
  const MinWidthFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const minW = WindowSize.minSupportedWidth;
      if (constraints.maxWidth >= minW) return child;
      final mq = MediaQuery.of(context);
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: minW,
          height: constraints.maxHeight,
          child: MediaQuery(
            data: mq.copyWith(size: Size(minW, mq.size.height)),
            child: child,
          ),
        ),
      );
    },
  );
}

extension BuildContextExtensions on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;

  Size get screenSize => MediaQuery.sizeOf(this);
  double get screenWidth => screenSize.width;
  double get screenHeight => screenSize.height;

  /// 창 전체 폭 기준 구간. 앱 셸(내비 형태)·창 단위 요소에서만 쓴다.
  /// 페이지 본문 안 배치는 LayoutBuilder 제약으로 [WindowSize.ofWidth]를 쓴다.
  WindowSize get windowSize => WindowSize.ofWidth(screenWidth);

  /// 페이지 본문 폭(셸이 LayoutBuilder로 잰 값). 셸 밖(독립 페이지·시트)에서는 창 폭.
  double get bodyWidth => BodyWidthScope.maybeOf(this) ?? screenWidth;

  /// 페이지 본문 폭 기준 구간.
  WindowSize get bodyWindowSize => WindowSize.ofWidth(bodyWidth);

  /// 창 높이 기준 구간. 가로 폰(heightCompact)이면 타이머를 좌우 비율로 나눈다.
  WindowHeight get windowHeight => WindowHeight.ofHeight(screenHeight);
  bool get isHeightCompact => windowHeight.isCompact;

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

    final isTablet = windowSize.atLeastMedium;
    final c = colors;
    // 태블릿은 왼쪽 아래(페이지와 연결 (최신):129, 목업 12-03 .tablet .snack:
    // left 24, bottom 24). SnackBar의 width는 가운데 정렬이라 쓰지 않고
    // 오른쪽 여백으로 폭 400을 남긴다.
    const tabletWidth = 400.0, tabletInset = 24.0;

    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.ink,
        margin: isTablet
            ? EdgeInsets.fromLTRB(
                tabletInset,
                0,
                math.max(tabletInset, screenWidth - tabletInset - tabletWidth),
                tabletInset,
              )
            : const EdgeInsets.fromLTRB(12, 0, 12, 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        content: Text(
          message,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: c.bg, fontSize: 14),
        ),
        action: (actionLabel != null && onAction != null)
            ? SnackBarAction(
                label: actionLabel,
                textColor: Theme.of(this).brightness == Brightness.dark
                    // 밝은 스낵바(다크 테마)엔 진한 청록, 어두운 스낵바엔 프라임
                    ? const Color(0xFF1B7A9A)
                    : AppColors.primaryColor,
                onPressed: onAction,
              )
            : null,
      ),
    );
  }
}
