// 고르기 선택 표시 하나(issues_1208b AK·AJ): 고른 항목만 프라임 바탕 + 흰
// 글자·아이콘. 체크 아이콘·굵은 글씨·회색 겹침을 따로 두지 않는다. 내비
// 탭(NavTabBar·NavCapsuleBar)과 같은 모양이다.
import 'package:flutter/material.dart';

import 'app_theme.dart';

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

  /// 칩(ChoiceChip·FilterChip·InputChip): 고른 칩만 프라임 바탕 + 흰 글자,
  /// 체크 표시 없음. 테마에 한 번 넣는다.
  static ChipThemeData chipTheme(AppColors c, {required String fontFamily}) =>
      ChipThemeData(
        selectedColor: fill(c),
        showCheckmark: false,
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.1,
          height: 1.43,
          color: WidgetStateColor.resolveWith(
            (s) => s.contains(WidgetState.selected) ? onFill(c) : c.ink,
          ),
        ),
      );

  /// 나눔 버튼(SegmentedButton): 고른 칸만 프라임 바탕 + 흰 글자·아이콘.
  /// 체크 아이콘은 각 SegmentedButton에서 showSelectedIcon: false로 끈다.
  static SegmentedButtonThemeData segmentedTheme(AppColors c) =>
      SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? fill(c) : null,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? onFill(c) : c.ink,
          ),
          iconColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? onFill(c) : c.ink,
          ),
        ),
      );
}
