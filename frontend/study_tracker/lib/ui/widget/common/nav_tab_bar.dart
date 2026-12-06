import 'package:flutter/material.dart';

import '../../../core/extensions/context_extensions.dart';

/// 내비 탭 항목 하나.
class NavTabItem {
  const NavTabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.dotColor,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// 있으면 아이콘 오른쪽 위에 작은 점(예: 오늘 남은 일)
  final Color? dotColor;
}

/// 앱 공통 내비 탭 줄: 아이콘 위, 이름 아래 작은 글씨.
/// 선택된 항목은 프라임 배경 + onPri(흰색) 아이콘·글자. 밑줄·알약 표시 없음.
/// 트래커 방식 탭, 플래너·리마인더·분석 미니 탭, 하단 내비가 같이 쓴다.
class NavTabBar extends StatelessWidget {
  const NavTabBar({
    super.key,
    required this.items,
    this.height = 58,
    this.iconSize = 20,
    this.labelSize = 11,
    this.background,
    this.topBorder = false,
  });

  final List<NavTabItem> items;
  final double height;
  final double iconSize;
  final double labelSize;
  final Color? background;

  /// true면 위쪽 경계선(하단 내비), false면 아래쪽 경계선(미니 탭)
  final bool topBorder;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: background ?? c.bg,
        border: topBorder
            ? Border(top: BorderSide(color: c.line))
            : Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          for (final it in items)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: NavTabCell(
                  item: it,
                  iconSize: iconSize,
                  labelSize: labelSize,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 탭 칸 하나(선택 배경 포함).
class NavTabCell extends StatelessWidget {
  const NavTabCell({
    super.key,
    required this.item,
    this.iconSize = 20,
    this.labelSize = 11,
  });

  final NavTabItem item;
  final double iconSize;
  final double labelSize;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = item.selected ? c.onPri : c.mute;
    return Semantics(
      selected: item.selected,
      button: true,
      child: Material(
        color: item.selected ? c.pri : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: item.onTap,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(item.icon, size: iconSize, color: fg),
                      if (item.dotColor != null)
                        Positioned(
                          right: -5,
                          top: -2,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: item.dotColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: labelSize,
                      fontWeight: FontWeight.w500,
                      color: fg,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
