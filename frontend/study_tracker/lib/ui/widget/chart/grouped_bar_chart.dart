import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/extensions/context_extensions.dart';
import '../common/chip_row.dart';

/// 막대 계열 하나(영역 등). [key]는 [BarGroup.values]의 키.
class BarSeries {
  const BarSeries({
    required this.key,
    required this.label,
    required this.color,
  });

  final String? key;
  final String label;
  final Color color;
}

/// 막대 묶음 하나(보통 하루)
class BarGroup {
  const BarGroup({
    required this.label,
    required this.title,
    required this.values,
    this.empty = false,
  });

  /// 묶음 아래 짧은 글자(요일). 빈 글자면 그 자리를 비운다.
  final String label;

  /// 범례 맨 앞 글자(고른 날)
  final String title;

  /// 계열 키 → 값
  final Map<String?, double> values;

  /// 아직 오지 않은 날처럼 값이 없는 묶음(바닥선만)
  final bool empty;

  double get total => values.values.fold(0.0, (a, b) => a + b);
}

/// 묶음형 세로 막대 그래프(대시보드·분석 공용, issues_1208 D-1).
/// 묶음마다 전체 막대 하나와 계열별 막대를 나란히(쌓지 않음) 놓는다. 막대는
/// 얇고 그래프는 낮다. 범례는 그래프 밖 한 줄([ChipRow]): 색 · 이름 · 값 ·
/// 비율. 묶음을 누르면 범례가 그 묶음 값으로 바뀐다.
class GroupedBarChart extends StatefulWidget {
  const GroupedBarChart({
    super.key,
    required this.groups,
    required this.series,
    required this.totalLabel,
    required this.totalColor,
    required this.initialGroup,
    required this.format,
    this.chartHeight = 64,
    this.expand = false,
  }) : assert(groups.length > 0),
       assert(initialGroup >= 0 && initialGroup < groups.length);

  final List<BarGroup> groups;
  final List<BarSeries> series;
  final String totalLabel;
  final Color totalColor;

  /// 처음 고른 묶음(보통 오늘)
  final int initialGroup;

  /// 값 → 글자(예: 분 → '1시간 20분')
  final String Function(double value) format;

  /// 막대 영역 높이([expand]가 false일 때)
  final double chartHeight;

  /// true면 막대 영역이 남는 높이를 모두 쓴다(높이가 정해진 카드 안)
  final bool expand;

  /// 막대 가장 굵기·막대 사이
  static const double maxBarWidth = 6;
  static const double barGap = 1;

  /// 계열 막대를 다 놓기엔 묶음이 좁을 때 전체 막대만 그리는 기준 굵기
  static const double minBarWidth = 1.5;

  @override
  State<GroupedBarChart> createState() => _GroupedBarChartState();
}

class _GroupedBarChartState extends State<GroupedBarChart> {
  static const double _labelFont = 10;
  static const double _legendFont = 11;
  static const double _labelGap = 2;
  static const double _legendGap = 4;

  late int _sel = widget.initialGroup;

