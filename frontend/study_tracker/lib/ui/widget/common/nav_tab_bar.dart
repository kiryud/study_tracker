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
    this.iconBuilder,
  });

  final IconData icon;

  /// 있으면 [icon] 대신 이것으로 그린다(색을 받아서). 예: LED 숫자 아이콘
  final Widget Function(Color color)? iconBuilder;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// 있으면 아이콘 오른쪽 위에 작은 점(예: 오늘 남은 일)
  final Color? dotColor;
}

/// 앱 공통 내비 탭 줄: 아이콘 위, 이름 아래 작은 글씨.
/// 선택된 항목은 프라임 배경 + onPri(흰색) 아이콘·글자. 밑줄·알약 표시 없음.
/// 하단 내비가 쓴다. 페이지 안 미니 탭은 [NavCapsuleBar].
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

/// 페이지 안 미니 탭: 본문 위에 뜬 작은 캡슐.
/// 칸마다 아이콘과 이름을 한 줄로, 선택 칸은 프라임 배경 + onPri 아이콘·글자.
/// 트래커·플래너·분석(폰) 하위 페이지, 리마인더 갈래, 타이머 방식 전환이 같이 쓴다.
/// 하단 내비는 [NavTabBar].
class NavCapsuleBar extends StatelessWidget {
  const NavCapsuleBar({super.key, required this.items, this.iconOnly = false});

  final List<NavTabItem> items;

  /// true면 칸에 아이콘만(이름은 툴팁·접근성 이름으로). 칸이 좁아진다.
  final bool iconOnly;

  /// 캡슐 높이
  static const double capsuleHeight = 34;

  /// 캡슐이 차지하는 줄 높이(위아래 여백 포함)
  static const double zoneHeight = 46;

  /// 칸 하나의 최대 폭. 넓은 창에서도 캡슐이 길게 늘어나지 않게.
  static const double _maxCellWidth = 124;

  /// 아이콘만 있는 칸의 폭
  static const double _iconCellWidth = 56;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: zoneHeight,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = (box.maxWidth - 24).clamp(
            0.0,
            (iconOnly ? _iconCellWidth : _maxCellWidth) * items.length,
          );
          return Center(
            child: Container(
              width: w,
              height: capsuleHeight,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: c.surf,
                borderRadius: BorderRadius.circular(capsuleHeight / 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F000000),
                    blurRadius: 10,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              // 선택 칸이 캡슐 높이를 꽉 채우게(바깥과 안쪽 사이 빈틈 없음)
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final it in items)
                    Expanded(
                      child: NavTabCell(
                        item: it,
                        iconSize: 15,
                        labelSize: 12.5,
                        inline: true,
                        iconOnly: iconOnly,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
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
    this.inline = false,
    this.iconOnly = false,
  });

  final NavTabItem item;
  final double iconSize;
  final double labelSize;

  /// true면 아이콘 옆에 이름(캡슐 미니 탭), false면 아이콘 위·이름 아래
  final bool inline;

  /// true면 아이콘만(이름은 툴팁·접근성 이름). [inline]일 때만 쓴다.
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = item.selected ? c.onPri : c.mute;
    final icon = Stack(
      clipBehavior: Clip.none,
      children: [
        item.iconBuilder?.call(fg) ?? Icon(item.icon, size: iconSize, color: fg),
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
    );
    if (inline && iconOnly) {
      return Tooltip(
        message: item.label,
        child: Semantics(
          selected: item.selected,
          button: true,
          label: item.label,
          child: Material(
            color: item.selected ? c.pri : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            clipBehavior: Clip.antiAlias,
            child: InkWell(onTap: item.onTap, child: Center(child: icon)),
          ),
        ),
      );
    }
    if (inline) {
      return Semantics(
        selected: item.selected,
        button: true,
        child: Material(
          color: item.selected ? c.pri : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: item.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  icon,
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: labelSize,
                        fontWeight: FontWeight.w600,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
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
                  icon,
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
