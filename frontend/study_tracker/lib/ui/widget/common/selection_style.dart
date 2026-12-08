// 고르기 선택 표시 하나(issues_1208b AK·AJ): 고른 항목만 프라임 바탕 + 흰
// 글자·아이콘. 체크 아이콘·굵은 글씨·회색 겹침을 따로 두지 않는다. 내비
// 탭(NavTabBar·NavCapsuleBar)과 같은 모양이다.
import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';

abstract final class SelectionStyle {
  /// 고른 항목 바탕
  static Color fill(AppColors c) => c.pri;

  /// 고른 항목 글자·아이콘
  static Color onFill(AppColors c) => c.onPri;

  /// 고른 칸 바탕(안 고른 칸은 바탕 없음)
  static Color? background(AppColors c, bool selected) =>
      selected ? fill(c) : null;

  /// 칸 글자 색: 고른 칸 흰색, 안 고른 칸 [unselected]
  static Color foreground(AppColors c, bool selected, Color unselected) =>
      selected ? onFill(c) : unselected;

  /// 메뉴 항목(MenuItemButton 등) 모양: 고른 항목은 프라임 바탕 + 흰 글자,
  /// 눌림·호버 겹침 없음. 안 고른 항목은 보통 글자에 기본 눌림 표시.
  static ButtonStyle menuItem(AppColors c, {required bool selected}) => selected
      ? ButtonStyle(
          backgroundColor: WidgetStatePropertyAll(fill(c)),
          foregroundColor: WidgetStatePropertyAll(onFill(c)),
          iconColor: WidgetStatePropertyAll(onFill(c)),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        )
      : ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(c.ink),
          iconColor: WidgetStatePropertyAll(c.ink),
        );
}
