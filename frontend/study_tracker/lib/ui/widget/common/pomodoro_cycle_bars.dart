// 나에게 맞추기 포모도로 단계의 안내 그림(issues_1208b AH). 한 사이클만 가로
// 막대 두 줄로 보인다: 휴식 켬은 [집중][휴식](길이는 입력값 비율), 휴식 끔은
// 집중+휴식을 합친 한 칸을 모두 집중 색으로. 색은 설정의 포모도로 색 쌍(메인 =
// 집중, 서브 = 휴식), 막대 폭은 가용 폭의 몫.
import 'package:flutter/material.dart';

import '../../../core/extensions/context_extensions.dart';

class PomodoroCycleBars extends StatelessWidget {
  const PomodoroCycleBars({
    super.key,
    required this.focusMin,
    required this.breakMin,
    required this.main,
    required this.sub,
  }) : assert(focusMin >= 0 && breakMin >= 0);

  final int focusMin;
  final int breakMin;
  final Color main;
  final Color sub;

  /// 줄 이름 칸 : 막대 칸 몫
  static const labelFlex = 1;
  static const barFlex = 3;

  /// 칸 바탕색 위 글자 색(밝은 바탕은 검정, 어두운 바탕은 흰색)
  static Color _onColor(Color bg) =>
      ThemeData.estimateBrightnessForColor(bg) == Brightness.dark
      ? Colors.white
      : Colors.black;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final scaler = MediaQuery.textScalerOf(context);
    // 막대 높이는 글자 한 줄이 들어가는 높이
    final barH = scaler.scale(12) * 2;

    Widget seg(String key, int flex, Color color, String text) => Expanded(
      flex: flex,
      child: Container(
        key: ValueKey(key),
        height: barH,
        alignment: Alignment.center,
        color: color,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: _onColor(color)),
        ),
      ),
    );

    Widget row(String label, List<Widget> segs) => Row(
      children: [
        Expanded(
          flex: labelFlex,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, color: c.mute),
          ),
        ),
        Expanded(
          flex: barFlex,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Row(children: segs),
          ),
        ),
      ],
    );

    final total = focusMin + breakMin;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row('휴식 켬', [
          if (focusMin > 0) seg('cycle_focus', focusMin, main, '$focusMin분'),
          if (breakMin > 0) seg('cycle_break', breakMin, sub, '$breakMin분'),
          if (total == 0) seg('cycle_empty', 1, c.surf2, '0분'),
        ]),
        SizedBox(height: barH / 2),
        row('휴식 끔', [
          seg('cycle_whole', 1, total == 0 ? c.surf2 : main, '$total분'),
        ]),
      ],
    );
  }
}