  @override
  void didUpdateWidget(covariant GroupedBarChart old) {
    super.didUpdateWidget(old);
    if (old.initialGroup != widget.initialGroup ||
        old.groups.length != widget.groups.length ||
        _sel >= widget.groups.length) {
      _sel = widget.initialGroup;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final groups = widget.groups;
    final showLabels = groups.any((g) => g.label.isNotEmpty);

    final bars = LayoutBuilder(
      builder: (context, cons) {
        final gw = cons.maxWidth / groups.length;
        return GestureDetector(
          key: const ValueKey('bar_chart_area'),
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => setState(
            () => _sel = (d.localPosition.dx / gw).floor().clamp(
              0,
              groups.length - 1,
            ),
          ),
          child: CustomPaint(
            size: Size(cons.maxWidth, cons.maxHeight),
            painter: _GroupedBarPainter(
              groups: groups,
              series: widget.series,
              totalColor: widget.totalColor,
              selected: _sel,
              selTint: c.ink.withValues(alpha: 0.06),
              baseLine: c.line,
            ),
          ),
        );
      },
    );

    final labels = Row(
      children: [
        for (final (i, g) in groups.indexed)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _sel = i),
              child: Text(
                g.label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: _labelFont,
                  fontWeight: i == _sel ? FontWeight.w700 : FontWeight.w400,
                  color: i == _sel ? c.ink : c.mute,
                ),
              ),
            ),
          ),
      ],
    );

    final g = groups[_sel];
    final total = g.total;
    String pct(double v) => '${total <= 0 ? 0 : (v / total * 100).round()}%';
    Widget item(Color color, String label, double v) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          '$label ${widget.format(v)} · ${pct(v)}',
          maxLines: 1,
          style: TextStyle(fontSize: _legendFont, color: c.ink),
        ),
      ],
    );
    final legend = ChipRow(
      key: const ValueKey('bar_legend'),
      spacing: 10,
      children: [
        Text(
          g.title,
          maxLines: 1,
          style: TextStyle(
            fontSize: _legendFont,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        item(widget.totalColor, widget.totalLabel, total),
        for (final s in widget.series)
          item(s.color, s.label, g.values[s.key] ?? 0),
      ],
    );

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (widget.expand)
          Expanded(child: bars)
        else
          SizedBox(height: widget.chartHeight, child: bars),
        if (showLabels) ...[const SizedBox(height: _labelGap), labels],
        const SizedBox(height: _legendGap),
        legend,
      ],
    );
    if (!widget.expand) return column;

    // 높이가 정해진 칸: 요일·범례 높이를 지금 글자 배율로 재고 막대는 남는
    // 높이만 쓴다. 칸이 그보다도 낮으면 넘치는 아래쪽을 잘라 숨긴다.
    final scaler = MediaQuery.textScalerOf(context);
    final base = DefaultTextStyle.of(context).style;
    double lineH(double fontSize) => (TextPainter(
      text: TextSpan(
        text: '가',
        style: base.merge(TextStyle(fontSize: fontSize)),
      ),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout()).height;
    final fixed =
        (showLabels ? _labelGap + lineH(_labelFont) : 0) +
        _legendGap +
        lineH(_legendFont);
    return LayoutBuilder(
      builder: (context, cons) => ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: cons.maxHeight,
          maxHeight: math.max(cons.maxHeight, fixed),
          child: column,
        ),
      ),
    );
  }
}

class _GroupedBarPainter extends CustomPainter {
  _GroupedBarPainter({
    required this.groups,
    required this.series,
    required this.totalColor,
    required this.selected,
    required this.selTint,
    required this.baseLine,
  });

  final List<BarGroup> groups;
  final List<BarSeries> series;
  final Color totalColor;
  final int selected;
  final Color selTint;
  final Color baseLine;

  @override
  void paint(Canvas canvas, Size size) {
    final gw = size.width / groups.length;
    final h = size.height;
    final maxV = groups.fold(0.0, (m, g) => math.max(m, g.total));
    final pad = (gw * 0.12).clamp(1.0, 6.0);
    final inner = math.max(0.0, gw - 2 * pad);
    final n = 1 + series.length;
    var bw = math.min(
      GroupedBarChart.maxBarWidth,
      (inner - (n - 1) * GroupedBarChart.barGap) / n,
    );
    final onlyTotal = bw < GroupedBarChart.minBarWidth;
    if (onlyTotal) bw = math.min(GroupedBarChart.maxBarWidth, inner);

    canvas.drawLine(
      Offset(0, h - 0.5),
      Offset(size.width, h - 0.5),
      Paint()
        ..color = baseLine
        ..strokeWidth = 1,
    );

    for (final (i, g) in groups.indexed) {
      final x0 = i * gw;
      if (i == selected) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x0, 0, gw, h),
            const Radius.circular(4),
          ),
          Paint()..color = selTint,
        );
      }
      if (g.empty || maxV <= 0) continue;
      final bars = <(double, Color)>[
        (g.total, totalColor),
        if (!onlyTotal)
          for (final s in series) (g.values[s.key] ?? 0, s.color),
      ];
      final used =
          bars.length * bw + (bars.length - 1) * GroupedBarChart.barGap;
      var x = x0 + (gw - used) / 2;
      for (final (v, color) in bars) {
        if (v > 0) {
          final bh = math.max(1.5, v / maxV * (h - 1));
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              Rect.fromLTWH(x, h - 1 - bh, bw, bh),
              topLeft: const Radius.circular(1.5),
              topRight: const Radius.circular(1.5),
            ),
            Paint()..color = color,
          );
        }
        x += bw + GroupedBarChart.barGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GroupedBarPainter old) =>
      old.groups != groups ||
      old.series != series ||
      old.selected != selected ||
      old.totalColor != totalColor;
}
