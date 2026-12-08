import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/enum/app_enums.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../feature/local/provider/app_state_provider.dart';
import '../../../../models/app_state.dart';
import '../../../../models/app_stats.dart';
import '../../../../models/calendar_entries.dart';
import '../../../../models/domain_models.dart';
import '../../../widget/common/node_color.dart';

/// 간트 보기(issues_1208 F-4): 왼쪽은 노드 줄(영역 머리줄 아래 하위 노드,
/// 모든 단계 접기·펼치기), 오른쪽은 가로 날짜축. 오늘 열을 강조한다.
/// 가로 축척은 툴바의 연·월·주·일 단위(issues_1208 P, [ganttDayWidth]).
///
/// 줄마다 그리는 것:
/// - 노드 기간: 줄 바탕의 옅은 띠(노드 색)
/// - 계획: 기간 계획은 시작~끝 날 막대, 일정식은 그날 하루 막대
/// - 기록: 기록이 있는 날 아래쪽 작은 점
/// 접힌 줄은 하위 노드의 계획·기록까지 모아 그린다.
class GanttView extends ConsumerStatefulWidget {
  const GanttView({
    super.key,
    required this.onTapBar,
    required this.onTapEmptyRowDay,
  });

  final ValueChanged<PlanBar> onTapBar;

  /// 줄(계획을 둘 수 있는 노드)의 빈 날을 누름
  final void Function(String laneId, int day) onTapEmptyRowDay;

  static const double barHeight = 18;
  static const double barGap = 3;
  static const double rowPad = 6;
  static const double indent = 14;

  /// 날짜축을 오늘에서 이보다 멀리 늘리지 않는다(데이터가 아주 멀어도)
  static const int maxDaysBefore = 366;
  static const int maxDaysAfter = 732;

  /// 노드 이름 열 폭(창 크기 구간마다)
  static double nameWidthOf(BuildContext context) =>
      switch (context.bodyWindowSize) {
        .compact => 116,
        .medium => 160,
        .expanded => 200,
      };

  @override
  ConsumerState<GanttView> createState() => _GanttViewState();
}

class _GanttViewState extends ConsumerState<GanttView> {
  final _hBody = ScrollController();
  final _hHead = ScrollController();

  /// 오늘 쪽으로 스크롤한 축척. 축척이 바뀌면 다시 오늘로.
  PlannerUnit? _scrolledUnit;

  /// 막대 안 제목을 쓰는 가장 좁은 폭, 막대의 가장 좁은 폭
  static const double _barTitleMinWidth = 16;
  static const double _barMinWidth = 3;

  @override
  void initState() {
    super.initState();
    _hBody.addListener(() {
      if (_hHead.hasClients && _hHead.offset != _hBody.offset) {
        _hHead.jumpTo(_hBody.offset);
      }
    });
  }

  @override
  void dispose() {
    _hBody.dispose();
    _hHead.dispose();
    super.dispose();
  }

