import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/utils/new_id.dart';
import '../../../../core/utils/study_date_utils.dart';
import '../../../../feature/local/provider/app_state_provider.dart';
import '../../../../models/app_state.dart';
import '../../../../models/calendar_entries.dart';
import '../../../../models/day_window.dart';
import '../../../../models/domain_models.dart';
import '../../../../models/occupancy.dart';
import '../../../widget/common/action_sheet.dart';
import '../../../widget/common/chip_row.dart';
import '../../../widget/common/clipped_column.dart';
import '../../../widget/common/node_color.dart';
import 'calendar_card.dart';
import '../../../widget/common/day_color.dart';
import '../../../widget/common/calendar_marks_ui.dart';

/// 주·일 보기(issues_1208 F-1·F-2): 세로 시간축 × 날짜 열, 맨 위 종일 줄.
/// 하루는 하루 시작 시각부터 다음 날 같은 시각까지([DayWindow]). 계획과
/// 기록은 같은 카드 모양(제목·시각·노드 색)이고, 계획은 테두리, 기록은
/// 채움이다. [AppState.calendarOverlay]가 false면 칸을 계획 | 기록으로
/// 나누고, true면 한 칸에 겹쳐(겹치는 것은 나란히) 놓는다.
class TimeGridView extends ConsumerStatefulWidget {
  const TimeGridView({
    super.key,
    required this.daysCount,
    required this.cursorDay,
    required this.onJumpDayView,
    required this.onOpenRangeInput,
    required this.onTapBar,
  }) : assert(daysCount == 1 || daysCount == 7);

  /// 7 = 주, 1 = 일
  final int daysCount;
  final int cursorDay;
  final ValueChanged<int> onJumpDayView;

  /// 끌어 고른 시간 칸: 그날([day])과 시작·끝 일시
  final void Function({
    required int day,
    required bool isPlan,
    required EpochRange at,
  })
  onOpenRangeInput;
  final ValueChanged<PlanBar> onTapBar;

  /// 왼쪽 시간축 폭
  static const double axisWidth = 48;

  /// 주 보기 종일 줄의 칸마다 놓는 줄 수(넘치면 마지막 줄이 '+N')
  static const int allDayLines = 2;

  /// 시각 카드 최소 높이
  static const double minCardHeight = 14;

  @override
  ConsumerState<TimeGridView> createState() => _TimeGridViewState();
}

class _TimeGridViewState extends ConsumerState<TimeGridView> {
  final _scroll = ScrollController();
  bool _scrolledToStart = false;

  int? _dragDay;
  int? _dragAnchor;
  int? _dragStart;
  int? _dragEnd;

  static const _slot = 30;

  @override
  void didUpdateWidget(covariant TimeGridView old) {
    super.didUpdateWidget(old);
    if (old.cursorDay != widget.cursorDay ||
        old.daysCount != widget.daysCount) {
      _scrolledToStart = false;
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  bool get _isDay => widget.daysCount == 1;

  double _hourHeight(BuildContext context) =>
      _isDay ? 52 : (context.bodyWindowSize.isCompact ? 40 : 44);

  /// 처음 열 때: 오늘이 보이면 지금 조금 위, 아니면 하루의 08시 조금 위
  void _scrollToStart(AppState st, List<int> days, double hourH) {
    if (_scrolledToStart) return;
    _scrolledToStart = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final now = _nowOf(st, days);
      final w = DayWindow.of(st, days.first);
      final minute = now?.offset ?? w.offsetOfClock(8 * 60).toDouble();
      final y = minute / 60 * hourH - (now != null ? 2 : 0.5) * hourH;
      _scroll.jumpTo(y.clamp(0.0, _scroll.position.maxScrollExtent));
    });
  }

  /// 지금이 든 날과 그 하루 창 안 자리(분)
  ({int day, double offset})? _nowOf(AppState st, List<int> days) {
    for (final d in days) {
      final o = DayWindow.of(st, d).offsetOfEpoch(st.nowEpochMs);
      if (o != null) return (day: d, offset: o);
    }
    return null;
  }

