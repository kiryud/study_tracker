import 'package:flutter/material.dart';

/// 고정 높이 칸 안의 목록용 Column.
///
/// 자식을 원래 높이로 위에서부터 쌓고, 받은 높이를 넘는 부분은 잘라서 숨긴다.
/// 글자 배율이 커져도 overflow(빨간 줄) 없이 들어가는 만큼만 보인다.
/// 반드시 높이가 정해진 곳(Expanded, SizedBox 등) 안에서 쓴다.
class ClippedColumn extends StatelessWidget {
  const ClippedColumn({
    super.key,
    required this.children,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  final List<Widget> children;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: OverflowBox(
      alignment: Alignment.topLeft,
      minHeight: 0,
      maxHeight: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: crossAxisAlignment,
        children: children,
      ),
    ),
  );
}
