// 반복 일정·D-day 표시(issues_1208 L-4). 글자를 둘 자리가 없는 작은 날짜 칸
// (연 보기, ∞ 보기)은 점 하나를 찍고, 길게 누르기(웹은 마우스 올리기)로
// 그날 글자를 보여 준다.
import 'package:flutter/material.dart';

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