  Color _colorOf(AppState st, AppColors c, String? nodeId) =>
      nodeDotColor(st, nodeId) ?? c.amber;

  void _onTapEntry(AppState st, int day, CalEntry e) {
    if (e.source == .bar) {
      final bar = st.bars.where((b) => b.id == e.id).firstOrNull;
      if (bar != null) widget.onTapBar(bar);
      return;
    }
    _showEntrySheet(st, day, e);
  }

  void _showEntrySheet(AppState st, int day, CalEntry e) {
    final notifier = ref.read(appStateProvider.notifier);
    final w = DayWindow.of(st, day);
    final span = e.span;
    final when = span == null
        ? StudyDateUtils.formatMonthDayWeek(day)
        : '${StudyDateUtils.formatMonthDayWeek(day)} · ${w.formatOffset(span.s)}–${w.formatOffset(span.e)}';
    final kind = switch (e.source) {
      .log => '트래커 측정 기록',
      .schedule => '일정식 계획',
      .record => '직접 남긴 기록',
      .bar => '계획',
    };
    showActionSheet<void>(
      context,
      builder: (ctx) => ActionSheet(
        title: e.title,
        description: '$when · $kind',
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('나가기', maxLines: 1),
          ),
          if (e.source == .log)
            OutlinedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                notifier.navigateTo(mainTab: .tracker, trackerSub: .log);
              },
              child: const Text(
                '트래커 기록에서 보기',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              notifier.startRetroDraft(
                RetroDocument(
                  id: newId('retro'),
                  date: st.todayIndex,
                  title: '',
                  units: [
                    RetroUnit(kind: 'memo', thought: '$when ${e.title}: '),
                  ],
                ),
              );
            },
            child: const Text('회고하기', maxLines: 1),
          ),
        ],
        children: const [],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final hourH = _hourHeight(context);
    final first = _isDay ? widget.cursorDay : st.weekStartOf(widget.cursorDay);
    final days = [for (var k = 0; k < widget.daysCount; k++) first + k];
    final entries = {
      for (final d in days) d: calendarEntriesOn(st, d, st.calendarShow),
    };
    final now = _nowOf(st, days);
    _scrollToStart(st, days, hourH);
    const axisW = TimeGridView.axisWidth;

    return Column(
      children: [
        _buildHeader(c, st, days),
        _buildAllDayRow(context, c, st, days, entries),
        Expanded(
          child: SingleChildScrollView(
            key: const ValueKey('time_grid_scroll'),
            controller: _scroll,
            child: SizedBox(
              height: hourH * 24,
              child: Stack(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: axisW,
                        child: CustomPaint(
                          painter: _HourLabelsPainter(
                            hourHeight: hourH,
                            nowY: now == null ? null : now.offset / 60 * hourH,
                            startMin: DayWindow.of(st, days.first).startMin,
                            color: c.mute,
                            textScaler: MediaQuery.textScalerOf(context),
                          ),
                        ),
                      ),
                      for (final d in days)
                        Expanded(
                          child: _buildDayColumn(
                            context,
                            c,
                            st,
                            d,
                            hourH,
                            entries[d]!.where((e) => e.isTimed).toList(),
                          ),
                        ),
                    ],
                  ),
                  if (now != null) ...[
                    // 지금 선: 날짜 칸 전체를 가로지름, 축에는 시각 배지
                    Positioned(
                      key: const ValueKey('now_line'),
                      left: axisW,
                      right: 0,
                      top: now.offset / 60 * hourH - 1,
                      height: 2,
                      child: IgnorePointer(child: ColoredBox(color: c.pri)),
                    ),
                    Positioned(
                      key: const ValueKey('now_badge'),
                      left: 2,
                      width: axisW - 4,
                      top: now.offset / 60 * hourH - 9,
                      height: 18,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.pri,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: Text(
                                  StudyDateUtils.formatHmFromEpochMs(
                                    st.nowEpochMs,
                                  ),
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: c.onPri,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 머리 날짜 동그라미 지름
  static const double _dateCircle = 26;

  Widget _buildHeader(AppColors c, AppState st, List<int> days) {
    final anyMarks = days.any((d) => st.marksOn(d).isNotEmpty);
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          const SizedBox(width: TimeGridView.axisWidth),
          for (final d in days)
            Expanded(
              child: CalendarMarkTooltip(
                marks: st.markTipsOn(d),
                child: InkWell(
                  key: ValueKey('grid_day_$d'),
                  onTap: _isDay ? null : () => widget.onJumpDayView(d),
                  child: Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        color: d == st.todayIndex
                            ? c.pri.withValues(alpha: 0.08)
                            : null,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            Text(
                              StudyDateUtils.weekdayOf(d),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: d == st.todayIndex
                                    ? c.priText
                                    : (dayTextColor(c, st, d) ?? c.mute),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Container(
                              width: _dateCircle,
                              height: _dateCircle,
                              alignment: Alignment.center,
                              decoration: d == st.todayIndex
                                  ? BoxDecoration(
                                      color: c.pri,
                                      shape: BoxShape.circle,
                                    )
                                  : null,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '${StudyDateUtils.dateFromDayIndex(d).day}',
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: d == st.todayIndex
                                        ? c.onPri
                                        : (dayTextColor(c, st, d) ?? c.ink),
                                  ),
                                ),
                              ),
                            ),
                            // 반복 일정·D-day: 보이는 날 중 하나라도 있으면 모든
                            // 칸에 한 줄(머리 높이를 칸마다 같게)
                            if (anyMarks)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                child: Text(
                                  st.marksOn(d).join(' · '),
                                  key: ValueKey('grid_marks_$d'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: c.priText,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // 날짜 항목 색 점(칸 오른쪽 위)
                      DateItemDots.positioned(
                        key: ValueKey('grid_items_$d'),
                        colors: dateItemColorsOn(st, d),
                        cellSize: _dateCircle,
                        plusColor: c.mute,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 종일 줄: 시각 없는 계획·한 일. 주 보기는 칸마다 [allDayLines]줄(넘치면
  /// '+N' → 그날 일 보기), 일 보기는 한 줄 칩(가로 스크롤).
  Widget _buildAllDayRow(
    BuildContext context,
    AppColors c,
    AppState st,
    List<int> days,
    Map<int, List<CalEntry>> entries,
  ) {
    final chipH = CalendarChip.heightOf(context);
    const gap = 2.0;
    Widget chip(int d, CalEntry e) => CalendarChip(
      key: ValueKey('allday_${e.id}_$d'),
      title: calendarCardTitle(st, e),
      color: _colorOf(st, c, e.nodeId),
      isPlan: e.isPlan,
      onTap: () => _onTapEntry(st, d, e),
    );
    final label = SizedBox(
      width: TimeGridView.axisWidth,
      child: Padding(
        padding: const EdgeInsets.only(right: 6, top: 3),
        child: Text(
          '종일',
          textAlign: TextAlign.right,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 10, color: c.mute),
        ),
      ),
    );

    if (_isDay) {
      final d = days.single;
      final list = entries[d]!.where((e) => !e.isTimed).toList();
      return Container(
        key: const ValueKey('allday_row'),
        height: chipH + 2 * gap + 2,
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.line)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            label,
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: gap),
                child: ChipRow(
                  spacing: 4,
                  children: [
                    for (final e in list)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: chip(d, e),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    const lines = TimeGridView.allDayLines;
    return Container(
      key: const ValueKey('allday_row'),
      height: lines * (chipH + gap) + gap + 1,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          label,
          for (final d in days)
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(1, gap, 1, 0),
                decoration: BoxDecoration(
                  color: d == st.todayIndex
                      ? c.pri.withValues(alpha: 0.04)
                      : null,
                  border: Border(left: BorderSide(color: c.line)),
                ),
                child: Builder(
                  builder: (_) {
                    final list = entries[d]!.where((e) => !e.isTimed).toList();
                    final over = list.length > lines;
                    final shown = over ? list.take(lines - 1) : list;
                    return ClippedColumn(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final e in shown)
                          Padding(
                            padding: const EdgeInsets.only(bottom: gap),
                            child: chip(d, e),
                          ),
                        if (over)
                          CalendarMoreChip(
                            key: ValueKey('allday_more_$d'),
                            count: list.length - (lines - 1),
                            onTap: () => widget.onJumpDayView(d),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDayColumn(
    BuildContext context,
    AppColors c,
    AppState st,
    int day,
    double hourH,
    List<CalEntry> timed,
  ) {
    final w = DayWindow.of(st, day);
    // 계획 | 기록 두 줄로 나누는 것은 둘 다 볼 때 나란히 보기를 고른 때뿐.
    // 한쪽만 보이면 그쪽이 열 폭 전체를 쓴다(issues_1208 Z).
    final overlay = st.calendarShow != .both || st.calendarOverlay;
    final mode = st.plannerInputMode;
    return LayoutBuilder(
      builder: (ctx, cons) {
        final colW = cons.maxWidth;
        final halfW = colW / 2;

        int slotAt(double dy) =>
            ((dy / hourH * 60) ~/ _slot * _slot).clamp(0, 1440 - _slot);

        // 계획·기록이 놓일 가로 자리: 나란히면 왼쪽 반 | 오른쪽 반
        ({double left, double width}) laneOf(bool isPlan) => overlay
            ? (left: 0, width: colW)
            : (left: isPlan ? 0 : halfW, width: halfW);

        final cards = <Widget>[];
        void place(List<CalEntry> list) {
          final packs = packColumns([for (final e in list) e.span!]);
          for (final (i, e) in list.indexed) {
            final lane = laneOf(e.isPlan);
            final cw = lane.width / packs[i].cols;
            final span = e.span!;
            final top = span.s / 60 * hourH;
            final h = math.max(
              TimeGridView.minCardHeight,
              (span.e - span.s) / 60 * hourH,
            );
            cards.add(
              Positioned(
                key: ValueKey('card_${e.id}_$day'),
                left: lane.left + packs[i].col * cw + 1,
                width: math.max(0, cw - 2),
                top: top + 0.5,
                height: h - 1,
                child: CalendarCard(
                  title: calendarCardTitle(st, e),
                  timeText:
                      '${w.formatOffset(span.s)}–${w.formatOffset(span.e)}',
                  color: _colorOf(st, c, e.nodeId),
                  isPlan: e.isPlan,
                  onTap: () => _onTapEntry(st, day, e),
                ),
              ),
            );
          }
        }

        if (overlay) {
          place(timed);
        } else {
          place([
            for (final e in timed)
              if (e.isPlan) e,
          ]);
          place([
            for (final e in timed)
              if (!e.isPlan) e,
          ]);
        }

        final dragging = _dragDay == day && _dragStart != null;
        final dragLane = laneOf(mode == .planEdit);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: (d) {
            if (mode == .view) {
              context.showAppSnackBar('보기 모드라 바뀌지 않아요. 자물쇠 버튼으로 모드를 바꾸세요.');
              return;
            }
            if (mode == .planEdit && day < st.todayIndex) {
              context.showAppSnackBar('지난 날에는 계획을 세우지 않아요. 기록 추가(펜)로 바꿔 보세요.');
              return;
            }
            if (mode == .recordAdd && day > st.todayIndex) {
              context.showAppSnackBar('아직 오지 않은 날에는 기록을 남길 수 없어요.');
              return;
            }
            final s = slotAt(d.localPosition.dy);
            setState(() {
              _dragDay = day;
              _dragAnchor = s;
              _dragStart = s;
              _dragEnd = s + _slot;
            });
          },
          onVerticalDragUpdate: (d) {
            if (_dragDay != day || _dragAnchor == null) return;
            final s = slotAt(d.localPosition.dy);
            setState(() {
              _dragStart = math.min(s, _dragAnchor!);
              _dragEnd = math.max(s, _dragAnchor!) + _slot;
            });
          },
          onVerticalDragEnd: (_) {
            if (_dragDay != day || _dragStart == null || _dragEnd == null) {
              return;
            }
            final at = (
              startMs: w.epochAt(_dragStart!),
              endMs: w.epochAt(_dragEnd!),
            );
            setState(() {
              _dragDay = null;
              _dragAnchor = null;
              _dragStart = null;
              _dragEnd = null;
            });
            widget.onOpenRangeInput(
              day: day,
              isPlan: mode == .planEdit,
              at: at,
            );
          },
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: day == st.todayIndex
                  ? c.pri.withValues(alpha: 0.04)
                  : null,
              border: Border(left: BorderSide(color: c.line)),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _GridLinesPainter(
                      hourHeight: hourH,
                      line: c.line,
                      split: !overlay,
                      dim: dragging ? c.ink.withValues(alpha: 0.06) : null,
                    ),
                  ),
                ),
                // 점유 시간: 기간 템플릿의 그 요일 고정 일정(배경)
                for (final occ in st.occupiedOn(day))
                  if (w.spanOfClock(occ.s, occ.e) case final span)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: span.s / 60 * hourH,
                      height: (span.e - span.s) / 60 * hourH,
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          color: AppColors.parseHex(
                            occ.colorHex,
                          ).withValues(alpha: 0.10),
                          child: Text(
                            occ.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 9.5, color: c.mute),
                          ),
                        ),
                      ),
                    ),
                ...cards,
                if (dragging)
                  Positioned(
                    left: dragLane.left,
                    width: dragLane.width,
                    top: _dragStart! / 60 * hourH,
                    height: (_dragEnd! - _dragStart!) / 60 * hourH,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: c.pri.withValues(alpha: 0.18),
                          border: Border.all(color: c.pri, width: 2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '${w.formatOffset(_dragStart!)}–${w.formatOffset(_dragEnd!)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 시간축 글자: 하루 시작 시각부터 한 시간마다 'N시'
class _HourLabelsPainter extends CustomPainter {
  _HourLabelsPainter({
    required this.hourHeight,
    required this.nowY,
    required this.startMin,
    required this.color,
    required this.textScaler,
  });

  final double hourHeight;

  /// 지금 배지 자리(있으면 그 근처 시각 글자는 비킨다)
  final double? nowY;
  final int startMin;
  final Color color;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    for (var h = 1; h < 24; h++) {
      final clock = (startMin + h * 60) % StudyDateUtils.minutesPerDay;
      final tp = TextPainter(
        text: TextSpan(
          text: '${clock ~/ 60}시',
          style: TextStyle(fontSize: 10, color: color),
        ),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 1,
      )..layout(maxWidth: size.width - 6);
      final y = h * hourHeight;
      if (nowY != null && (y - nowY!).abs() < tp.height) continue;
      tp.paint(
        canvas,
        Offset(size.width - 6 - tp.width, h * hourHeight - tp.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HourLabelsPainter old) =>
      old.startMin != startMin ||
      old.hourHeight != hourHeight ||
      old.nowY != nowY ||
      old.color != color ||
      old.textScaler != textScaler;
}

/// 날짜 칸 격자: 한 시간 선, 30분 옅은 선, 나란히 보기면 가운데 세로선
class _GridLinesPainter extends CustomPainter {
  _GridLinesPainter({
    required this.hourHeight,
    required this.line,
    required this.split,
    this.dim,
  });

  final double hourHeight;
  final Color line;
  final bool split;
  final Color? dim;

  @override
  void paint(Canvas canvas, Size size) {
    if (dim != null) canvas.drawRect(Offset.zero & size, Paint()..color = dim!);
    final hour = Paint()
      ..color = line
      ..strokeWidth = 1;
    final half = Paint()
      ..color = line.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (var h = 0; h < 24; h++) {
      final y = h * hourHeight;
      if (h > 0) canvas.drawLine(Offset(0, y), Offset(size.width, y), hour);
      final y2 = y + hourHeight / 2;
      canvas.drawLine(Offset(0, y2), Offset(size.width, y2), half);
    }
    if (split) {
      canvas.drawLine(
        Offset(size.width / 2, 0),
        Offset(size.width / 2, size.height),
        half,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GridLinesPainter old) =>
      old.hourHeight != hourHeight ||
      old.line != line ||
      old.split != split ||
      old.dim != dim;
}
