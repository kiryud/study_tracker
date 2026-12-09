import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/enum/app_enums.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/utils/study_date_utils.dart';
import '../../../../feature/local/provider/app_state_provider.dart';
import '../../../../models/app_stats.dart';
import '../../../widget/common/calendar_marks_ui.dart';
import '../../../widget/common/day_color.dart';

/// 1) 연 보기 (12개월 히트맵)
class YearCalendarView extends ConsumerWidget {
  const YearCalendarView({
    super.key,
    required this.cursorDay,
    required this.onJumpView,
    required this.onTapDay,
  });

  final int cursorDay;

  /// 월 이름 누르기 → 그 달 월 보기
  final void Function(CalendarViewMode view, int dayIndex) onJumpView;

  /// 날짜 칸 누르기(issues_1208b AZ-2: 그날 작은 창). [cell]은 누른 칸
  final void Function(int day, BuildContext cell) onTapDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final year = StudyDateUtils.dateFromDayIndex(cursorDay).year;
    final cols = context.bodyWindowSize.atLeastMedium ? 4 : 2;

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 56),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 1.02,
      ),
      itemCount: 12,
      itemBuilder: (ctx, mIdx) {
        final month = mIdx + 1;
        final firstDayIdx = StudyDateUtils.dayIndexFromDate(
          DateTime.utc(year, month, 1),
        );
        final daysInMonth = DateTime.utc(year, month + 1, 0).day;
        final leadingBlanks = firstDayIdx - st.weekStartOf(firstDayIdx);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => onJumpView(.month, firstDayIdx),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '$month월',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                for (final (k, wd) in StudyDateUtils.weekdaysFrom(
                  st.weekStartDay,
                ).indexed)
                  Expanded(
                    child: Center(
                      child: Text(
                        wd,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 9.5,
                          color:
                              weekdayTextColor(
                                c,
                                st,
                                (st.weekStartDay + k) % 7,
                              ) ??
                              c.mute,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Expanded(
              child: GridView.count(
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 7,
                mainAxisSpacing: 2,
                crossAxisSpacing: 2,
                children: [
                  for (int b = 0; b < leadingBlanks; b++)
                    const SizedBox.shrink(),
                  for (int k = 0; k < daysInMonth; k++)
                    Builder(
                      builder: (_) {
                        final d = firstDayIdx + k;
                        final mins = totalMinutes(st, d, d).round();
                        final lv = mins == 0
                            ? 0
                            : (1 + (mins ~/ 90)).clamp(1, 4);
                        final bg = lv == 0
                            ? c.surf2
                            : c.pri.withValues(alpha: 0.2 * lv + 0.15);
                        final marks = st.marksOn(d);
                        final items = dateItemColorsOn(st, d);
                        return CalendarMarkTooltip(
                          marks: st.markTipsOn(d),
                          child: Builder(
                            builder: (cell) => InkWell(
                              key: ValueKey('year_day_$d'),
                              onTap: () => onTapDay(d, cell),
                              child: Container(
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.circular(4),
                                  border: d == st.todayIndex
                                      ? Border.all(color: c.pri, width: 1.5)
                                      : null,
                                ),
                                child: LayoutBuilder(
                                  builder: (context, cons) => Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Text(
                                        '${k + 1}',
                                        maxLines: 1,
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: st.dayMarkOf(d) != null
                                              ? FontWeight.w700
                                              : null,
                                          color: lv >= 3
                                              ? c.onPri
                                              : (dayTextColor(c, st, d) ??
                                                    c.ink),
                                        ),
                                      ),
                                      if (marks.isNotEmpty)
                                        Positioned(
                                          bottom: 1,
                                          child: CalendarMarkDot(
                                            key: ValueKey('year_mark_$d'),
                                            color: lv >= 3 ? c.onPri : c.pri,
                                          ),
                                        ),
                                      if (items.isNotEmpty)
                                        DateItemDots.positioned(
                                          key: ValueKey('year_items_$d'),
                                          colors: items,
                                          cellSize: cons.biggest.shortestSide,
                                          plusColor: lv >= 3 ? c.onPri : c.mute,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
