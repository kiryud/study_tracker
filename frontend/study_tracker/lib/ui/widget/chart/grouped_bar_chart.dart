import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/extensions/context_extensions.dart';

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
    this.totalValue,
  });

  /// 묶음 아래 짧은 글자(요일). 빈 글자면 그 자리를 비운다.
  final String label;

  /// 범례 맨 앞 글자(고른 날)
  final String title;

  /// 계열 키 → 값
  final Map<String?, double> values;

  /// 아직 오지 않은 날처럼 값이 없는 묶음(바닥선만)
  final bool empty;

  /// 전체 값. 계열끼리 겹치는 몫이 있으면(같은 시간에 두 영역 기록) 계열
  /// 합과 다르므로 따로 받는다. 없으면 계열 합.
  final double? totalValue;

  double get total => totalValue ?? values.values.fold(0.0, (a, b) => a + b);
}

/// 묶음형 세로 막대 그래프(대시보드·분석 공용, issues_1208 D-1).
/// 묶음마다 전체 막대 하나와 계열별 막대를 나란히(쌓지 않음) 놓는다. 막대는
/// 얇고 그래프는 낮다. 범례는 그래프 밖(색 · 이름 · 값 · 비율), 한 줄에 다
/// 안 들어가면 항목 사이에서 줄을 나눈다. 묶음을 누르면 범례가 그 묶음 값으로 바뀐다.
/// 고른 묶음을 표시하는 방법
enum BarSelectionMark {
  /// 묶음 칸 전체에 옅은 바탕(분석 '날짜별 시간')
  tint,

  /// 묶음 폭만큼 기준선을 프라임 색으로(대시보드 일주일 기록, issues_1208b BF)
  baseLine,
}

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
    this.selectionMark = BarSelectionMark.tint,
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

  /// 고른 묶음을 표시하는 방법
  final BarSelectionMark selectionMark;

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
  static const double _legendSpacing = 10;
  static const double _legendRunSpacing = 2;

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
              selectionMark: widget.selectionMark,
              selTint: c.ink.withValues(alpha: 0.06),
              selLine: c.pri,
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
    final legendItems = <(Color?, String)>[
      (null, g.title),
      (
        widget.totalColor,
        '${widget.totalLabel} ${widget.format(total)} · ${pct(total)}',
      ),
      for (final s in widget.series)
        (
          s.color,
          '${s.label} ${widget.format(g.values[s.key] ?? 0)} · ${pct(g.values[s.key] ?? 0)}',
        ),
    ];
    final scaler = MediaQuery.textScalerOf(context);
    final base = DefaultTextStyle.of(context).style;
    TextStyle legendStyle(bool head) => TextStyle(
      fontSize: _legendFont,
      fontWeight: head ? FontWeight.w700 : FontWeight.w400,
      color: c.ink,
    );
    TextPainter paint(String text, TextStyle style) => TextPainter(
      text: TextSpan(text: text, style: base.merge(style)),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    // 범례 항목 폭(점 + 글자). 한 줄에 다 안 들어가면 항목 사이에서 줄을
    // 나눠 모두 보인다(issues_1208 AA). 항목 하나는 늘 한 줄.
    final itemWidths = [
      for (final (i, (color, text)) in legendItems.indexed)
        paint(text, legendStyle(i == 0)).width + (color == null ? 0 : 12),
    ];
    int legendLines(double width) {
      var lines = 1;
      var x = 0.0;
      for (final w in itemWidths) {
        final need = x == 0 ? w : x + _legendSpacing + w;
        if (x > 0 && need > width) {
          lines++;
          x = w;
        } else {
          x = need;
        }
      }
      return lines;
    }

    final legend = Wrap(
      key: const ValueKey('bar_legend'),
      spacing: _legendSpacing,
      runSpacing: _legendRunSpacing,
      children: [
        for (final (i, (color, text)) in legendItems.indexed)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (color != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: legendStyle(i == 0),
                ),
              ),
            ],
          ),
      ],
    );

    if (!widget.expand) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: widget.chartHeight, child: bars),
          if (showLabels) ...[const SizedBox(height: _labelGap), labels],
          const SizedBox(height: _legendGap),
          legend,
        ],
      );
    }

    // 높이가 정해진 칸: 요일·범례 높이를 지금 글자 배율·폭으로 재고 범례가
    // 먼저 자리를 갖는다. 막대는 남는 높이만 쓴다. 그래도 범례가 넘치면
    // 범례만 위아래로 밀어 본다.
    double lineH(double fontSize) =>
        paint('가', TextStyle(fontSize: fontSize)).height;
    return LayoutBuilder(
      builder: (context, cons) {
        final lines = legendLines(cons.maxWidth);
        final labelsH = showLabels ? _labelGap + lineH(_labelFont) : 0.0;
        final legendNeed =
            lines * lineH(_legendFont) + (lines - 1) * _legendRunSpacing;
        final room = math.max(0.0, cons.maxHeight - labelsH - _legendGap);
        final legendH = math.min(legendNeed, room);
        return ClipRect(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: room - legendH, child: bars),
              if (showLabels) ...[const SizedBox(height: _labelGap), labels],
              const SizedBox(height: _legendGap),
              SizedBox(
                height: legendH,
                child: SingleChildScrollView(
                  physics: legendNeed > legendH
                      ? null
                      : const NeverScrollableScrollPhysics(),
                  child: legend,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GroupedBarPainter extends CustomPainter {
  _GroupedBarPainter({
    required this.groups,
    required this.series,
    required this.totalColor,
    required this.selected,
    required this.selectionMark,
    required this.selTint,
    required this.selLine,
    required this.baseLine,
  });

  final List<BarGroup> groups;
  final List<BarSeries> series;
  final Color totalColor;
  final int selected;
  final BarSelectionMark selectionMark;
  final Color selTint;
  final Color selLine;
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
    if (selectionMark == BarSelectionMark.baseLine) {
      canvas.drawLine(
        Offset(selected * gw, h - 0.5),
        Offset((selected + 1) * gw, h - 0.5),
        Paint()
          ..color = selLine
          ..strokeWidth = 1,
      );
    }

    for (final (i, g) in groups.indexed) {
      final x0 = i * gw;
      if (i == selected && selectionMark == BarSelectionMark.tint) {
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
      old.selectionMark != selectionMark ||
      old.selLine != selLine ||
      old.totalColor != totalColor;
}
