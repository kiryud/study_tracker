// 좌측 내비(서랍·레일)와 ☰ 전체 메뉴가 같이 쓰는 줄(issues_1208 Q).
// 큰 항목 줄([NavDrawerRow])과 하위 항목 줄([NavDrawerSubRow])의 모양(줄 높이,
// 아이콘, 들여쓰기, 선택 표시, 펼치기 표시)은 여기 한 곳에서만 정한다.
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/extensions/context_extensions.dart';

/// 큰 항목 줄: [아이콘] [이름] [펼치기 ›/⌄]. 선택하면 줄을 프라임 색으로
/// 채우고 아이콘·글자는 흰색. [collapsed]면 아이콘만(레일).
class NavDrawerRow extends StatelessWidget {
  const NavDrawerRow({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.collapsed = false,
    this.expanded,
    this.onToggleExpand,
  }) : assert(
         (expanded == null) == (onToggleExpand == null),
         '펼치기 표시는 펼침 상태와 누를 동작이 함께 있어야 한다',
       );

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// 레일(접힌 서랍): 아이콘만
  final bool collapsed;

  /// 하위 항목 펼침 상태. null이면 펼치기 표시가 없다.
  final bool? expanded;
  final VoidCallback? onToggleExpand;

  // 줄 치수(가로 폰 서랍 폭 계산과 같이 쓴다)
  static const double height = 48;
  static const double outerPad = 8; // 선택 배경과 서랍 가장자리 사이
  static const double iconW = 44;
  static const double iconGap = 4;
  static const double chevronW = 40;
  static const double labelSize = 15;
  static const double iconSize = 22;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = selected ? c.onPri : c.ink;
    if (collapsed) {
      return SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.only(left: outerPad),
          child: Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Container(
                width: iconW,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? c.pri : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: iconSize, color: fg),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: outerPad),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: selected ? c.pri : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              SizedBox(
                width: iconW,
                child: Center(
                  child: Icon(icon, size: iconSize, color: fg),
                ),
              ),
              const SizedBox(width: iconGap),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: labelSize,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: fg,
                  ),
                ),
              ),
              if (expanded case final open?)
                SizedBox(
                  width: chevronW,
                  child: IconButton(
                    key: ValueKey('nav_expand_$label'),
                    visualDensity: VisualDensity.compact,
                    onPressed: onToggleExpand,
                    icon: Icon(
                      open ? LucideIcons.chevronDown : LucideIcons.chevronRight,
                      size: 18,
                      color: selected ? c.onPri : c.mute,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 하위 항목 줄. 선택 표시는 글자를 감싼 알약만 칠하고 들여쓰기 빈자리는
/// 칠하지 않아 안쪽 항목임이 드러난다. 누르는 범위는 줄 전체, 물결은 알약
/// 안에만.
class NavDrawerSubRow extends StatelessWidget {
  const NavDrawerSubRow({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  static const double height = 38;

  /// 글자 시작 들여쓰기(큰 항목 아이콘 칸 + 간격 = 글자 시작과 같음)
  static const double indent = NavDrawerRow.iconW + NavDrawerRow.iconGap;

  /// 선택 알약 좌우 여백. 글자는 들여쓰기 끝에 그대로.
  static const double pillPad = 6;
  static const double labelSize = 14;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: NavDrawerRow.outerPad),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.only(left: indent - pillPad),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Material(
                key: ValueKey('sub_row_pill_$label'),
                color: selected ? c.pri : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onTap,
                  // alignment를 준 Container는 폭을 꽉 채우므로
                  // Align(widthFactor: 1)로 글자 폭만
                  child: Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: pillPad),
                    child: Align(
                      widthFactor: 1,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: labelSize,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: selected ? c.onPri : c.mute,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
