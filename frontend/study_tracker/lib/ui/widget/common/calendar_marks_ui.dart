// D-day·날짜 항목 표시(issues_1208 L-4, issues_1208b AT-3). D-day 글자를 둘
// 자리가 없는 작은 날짜 칸(연 보기, ∞ 보기)은 아래쪽에 점 하나를 찍고, 날짜
// 항목은 모든 달력에서 오른쪽 위 색 점([DateItemDots]). 길게 누르기(웹은 마우스
// 올리기)로 그날 글자를 보여 준다.
import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../models/app_state.dart';

/// 날짜 칸 아래쪽의 작은 점
class CalendarMarkDot extends StatelessWidget {
  const CalendarMarkDot({super.key, required this.color});

  final Color color;

  static const size = 4.0;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// 그날 표시 글자가 있으면 길게 누르기·마우스 올리기로 보여 준다
class CalendarMarkTooltip extends StatelessWidget {
  const CalendarMarkTooltip({
    super.key,
    required this.marks,
    required this.child,
  });

  final List<String> marks;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      marks.isEmpty ? child : Tooltip(message: marks.join('\n'), child: child);
}

/// 날짜 칸 오른쪽 위의 날짜 항목 색 점(issues_1208b AT-3). 오른쪽 정렬로 첫
/// 항목이 맨 오른쪽, 다음 것이 그 왼쪽에 붙는다. 세 개까지 색 점, 네 개
/// 이상이면 오른쪽 두 자리는 색 점이고 세 번째 자리는 '+'. 점 크기·간격·
/// 여백은 [cellSize]의 비율: 날짜 숫자 자리의 한 변(∞·연 보기는 날짜 칸,
/// 월 보기는 날짜 줄 높이, 주·일 보기는 날짜 동그라미).
class DateItemDots extends StatelessWidget {
  const DateItemDots({
    super.key,
    required this.colors,
    required this.cellSize,
    required this.plusColor,
  });

  /// 그날 항목 색(넣은 순서)
  final List<Color> colors;
  final double cellSize;
  final Color plusColor;

  /// [cellSize]에 대한 점 지름·점 사이·칸 끝 여백 비율
  static const dotRatio = 0.18;
  static const gapRatio = 0.05;
  static const insetRatio = 0.07;

  /// 자리 수(세 번째 자리는 넘치면 '+')
  static const slots = 3;

  /// 오른쪽부터 그릴 자리: 색, 또는 null('+')
  static List<Color?> slotsOf(List<Color> colors) => colors.length <= slots
      ? colors
      : [...colors.take(slots - 1), null];

  /// 칸 끝에서 띄우는 거리(칸 안 Stack의 오른쪽 위에 놓을 때)
  static double insetOf(double cellSize) => cellSize * insetRatio;

  /// 칸 안 Stack의 오른쪽 위에 놓는다
  static Widget positioned({
    Key? key,
    required List<Color> colors,
    required double cellSize,
    required Color plusColor,
  }) => Positioned(
    top: insetOf(cellSize),
    right: insetOf(cellSize),
    child: DateItemDots(
      key: key,
      colors: colors,
      cellSize: cellSize,
      plusColor: plusColor,
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (colors.isEmpty) return const SizedBox.shrink();
    final d = cellSize * dotRatio;
    final gap = cellSize * gapRatio;
    return IgnorePointer(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        // 첫 항목이 맨 오른쪽
        textDirection: TextDirection.rtl,
        children: [
          for (final (i, col) in slotsOf(colors).indexed) ...[
            if (i > 0) SizedBox(width: gap),
            SizedBox(
              key: ValueKey(col == null ? 'item_dot_plus' : 'item_dot_$i'),
              width: d,
              height: d,
              child: col == null
                  ? CustomPaint(painter: _PlusPainter(plusColor))
                  : DecoratedBox(
                      decoration: BoxDecoration(
                        color: col,
                        shape: BoxShape.circle,
                      ),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 하루 [day]의 날짜 항목 색(넣은 순서)
List<Color> dateItemColorsOn(AppState st, int day) => [
  for (final e in st.dateItemsOn(day)) AppColors.parseHex(e.colorHex),
];

/// 점 자리 크기의 '+'(글꼴 크기와 상관없이 자리에 맞춤)
class _PlusPainter extends CustomPainter {
  _PlusPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = size.width * 0.28
      ..strokeCap = StrokeCap.round;
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawLine(c - Offset(r, 0), c + Offset(r, 0), p);
    canvas.drawLine(c - Offset(0, r), c + Offset(0, r), p);
  }

  @override
  bool shouldRepaint(_PlusPainter old) => old.color != color;
}
