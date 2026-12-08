import 'package:flutter/material.dart';

import '../../../core/extensions/context_extensions.dart';
import 'max_lines_formatter.dart';

/// 동기부여 띠의 줄 [index](0부터) 글자 모양. 1줄은 진한 하늘색 강조,
/// 2·3줄은 작고 연하게. 대시보드 띠와 나에게 맞추기 입력 칸이 같이 쓴다.
TextStyle motivationLineStyle(BuildContext context, int index) {
  final c = context.colors;
  return TextStyle(
    fontSize: index == 0 ? 14 : 12,
    color: c.pri.withValues(alpha: index == 0 ? 1.0 : 0.78),
    height: 1.35,
  );
}

/// 대시보드 맨 위 동기부여 띠(최대 3줄, 줄마다 한 줄 + 말줄임)
class MotivationBand extends StatelessWidget {
  const MotivationBand({super.key, required this.quote, this.onTap});

  final String quote;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: c.priC,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final (idx, line) in limitLines(quote).split('\n').indexed)
              Text(
                line,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: motivationLineStyle(context, idx),
              ),
          ],
        ),
      ),
    );
  }
}
