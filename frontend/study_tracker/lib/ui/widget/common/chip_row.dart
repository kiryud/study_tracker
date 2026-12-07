import 'package:flutter/widgets.dart';

/// 칩·짧은 항목 묶음을 한 줄로 놓는다. 폭이 모자라면 다음 줄로 내리지 않고
/// 가로로 스크롤한다(CLAUDE.md: 요소를 다음 줄로 내리지 않는다).
class ChipRow extends StatelessWidget {
  const ChipRow({
    super.key,
    required this.children,
    this.spacing = 6,
    this.center = false,
    this.startAtEnd = false,
    this.spread = false,
  }) : assert(!(center && spread), '가운데 정렬과 펼치기는 함께 못 씀');

  final List<Widget> children;
  final double spacing;

  /// true면 남는 폭이 있을 때 가운데 정렬
  final bool center;

  /// true면 넘칠 때 처음에 끝(오른쪽)이 보이게. 경로처럼 마지막이 중요한 줄.
  final bool startAtEnd;

  /// true면 남는 폭이 있을 때 첫 칩은 왼쪽 끝, 마지막 칩은 오른쪽 끝(고르게 펼침)
  final bool spread;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      mainAxisAlignment: spread
          ? MainAxisAlignment.spaceBetween
          : center
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(width: spacing),
          children[i],
        ],
      ],
    );
    return LayoutBuilder(
      builder: (context, cons) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        reverse: startAtEnd,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: cons.hasBoundedWidth ? cons.maxWidth : 0,
          ),
          child: row,
        ),
      ),
    );
  }
}