  /// 날짜축: 계획·노드 기간을 모두 담되 오늘에서 너무 멀지 않게
  ({int from, int to}) _range(AppState st, PlannerUnit unit) {
    var (:from, :to) = ganttRange(st);
    for (final n in st.tree.nodes) {
      final p = n.ownPeriod;
      if (p == null || n.hidden) continue;
      from = math.min(from, p.s);
      to = math.max(to, p.e);
    }
    final today = st.todayIndex;
    from = math.max(from, today - GanttView.maxDaysBefore);
    to = math.min(to, today + GanttView.maxDaysAfter);
    return ganttAxisRange(unit, from, to, st.weekStartDay);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final unit = st.ganttUnit;
    final (:from, :to) = _range(st, unit);
    final dayW = ganttDayWidth(unit);
    final totalW = (to - from + 1) * dayW;
    final cells = ganttCells(unit, from, to, st.weekStartDay);
    final groups = ganttGroups(unit, from, to);
    final nameW = GanttView.nameWidthOf(context);
    final scaler = MediaQuery.textScalerOf(context);
    final headH = scaler.scale(11) * 1.4 + scaler.scale(10) * 1.4 + 14;
    final rows = ganttRows(st);
    final items = [for (final r in rows) ganttItemsOf(st, r, st.calendarShow)];
    final tracks = [
      for (final it in items)
        packDayTracks([for (final b in it.bars) (s: b.s, e: b.e)]),
    ];
    final rowHeights = [
      for (final t in tracks)
        () {
          final n = t.isEmpty ? 1 : t.reduce(math.max) + 1;
          return GanttView.rowPad * 2 +
              n * GanttView.barHeight +
              (n - 1) * GanttView.barGap;
        }(),
    ];

    if (_scrolledUnit != unit) {
      _scrolledUnit = unit;
      // 오늘 칸 첫머리가 보이는 폭의 1/4 자리에 오게(축척과 상관없이)
      final today = cells.firstWhere((x) => x.e >= st.todayIndex);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_hBody.hasClients) return;
        final p = _hBody.position;
        final x = (today.s - from) * dayW - p.viewportDimension / 4;
        _hBody.jumpTo(x.clamp(0.0, p.maxScrollExtent));
      });
    }

    final names = Column(
      children: [
        for (final (i, r) in rows.indexed)
          _nameCell(c, st, notifier, r, rowHeights[i]),
      ],
    );

    final timeline = SizedBox(
      width: totalW,
      child: Column(
        children: [
          for (final (i, r) in rows.indexed)
            _timelineRow(
              c,
              st,
              r,
              items[i],
              tracks[i],
              rowHeights[i],
              from,
              totalW,
              dayW,
              cells,
            ),
        ],
      ),
    );

    return Column(
      children: [
        // 날짜 머리(가로는 본문과 함께 움직임)
        Container(
          height: headH,
          decoration: BoxDecoration(
            color: c.surf,
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              Container(
                width: nameW,
                decoration: BoxDecoration(
                  border: Border(right: BorderSide(color: c.line)),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _hHead,
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  child: CustomPaint(
                    size: Size(totalW, headH),
                    painter: _DateHeaderPainter(
                      scroll: _hBody,
                      from: from,
                      today: st.todayIndex,
                      dayWidth: dayW,
                      groups: groups,
                      cells: cells,
                      ink: c.ink,
                      mute: c.mute,
                      todayFill: c.pri,
                      onToday: c.onPri,
                      line: c.line,
                      textScaler: scaler,
                      red: c.redDay,
                      // 빨간 날은 하루 한 칸일 때만
                      redCells: {
                        if (unit == .day)
                          for (final x in cells)
                            if (st.isRedDay(x.s)) x.s,
                      },
                      mark: c.pri,
                      markCells: {
                        for (final x in cells)
                          for (var d = x.s; d <= x.e; d++)
                            if (st.marksOn(d).isNotEmpty) x.s,
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: rows.isEmpty
              ? const SizedBox.shrink()
              : SingleChildScrollView(
                  key: const ValueKey('gantt_vscroll'),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: nameW, child: names),
                      Expanded(
                        child: SingleChildScrollView(
                          key: const ValueKey('gantt_hscroll'),
                          controller: _hBody,
                          scrollDirection: Axis.horizontal,
                          child: timeline,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _nameCell(
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
    GanttRow r,
    double height,
  ) {
    final color = nodeDotColor(st, r.node.id) ?? c.mute;
    final isArea = r.depth == 0;
    return Container(
      key: ValueKey('gantt_name_${r.node.id}'),
      height: height,
      padding: EdgeInsets.only(left: 4 + r.depth * GanttView.indent, right: 4),
      decoration: BoxDecoration(
        color: isArea ? c.surf : c.bg,
        border: Border(
          right: BorderSide(color: c.line),
          bottom: BorderSide(color: c.line),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: r.hasKids
                ? InkWell(
                    key: ValueKey('gantt_toggle_${r.node.id}'),
                    onTap: () => notifier.toggleGanttOpen(r.node.id),
                    child: Icon(
                      r.open
                          ? LucideIcons.chevronDown
                          : LucideIcons.chevronRight,
                      size: 15,
                      color: c.mute,
                    ),
                  )
                : null,
          ),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              r.node.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isArea ? FontWeight.w700 : FontWeight.w500,
                color: c.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timelineRow(
    AppColors c,
    AppState st,
    GanttRow r,
    ({List<GanttBar> bars, Set<int> recordDays}) it,
    List<int> tracks,
    double height,
    int from,
    double totalW,
    double dayW,
    List<GanttCell> cells,
  ) {
    final nodeColor = nodeDotColor(st, r.node.id) ?? c.mute;
    final canPlan = st.laneById(r.node.id) != null;
    return SizedBox(
      key: ValueKey('gantt_row_${r.node.id}'),
      width: totalW,
      height: height,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: canPlan
                  ? (d) => widget.onTapEmptyRowDay(
                      r.node.id,
                      from + (d.localPosition.dx / dayW).floor(),
                    )
                  : null,
              child: CustomPaint(
                painter: _RowBackgroundPainter(
                  from: from,
                  today: st.todayIndex,
                  dayWidth: dayW,
                  cellStarts: [for (final x in cells.skip(1)) x.s],
                  period: r.node.ownPeriod,
                  periodColor: nodeColor.withValues(alpha: 0.12),
                  todayColor: c.pri.withValues(alpha: 0.08),
                  line: c.line,
                  area: r.depth == 0 ? c.surf : null,
                ),
              ),
            ),
          ),
          for (final (i, b) in it.bars.indexed)
            () {
              final w = math.max((b.e - b.s + 1) * dayW - 2, _barMinWidth);
              return Positioned(
                key: ValueKey('gantt_bar_${b.id}'),
                left: (b.s - from) * dayW + 1,
                width: w,
                top:
                    GanttView.rowPad +
                    tracks[i] * (GanttView.barHeight + GanttView.barGap),
                height: GanttView.barHeight,
                child: _bar(c, st, b, showTitle: w >= _barTitleMinWidth),
              );
            }(),
          // 기록이 있는 칸(하루 한 칸이면 그날)마다 점 하나
          for (final x in cells)
            if (it.recordDays.any((d) => d >= x.s && d <= x.e))
              Positioned(
                key: ValueKey('gantt_rec_${r.node.id}_${x.s}'),
                left: ((x.s + x.e + 1) / 2 - from) * dayW - 3,
                top: height - 8,
                width: 6,
                height: 6,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: nodeColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _bar(AppColors c, AppState st, GanttBar b, {required bool showTitle}) {
    final color = nodeDotColor(st, b.nodeId) ?? c.amber;
    final bar = b.source == .bar
        ? st.bars.where((x) => x.id == b.id).firstOrNull
        : null;
    return GestureDetector(
      onTap: bar == null ? null : () => widget.onTapBar(bar),
      child: Container(
        padding: showTitle
            ? const EdgeInsets.symmetric(horizontal: 4)
            : EdgeInsets.zero,
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.28),
          border: Border.all(color: color.withValues(alpha: 0.8)),
          borderRadius: BorderRadius.circular(showTitle ? 4 : 1),
        ),
        child: showTitle
            ? Text(
                b.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10, color: c.ink, height: 1.2),
              )
            : null,
      ),
    );
  }
}

/// 날짜 머리: 위 줄은 묶음(일·주는 달, 월·연은 해), 아래 줄은 단위 한 칸
/// (날짜·주 첫날·달). 오늘이 든 칸은 채운다. 묶음 이름은 보이는 왼쪽 끝에
/// 붙어 있다가 다음 묶음 이름에 밀려난다. 칸이 글자보다 좁으면 글자는 뺀다.
class _DateHeaderPainter extends CustomPainter {
  _DateHeaderPainter({
    required this.scroll,
    required this.from,
    required this.today,
    required this.dayWidth,
    required this.groups,
    required this.cells,
    required this.ink,
    required this.mute,
    required this.todayFill,
    required this.onToday,
    required this.line,
    required this.textScaler,
    required this.red,
    required this.redCells,
    required this.mark,
    required this.markCells,
  }) : super(repaint: scroll);

  /// 본문 가로 스크롤(묶음 이름을 보이는 왼쪽 끝에 붙이려고)
  final ScrollController scroll;
  final int from;
  final int today;
  final double dayWidth;
  final List<GanttCell> groups;
  final List<GanttCell> cells;
  final Color ink;
  final Color mute;
  final Color todayFill;
  final Color onToday;
  final Color line;
  final TextScaler textScaler;

  /// 빨간 날 글자 색과 그 칸들(칸 첫날, 플래너 디자인 설정)
  final Color red;
  final Set<int> redCells;

  /// 반복 일정·D-day가 든 칸(칸 첫날, 글자 아래 점)
  final Color mark;
  final Set<int> markCells;

  TextPainter _tp(String s, double size, Color color, {bool bold = false}) =>
      TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(
            fontSize: size,
            color: color,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();

  double _x(int day) => (day - from) * dayWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final groupH = textScaler.scale(11) * 1.4 + 6;
    final linePaint = Paint()
      ..color = line
      ..strokeWidth = 1;
    final faint = Paint()
      ..color = line.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    final left = scroll.hasClients ? scroll.offset : 0.0;
    for (final (i, g) in groups.indexed) {
      final x0 = _x(g.s);
      final x1 = _x(g.e + 1);
      if (x1 <= left) continue;
      final tp = _tp(g.label, 11, ink, bold: true);
      if (i > 0) canvas.drawLine(Offset(x0, 0), Offset(x0, groupH), linePaint);
      if (tp.width + 8 > x1 - x0) continue;
      final x = math.min(math.max(x0, left) + 4, x1 - tp.width - 4);
      tp.paint(canvas, Offset(math.max(x0 + 4, x), (groupH - tp.height) / 2));
    }
    for (final (i, cell) in cells.indexed) {
      final x0 = _x(cell.s);
      final w = _x(cell.e + 1) - x0;
      final isToday = today >= cell.s && today <= cell.e;
      if (isToday) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              x0 + 1,
              groupH,
              math.max(w - 2, 2),
              size.height - groupH - 3,
            ),
            const Radius.circular(6),
          ),
          Paint()..color = todayFill,
        );
      }
      if (i > 0 && w > dayWidth) {
        canvas.drawLine(Offset(x0, groupH), Offset(x0, size.height), faint);
      }
      final tp = _tp(
        cell.label,
        10,
        isToday ? onToday : (redCells.contains(cell.s) ? red : ink),
        bold: isToday,
      );
      if (tp.width <= w - 2) {
        tp.paint(
          canvas,
          Offset(
            x0 + (w - tp.width) / 2,
            groupH + (size.height - groupH - tp.height) / 2 - 1,
          ),
        );
      }
      if (markCells.contains(cell.s)) {
        canvas.drawCircle(
          Offset(x0 + w / 2, size.height - 5),
          2,
          Paint()..color = isToday ? onToday : mark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DateHeaderPainter old) =>
      old.from != from ||
      old.today != today ||
      old.dayWidth != dayWidth ||
      !listEquals(old.cells, cells) ||
      !listEquals(old.groups, groups) ||
      old.ink != ink ||
      old.red != red ||
      !setEquals(old.redCells, redCells) ||
      old.mark != mark ||
      !setEquals(old.markCells, markCells) ||
      old.textScaler != textScaler;
}

/// 간트 줄 바탕: 칸 경계 세로선, 오늘 열, 노드 기간 띠
class _RowBackgroundPainter extends CustomPainter {
  _RowBackgroundPainter({
    required this.from,
    required this.today,
    required this.dayWidth,
    required this.cellStarts,
    required this.period,
    required this.periodColor,
    required this.todayColor,
    required this.line,
    this.area,
  });

  /// 오늘 열의 가장 좁은 폭(연 축척에서도 보이게)
  static const double _todayMinWidth = 2;

  final int from;
  final int today;
  final double dayWidth;

  /// 첫 칸을 뺀 칸들의 첫날(세로선 자리)
  final List<int> cellStarts;
  final ({int s, int e})? period;
  final Color periodColor;
  final Color todayColor;
  final Color line;
  final Color? area;

  @override
  void paint(Canvas canvas, Size size) {
    if (area case final fill?) {
      canvas.drawRect(Offset.zero & size, Paint()..color = fill);
    }
    final p = period;
    if (p != null) {
      canvas.drawRect(
        Rect.fromLTRB(
          (p.s - from) * dayWidth,
          0,
          (p.e - from + 1) * dayWidth,
          size.height,
        ),
        Paint()..color = periodColor,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(
        (today - from) * dayWidth,
        0,
        math.max(dayWidth, _todayMinWidth),
        size.height,
      ),
      Paint()..color = todayColor,
    );
    final faint = Paint()
      ..color = line.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    for (final d in cellStarts) {
      final x = (d - from) * dayWidth;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), faint);
    }
    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      Paint()
        ..color = line
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _RowBackgroundPainter old) =>
      old.from != from ||
      old.today != today ||
      old.dayWidth != dayWidth ||
      !listEquals(old.cellStarts, cellStarts) ||
      old.period != period ||
      old.periodColor != periodColor ||
      old.area != area;
}
