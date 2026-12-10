import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/utils/study_date_utils.dart';
import '../../../../feature/local/provider/app_state_provider.dart';
import '../../../../models/app_state.dart';
import '../../../../models/calendar_entries.dart';
import '../../../../models/day_window.dart';
import '../../../../models/domain_models.dart';
import '../../../../models/occupancy.dart';
import '../../../widget/common/node_color.dart';
import '../../../widget/common/clipped_column.dart';
import 'calendar_card.dart';
import '../../../widget/common/day_color.dart';
import '../../../widget/common/calendar_marks_ui.dart';

/// 월 보기(issues_1208 F-3): 요일 × 주 격자. 칸마다 '시각 제목' 칩(왼쪽 노드
/// 색 띠). 넘치면 마지막 줄이 '+N'(누르면 그날 일 보기). 계획에 이은 기록은
/// 그 계획 칩에 합쳐 체크로 보이고, 계획 없는 기록은 따로 칩이다.
class MonthGridView extends ConsumerWidget {
  const MonthGridView({
    super.key,
    required this.cursorDay,
    required this.onTapDay,
    required this.onOpenDay,
    required this.onTapBar,
    required this.onTapCheck,
  });

  final int cursorDay;

  /// 날짜 칸 누르기. [cell]은 누른 칸(작은 창을 그 옆에 띄울 때 쓴다)
  final void Function(int day, BuildContext cell) onTapDay;

  /// 칸 안 기록 칩·'+N' 누르기(보기 모드에서는 그날 작은 창, issues_1208b
  /// AZ-2). [cell]은 누른 칩
  final void Function(int day, BuildContext cell) onOpenDay;
  final ValueChanged<PlanBar> onTapBar;
  final ValueChanged<PlanCheckItem> onTapCheck;

  /// 칸 최소 높이. 화면이 낮아 이보다 작아지면 격자가 세로로 스크롤된다.
  static const double minCellHeight = 64;
  static const double _gap = 2;

  /// 템플릿 띠 글자 크기
  static const double _bandFont = 9.5;

