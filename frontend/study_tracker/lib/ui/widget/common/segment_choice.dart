// 한 줄 칸 고르기(issues_1208b AT). 테두리 상자를 같은 폭으로 나누고, 고른 칸은
// 프라임 바탕 + 흰 글자. 빨간 날 표시 방법·D-day 방향이 같이 쓴다.
import 'package:flutter/material.dart';

import '../../../core/extensions/context_extensions.dart';
import '../../../app/theme/selection_style.dart';

class SegmentChoice<T> extends StatelessWidget {
  const SegmentChoice({
    super.key,
    required this.choices,
    required this.value,
    required this.onTap,
    this.keyOf,
  }) : assert(choices.length > 1, '칸이 둘 이상');

  /// (값, 글자) 칸들(왼쪽부터)
  final List<(T, String)> choices;
  final T value;

  /// 칸을 눌렀을 때(이미 고른 칸도 알린다: 직접 고른 색처럼 다시 여는 칸)
  final ValueChanged<T> onTap;

  /// 칸 키(테스트)
  final Key Function(T value)? keyOf;

  static const double height = 34;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: height,
      decoration: BoxDecoration(
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          for (final (v, text) in choices)
            Expanded(
              child: Material(
                color:
                    SelectionStyle.background(c, v == value) ??
                    Colors.transparent,
                child: InkWell(
                  key: keyOf?.call(v),
                  onTap: () => onTap(v),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: SelectionStyle.foreground(
                            c,
                            v == value,
                            c.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
