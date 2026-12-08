import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extensions.dart';

/// 영역 관리 구조 편집·기간 템플릿이 함께 쓰는 트리 한 줄
/// (목업 2026-12-03 TreeEdit `.trw`): 들여쓰기 · 손잡이 · 펼침 화살표 · 색 점 ·
/// 이름 · 옆 글자 · 오른쪽 버튼들. 자리와 크기는 크기 구간과 상관없이 같다.
class TreeRow extends StatelessWidget {
  const TreeRow({
    super.key,
    required this.depth,
    required this.color,
    required this.title,
    this.handle,
    this.expanded,
    this.onToggle,
    this.meta,
    this.onTapTitle,
    this.onTapDot,
    this.dotKey,
    this.trailing = const [],
    this.strong = false,
    this.dimmed = false,
  });

  /// 한 단계 들여쓰기(목업 22px)
  static const double indent = 22;
  static const double minHeight = 44;
  static const double handleWidth = 28;
  static const double toggleWidth = 24;

  final int depth;
  final Color color;
  final String title;

  /// 끌기 손잡이 자리. 보통 [grip]을 끌기 감지로 감싸 넣는다(없으면 빈 자리).
  final Widget? handle;

  /// 손잡이 모양(세로 점 여섯 개)
  static Widget grip(BuildContext context) => SizedBox.expand(
    child: Icon(LucideIcons.gripVertical, size: 16, color: context.colors.mute),
  );

  /// 펼침 상태. null이면 펼칠 하위가 없어 화살표 자리만 비운다.
  final bool? expanded;
  final VoidCallback? onToggle;

  /// 이름 옆 흐린 글자(우선순위 n, 하위 n, 적용 중 …)
  final String? meta;
  final VoidCallback? onTapTitle;

  /// 색 점을 누르면(색 바꾸기). 없으면 점은 누를 수 없다.
  final VoidCallback? onTapDot;
  final Key? dotKey;

  /// 오른쪽 버튼들. 글자 버튼은 Flexible로 감싸 넘기면 말줄임된다.
  final List<Widget> trailing;

  /// 영역(루트)처럼 굵게
  final bool strong;

  /// 흐리게(만료된 노드)
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final name = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 14.5,
        fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
        color: dimmed ? c.faint : c.ink,
      ),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: EdgeInsets.only(left: 6 + depth * indent, right: 4),
        child: Row(
          children: [
            SizedBox(width: handleWidth, height: 36, child: handle),
            SizedBox(
              width: toggleWidth,
              height: toggleWidth,
              child: expanded == null
                  ? null
                  : InkResponse(
                      onTap: onToggle,
                      radius: 18,
                      child: Icon(
                        expanded!
                            ? LucideIcons.chevronDown
                            : LucideIcons.chevronRight,
                        size: 16,
                        color: c.mute,
                      ),
                    ),
            ),
            // 색 점 자리(왼쪽 6 + 점 10 + 오른쪽 8). 누를 수 있으면 이 자리
            // 전체가 누르는 곳이다.
            InkResponse(
              key: dotKey,
              onTap: onTapDot,
              radius: 18,
              child: SizedBox(
                width: 24,
                height: 36,
                child: Padding(
                  padding: const EdgeInsets.only(left: 6, right: 8),
                  child: Center(
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: onTapTitle == null
                  ? name
                  : InkWell(
                      onTap: onTapTitle,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: name,
                      ),
                    ),
            ),
            if (meta != null && meta!.isNotEmpty) ...[
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  meta!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: c.mute),
                ),
              ),
            ],
            ...trailing,
          ],
        ),
      ),
    );
  }
}