  /// 템플릿 띠 한 줄 높이(글자 배율을 따른다, 아래 1px 간격 포함)
  static double _bandHeight(BuildContext context) =>
      (MediaQuery.textScalerOf(context).scale(_bandFont) * 1.3).ceilToDouble() +
      3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final month = StudyDateUtils.dateFromDayIndex(cursorDay);
    final first = StudyDateUtils.dayIndexFromDate(
      DateTime.utc(month.year, month.month, 1),
    );
    final start = st.weekStartOf(first);
    final daysInMonth = DateTime.utc(month.year, month.month + 1, 0).day;
    final weeks = ((first - start + daysInMonth) / 7).ceil();
    final openChecks = st.checks.where((x) => x.isOpen).toList();
    // 주마다 그 주에 걸친 기간 템플릿. 템플릿마다 띠 한 줄(그 주 칸은 모두
    // 같은 자리).
    final weekTpls = [
      for (var w = 0; w < weeks; w++)
        st.templatesIn(start + w * 7, start + w * 7 + 6),
    ];
    final bandH = _bandHeight(context);
    // 띠 줄만큼 칸 최소 높이를 키워, 띠가 있어도 칩 자리가 줄지 않게 한다
    final minH =
        minCellHeight +
        weekTpls.fold(0, (m, l) => math.max(m, l.length)) * bandH;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 5),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              for (final (k, wd) in StudyDateUtils.weekdaysFrom(
                st.weekStartDay,
              ).indexed)
                Expanded(
                  child: Text(
                    wd,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color:
                          weekdayTextColor(c, st, (st.weekStartDay + k) % 7) ??
                          c.mute,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, cons) {
              final cellH = math.max(minH, cons.maxHeight / weeks);
              final grid = Column(
                children: [
                  for (var w = 0; w < weeks; w++)
                    SizedBox(
                      height: cellH,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var k = 0; k < 7; k++)
                            Expanded(
                              child: _cell(
                                context,
                                c,
                                st,
                                start + w * 7 + k,
                                month.month,
                                cellH,
                                openChecks,
                                weekTpls[w],
                                k == 0,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              );
              return cellH * weeks > cons.maxHeight + 0.5
                  ? SingleChildScrollView(child: grid)
                  : grid;
            },
          ),
        ),
      ],
    );
  }

  Widget _cell(
    BuildContext context,
    AppColors c,
    AppState st,
    int d,
    int month,
    double cellH,
    List<PlanCheckItem> openChecks,
    List<PeriodTemplate> tpls,
    bool weekFirst,
  ) {
    final date = StudyDateUtils.dateFromDayIndex(d);
    final inMonth = date.month == month;
    final isToday = d == st.todayIndex;
    final chips = monthChipsOf(calendarEntriesOn(st, d, st.calendarShow));
    final cks = openChecks.where((x) => x.day == d).toList();
    final marks = st.marksOn(d);
    final items = dateItemColorsOn(st, d);
    final w = DayWindow.of(st, d);

    final scaler = MediaQuery.textScalerOf(context);
    final dateSize = math.max(20.0, scaler.scale(11.5) * 1.5);
    final chipH = CalendarChip.heightOf(context);
    const pad = 2.0;
    // 템플릿 띠: 칸 맨 위, 템플릿마다 한 줄. 칸 여백 없이 옆 칸과 이어진다.
    final bandH = _bandHeight(context);
    final bandsH = tpls.length * bandH;
    final room = cellH - 2 * pad - bandsH - dateSize - _gap;
    final fit = math.max(0, ((room + _gap) / (chipH + _gap)).floor());
    final over = chips.length > fit;
    final shown = over ? math.max(0, fit - 1) : chips.length;

    Widget chip(MonthChip m) {
      final e = m.entry;
      final span = e.span;
      return Builder(
        builder: (cell) => CalendarChip(
          key: ValueKey('month_chip_${e.id}_$d'),
          title: calendarCardTitle(st, e),
          timeText: span == null ? null : w.formatOffset(span.s),
          color: nodeDotColor(st, e.nodeId) ?? c.amber,
          isPlan: e.isPlan,
          recorded: m.recorded,
          onTap: () {
            final bar = e.source == .bar
                ? st.bars.where((b) => b.id == e.id).firstOrNull
                : null;
            bar != null ? onTapBar(bar) : onOpenDay(d, cell);
          },
        ),
      );
    }

    return CalendarMarkTooltip(
      marks: st.markTipsOn(d),
      child: Builder(
        builder: (cell) => InkWell(
          key: ValueKey('month_day_$d'),
          onTap: () => onTapDay(d, cell),
          child: Container(
            padding: const EdgeInsets.all(pad),
            decoration: BoxDecoration(
              // 사유 기간의 날은 사유 색으로 덮는다(오늘은 날짜 원으로 구분)
              color: st.hasReasonOn(d)
                  ? c.reasonCover
                  : isToday
                  ? c.pri.withValues(alpha: 0.07)
                  : (inMonth ? c.bg : c.surf),
              border: Border(
                right: BorderSide(color: c.line),
                bottom: BorderSide(color: c.line),
              ),
            ),
            foregroundDecoration: st.selectedDayIndex == d
                ? BoxDecoration(border: Border.all(color: c.ink, width: 1.6))
                : null,
            // 칸 높이는 격자가 정한다. 넘치는 줄은 잘라 숨긴다.
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                if (tpls.isNotEmpty)
                  Positioned(
                    top: -pad,
                    left: -pad,
                    right: -pad,
                    child: IgnorePointer(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final t in tpls)
                            Container(
                              height: bandH,
                              padding: const EdgeInsets.only(bottom: 1),
                              child: t.startDay <= d && d <= t.endDay
                                  ? CustomPaint(
                                      key: ValueKey('month_tpl_${t.id}_$d'),
                                      painter: _TemplateBandPainter(
                                        color: AppColors.parseHex(t.colorHex),
                                        opensHere: d == t.startDay,
                                        closesHere: d == t.endDay,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 3,
                                        ),
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          // 이름은 시작 칸과 주의 첫 칸에만
                                          child: d == t.startDay || weekFirst
                                              ? Text(
                                                  t.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: _bandFont,
                                                    height: 1.3,
                                                    color: c.ink.withValues(
                                                      alpha: inMonth ? 1 : 0.5,
                                                    ),
                                                  ),
                                                )
                                              : null,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                        ],
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.only(top: bandsH),
                  child: ClippedColumn(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: dateSize,
                        child: Row(
                          children: [
                            Container(
                              width: dateSize,
                              height: dateSize,
                              alignment: Alignment.center,
                              decoration: isToday
                                  ? BoxDecoration(
                                      color: c.pri,
                                      shape: BoxShape.circle,
                                    )
                                  : null,
                              child: Text(
                                '${date.day}',
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: isToday ? FontWeight.w700 : null,
                                  color: isToday
                                      ? c.onPri
                                      : dayTextColor(c, st, d)?.withValues(
                                              alpha: inMonth ? 1 : 0.5,
                                            ) ??
                                            (inMonth ? c.ink : c.mute),
                                ),
                              ),
                            ),
                            if (cks.isNotEmpty)
                              GestureDetector(
                                onTap: () => onTapCheck(cks.first),
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.only(left: 3),
                                  decoration: BoxDecoration(
                                    color:
                                        cks.any((x) => x.status == .needReason)
                                        ? c.need
                                        : c.amber,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            Expanded(
                              child: marks.isEmpty
                                  ? const SizedBox.shrink()
                                  : Padding(
                                      padding: const EdgeInsets.only(left: 4),
                                      child: Text(
                                        marks.join(' · '),
                                        key: ValueKey('month_marks_$d'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: c.priText.withValues(
                                            alpha: inMonth ? 1 : 0.5,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                            // 날짜 항목 색 점: 날짜 줄 오른쪽 끝(칸 오른쪽 위)
                            // 좁은 칸에서는 남은 폭에 맞춰 줄인다
                            if (items.isNotEmpty)
                              Flexible(
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 2),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: DateItemDots(
                                      key: ValueKey('month_items_$d'),
                                      colors: items,
                                      cellSize: dateSize,
                                      plusColor: c.mute,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: _gap),
                      for (final m in chips.take(shown))
                        Padding(
                          padding: const EdgeInsets.only(bottom: _gap),
                          child: chip(m),
                        ),
                      if (over)
                        Builder(
                          builder: (cell) => CalendarMoreChip(
                            key: ValueKey('month_more_$d'),
                            count: chips.length - shown,
                            onTap: () => onOpenDay(d, cell),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 월 보기 기간 템플릿 띠 한 칸: 위아래 점선, 시작 칸은 왼쪽·끝 칸은 오른쪽도
/// 점선으로 닫는다. 채우지 않는다.
class _TemplateBandPainter extends CustomPainter {
  _TemplateBandPainter({
    required this.color,
    required this.opensHere,
    required this.closesHere,
  });

  final Color color;
  final bool opensHere;
  final bool closesHere;

  static const _dash = 3.0;
  static const _gapLen = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    void line(Offset a, Offset b) {
      final len = (b - a).distance;
      if (len <= 0) return;
      final dir = (b - a) / len;
      for (var t = 0.0; t < len; t += _dash + _gapLen) {
        final e = t + _dash < len ? t + _dash : len;
        canvas.drawLine(a + dir * t, a + dir * e, paint);
      }
    }

    final w = size.width, h = size.height;
    line(const Offset(0, 0.5), Offset(w, 0.5));
    line(Offset(0, h - 0.5), Offset(w, h - 0.5));
    if (opensHere) line(const Offset(0.5, 0), Offset(0.5, h));
    if (closesHere) line(Offset(w - 0.5, 0), Offset(w - 0.5, h));
  }

  @override
  bool shouldRepaint(_TemplateBandPainter old) =>
      old.color != color ||
      old.opensHere != opensHere ||
      old.closesHere != closesHere;
}
