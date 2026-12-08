import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../widget/common/clipped_column.dart';

// 주·일·월 보기 공용 카드·칩(issues_1208 F). 보이는 것은 제목·시각·노드 색
// 뿐이다. 계획은 테두리(바탕 흰색), 기록은 노드 색 옅은 채움으로 구분한다.

BoxDecoration _decoration(BuildContext context, Color color, bool isPlan) {
  final c = context.colors;
  return isPlan
      ? BoxDecoration(
          color: c.bg,
          border: Border.all(color: color.withValues(alpha: 0.75)),
          borderRadius: BorderRadius.circular(4),
        )
      : BoxDecoration(
          color: color.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(4),
        );
}

/// 왼쪽 색 띠
Widget _strip(Color color) => Container(
  width: 3,
  decoration: BoxDecoration(
    color: color,
    borderRadius: const BorderRadius.horizontal(left: Radius.circular(4)),
  ),
);

/// 시간 칸 위 카드(주·일 보기). 높이는 시간 길이라 넘치는 줄은 잘라 숨긴다.
class CalendarCard extends StatelessWidget {
  const CalendarCard({
    super.key,
    required this.title,
    required this.timeText,
    required this.color,
    required this.isPlan,
    required this.onTap,
  });

  final String title;
  final String timeText;
  final Color color;
  final bool isPlan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.hardEdge,
        decoration: _decoration(context, color, isPlan),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _strip(color),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 1, 3, 1),
                child: ClippedColumn(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                    Text(
                      timeText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 9.5, color: c.mute),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 한 줄 칩(종일 줄·월 보기): [timeText]가 있으면 '시각 제목'. [recorded]면
/// 이은 기록이 있다는 표시(체크)를 오른쪽에.
class CalendarChip extends StatelessWidget {
  const CalendarChip({
    super.key,
    required this.title,
    required this.color,
    required this.isPlan,
    this.timeText,
    this.recorded = false,
    this.onTap,
  });

  final String title;
  final Color color;
  final bool isPlan;
  final String? timeText;
  final bool recorded;
  final VoidCallback? onTap;

  static const double fontSize = 10;

  /// 칩 높이(지금 글자 배율에서 한 줄 + 위아래 여백)
  static double heightOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(fontSize) * 1.4 + 4;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = TextStyle(fontSize: fontSize, color: c.ink, height: 1.2);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: heightOf(context),
        clipBehavior: Clip.hardEdge,
        decoration: _decoration(context, color, isPlan),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _strip(color),
            const SizedBox(width: 3),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text.rich(
                  TextSpan(
                    children: [
                      if (timeText != null)
                        TextSpan(
                          text: '$timeText ',
                          style: TextStyle(color: c.mute),
                        ),
                      TextSpan(text: title),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
            ),
            if (recorded)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Icon(
                  LucideIcons.check,
                  key: const ValueKey('chip_recorded'),
                  size: fontSize + 1,
                  color: c.rec,
                ),
              ),
            const SizedBox(width: 2),
          ],
        ),
      ),
    );
  }
}

/// 넘친 항목 수 칩('+N'). 누르면 그날 전체(일 보기).
class CalendarMoreChip extends StatelessWidget {
  const CalendarMoreChip({super.key, required this.count, required this.onTap})
    : assert(count > 0);

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: CalendarChip.heightOf(context),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: c.surf2,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          '+$count',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: CalendarChip.fontSize,
            fontWeight: FontWeight.w700,
            color: c.mute,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}
