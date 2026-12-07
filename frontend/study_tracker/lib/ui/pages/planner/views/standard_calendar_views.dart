import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/enum/app_enums.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/utils/study_date_utils.dart';
import '../../../../feature/local/provider/app_state_provider.dart';
import '../../../../models/app_state.dart';
import '../../../../models/app_stats.dart';
import '../../../../models/domain_models.dart';
import '../../../widget/common/clipped_column.dart';
import '../../../widget/common/chip_row.dart';
import '../../../widget/common/allow_wrap.dart';
import '../../../widget/common/node_color.dart';
import '../../../../models/occupancy.dart';
import '../../../../models/plan_progress.dart';
import '../../../../core/utils/new_id.dart';

class _TimedDisplayItem {
  const _TimedDisplayItem({
    required this.id,
    required this.kind, // 'meas' | 'typed' | 'plan' | 'did'
    required this.title,
    this.laneId,
    this.startMin = 0,
    this.endMin = 0,
    this.isExam = false,
  });

  final String id;
  final String kind;
  final String title;
  final String? laneId;
  final int startMin;
  final int endMin;
  final bool isExam;
}

List<_TimedDisplayItem> _collectDayItems(AppState st, int day) {
  final out = <_TimedDisplayItem>[];
  for (final r in st.plannerRecords.where((x) => x.day == day)) {
    if (r.isUntimedDid) {
      out.add(
        _TimedDisplayItem(
          id: r.id,
          kind: 'did',
          laneId: r.laneId,
          title: r.title,
        ),
      );
    } else {
      out.add(
        _TimedDisplayItem(
          id: r.id,
          kind: 'typed',
          laneId: r.laneId,
          title: r.title,
          startMin: r.startMin,
          endMin: r.endMin,
        ),
      );
    }
  }

  // 측정 기록은 달력 날짜 [day]의 0–24시에 걸친 부분만(자정을 넘긴 기록은
  // 두 날에 나뉘어 보임)
  final dayFrom = StudyDateUtils.epochMsAt(day, 0);
  final dayTo = StudyDateUtils.epochMsAt(day, 24 * 60);
  for (final log in st.trackerLogs) {
    final end = log.endMs;
    if (end != null &&
        end > log.startMs &&
        end > dayFrom &&
        log.startMs < dayTo) {
      final sMin = log.startMs <= dayFrom
          ? 0
          : StudyDateUtils.minuteOfDayFromEpochMs(log.startMs);
      final eMin = end >= dayTo
          ? 24 * 60
          : StudyDateUtils.minuteOfDayFromEpochMs(end);
      out.add(
        _TimedDisplayItem(
          id: log.id,
          kind: 'meas',
          laneId: log.nodeId,
          title: trackerLogTitle(st, log),
          startMin: sMin,
          endMin: eMin,
          isExam: log.isExam,
        ),
      );
    }
  }

  for (final sc in st.schedules.where((x) => x.day == day)) {
    out.add(
      _TimedDisplayItem(
        id: sc.id,
        kind: 'plan',
        laneId: sc.laneId,
        title: sc.title,
        startMin: sc.startMin,
        endMin: sc.endMin,
      ),
    );
  }
  return out;
}

int _studyMinutesOnDay(AppState st, int day) {
  return _collectDayItems(st, day)
      .where((x) => (x.kind == 'typed' || x.kind == 'meas') && !x.isExam)
      .fold<int>(0, (a, x) => a + (x.endMin - x.startMin));
}

/// 1) 연 보기 (12개월 히트맵)
class YearCalendarView extends ConsumerWidget {
  const YearCalendarView({
    super.key,
    required this.cursorDay,
    required this.onJumpView,
  });

  final int cursorDay;
  final void Function(CalendarViewMode view, int dayIndex) onJumpView;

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
                for (final wd in StudyDateUtils.weekdaysFrom(st.weekStartDay))
                  Expanded(
                    child: Center(
                      child: Text(
                        wd,
                        style: TextStyle(fontSize: 9.5, color: c.mute),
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
                        final mins = _studyMinutesOnDay(st, d);
                        final lv = mins == 0
                            ? 0
                            : (1 + (mins ~/ 90)).clamp(1, 4);
                        final bg = lv == 0
                            ? c.surf2
                            : c.pri.withValues(alpha: 0.2 * lv + 0.15);
                        return InkWell(
                          onTap: () => onJumpView(.day, d),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(4),
                              border: d == st.todayIndex
                                  ? Border.all(color: c.pri, width: 1.5)
                                  : null,
                            ),
                            child: Text(
                              '${k + 1}',
                              style: TextStyle(
                                fontSize: 9,
                                color: lv >= 3 ? c.onPri : c.ink,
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

/// 2) 월 보기 (띠 계획, 사유, 확인 필요, 일정식 계획)
class MonthCalendarView extends ConsumerWidget {
  const MonthCalendarView({
    super.key,
    required this.cursorDay,
    required this.onTapDay,
    required this.onTapBar,
    required this.onTapCheck,
  });

  final int cursorDay;
  final ValueChanged<int> onTapDay;
  final ValueChanged<PlanBar> onTapBar;
  final ValueChanged<PlanCheckItem> onTapCheck;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final dObj = StudyDateUtils.dateFromDayIndex(cursorDay);
    final first = StudyDateUtils.dayIndexFromDate(
      DateTime.utc(dObj.year, dObj.month, 1),
    );
    final start = st.weekStartOf(first);
    final daysInMonth = DateTime.utc(dObj.year, dObj.month + 1, 0).day;
    final weeks = ((first - start + daysInMonth) / 7).ceil();
    final openChecks = st.checks.where((x) => x.isOpen).toList();

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              for (final wd in StudyDateUtils.weekdaysFrom(st.weekStartDay))
                Expanded(
                  child: Center(
                    child: Text(
                      wd,
                      style: TextStyle(fontSize: 12, color: c.mute),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: context.bodyWindowSize.isCompact ? 0.62 : 1.15,
            ),
            itemCount: weeks * 7,
            itemBuilder: (ctx, k) {
              final d = start + k;
              final cellDate = StudyDateUtils.dateFromDayIndex(d);
              final inMonth = cellDate.month == dObj.month;
              final dayBars = st.bars
                  .where((b) => b.startDay <= d && b.endDay >= d)
                  .take(context.bodyWindowSize.isCompact ? 2 : 3)
                  .toList();
              final items = _collectDayItems(st, d);
              final studyMins = _studyMinutesOnDay(st, d);
              final cks = openChecks.where((x) => x.day == d).toList();
              final reason = st.reasons
                  .where((r) => r.startDay <= d && r.endDay >= d)
                  .firstOrNull;

              return InkWell(
                onTap: () => onTapDay(d),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: inMonth ? c.bg : c.surf,
                    border: Border(
                      right: BorderSide(color: c.line),
                      bottom: BorderSide(color: c.line),
                    ),
                  ),
                  foregroundDecoration: cks.isNotEmpty
                      ? BoxDecoration(
                          border: Border.all(
                            color: cks.any((x) => x.status == .needReason)
                                ? c.need
                                : c.amber,
                            width: 1.8,
                          ),
                        )
                      : (st.selectedDayIndex == d
                            ? BoxDecoration(
                                border: Border.all(color: c.ink, width: 1.8),
                              )
                            : null),
                  // 칸 높이는 격자가 정한다. 넘치는 줄은 잘라서 숨긴다.
                  child: ClippedColumn(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 21,
                            height: 21,
                            alignment: Alignment.center,
                            decoration: d == st.todayIndex
                                ? BoxDecoration(
                                    color: c.pri,
                                    shape: BoxShape.circle,
                                  )
                                : null,
                            child: Text(
                              '${cellDate.day}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: d == st.todayIndex
                                    ? c.onPri
                                    : (inMonth ? c.ink : c.mute),
                              ),
                            ),
                          ),
                          if (cks.isNotEmpty)
                            GestureDetector(
                              onTap: () => onTapCheck(cks.first),
                              child: Container(
                                width: 8,
                                height: 8,
                                margin: const EdgeInsets.only(left: 4),
                                decoration: BoxDecoration(
                                  color: cks.any((x) => x.status == .needReason)
                                      ? c.need
                                      : c.amber,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          const SizedBox(width: 2),
                          Expanded(
                            child: d <= st.todayIndex && studyMins > 0
                                ? Text(
                                    StudyDateUtils.formatDurationMinutes(
                                      studyMins,
                                    ),
                                    textAlign: TextAlign.right,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      color: c.mute,
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                      if (reason != null)
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: c.reason.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            reason.text.split(' ').first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 9.5, color: c.mute),
                          ),
                        ),
                      for (final b in dayBars)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: GestureDetector(
                            onTap: () => onTapBar(b),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.parseHex(
                                  st.laneById(b.laneId)?.colorHex ?? '#3150D0',
                                ).withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                b.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 9.5, color: c.ink),
                              ),
                            ),
                          ),
                        ),
                      for (final sc
                          in items.where((x) => x.kind == 'plan').take(1))
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Text(
                            '• ${StudyDateUtils.formatMinutesOfDay(sc.startMin)} ${sc.title}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 9.5, color: c.mute),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// 3) 주·일 24시간 축 보기 (ver.1.0.1 좌측 계획 | 우측 기록 분할, 3단계 시간 점, 드래그 입력)
class WeekDayTimeView extends ConsumerStatefulWidget {
  const WeekDayTimeView({
    super.key,
    required this.daysCount, // 7 = 주, 1 = 일
    required this.cursorDay,
    required this.onJumpDayView,
    required this.onOpenRangeInput,
    required this.onTapBar,
    required this.onTapCheck,
  });

  final int daysCount;
  final int cursorDay;
  final ValueChanged<int> onJumpDayView;
  final void Function({
    required int day,
    required bool isPlan,
    required String startHhMm,
    required String endHhMm,
  })
  onOpenRangeInput;
  final ValueChanged<PlanBar> onTapBar;
  final ValueChanged<PlanCheckItem> onTapCheck;

  @override
  ConsumerState<WeekDayTimeView> createState() => _WeekDayTimeViewState();
}

class _WeekDayTimeViewState extends ConsumerState<WeekDayTimeView> {
  final ScrollController _scrollCtrl = ScrollController(
    initialScrollOffset: 340,
  );
  int? _dragDay;
  int? _dragAnchorMin;
  int? _dragStartMin;
  int? _dragEndMin;

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _showBlockDetailSheet(
    BuildContext context,
    AppState st,
    int day,
    _TimedDisplayItem item,
  ) {
    final notifier = ref.read(appStateProvider.notifier);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final c = ctx.colors;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 6),
                AllowWrap(
                  child: Text(
                    '${StudyDateUtils.formatMonthDayWeek(day)} · ${StudyDateUtils.formatMinutesOfDay(item.startMin)}–${StudyDateUtils.formatMinutesOfDay(item.endMin)} · ${item.kind == 'meas' ? '트래커 측정 기록' : (item.kind == 'plan' ? '일정식 계획' : '직접 남긴 기록')}',
                    style: TextStyle(fontSize: 13, color: c.mute),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('나가기'),
                    ),
                    if (item.kind == 'meas')
                      OutlinedButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          notifier.navigateTo(
                            mainTab: .tracker,
                            trackerSub: .log,
                          );
                        },
                        child: const Text('트래커 기록에서 보기'),
                      ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        notifier.startRetroDraft(
                          RetroDocument(
                            id: newId('retro'),
                            date: st.todayIndex,
                            title: '',
                            units: [
                              RetroUnit(
                                kind: 'memo',
                                thought:
                                    '${StudyDateUtils.formatMonthDayWeek(day)} ${StudyDateUtils.formatMinutesOfDay(item.startMin)}–${StudyDateUtils.formatMinutesOfDay(item.endMin)} ${item.title}: ',
                              ),
                            ],
                          ),
                        );
                      },
                      child: const Text('회고하기'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final isSingleDay = widget.daysCount == 1;
    final hourHeight = isSingleDay
        ? 52.0
        : (context.bodyWindowSize.isCompact ? 40.0 : 44.0);
    final startDay = isSingleDay
        ? widget.cursorDay
        : st.weekStartOf(widget.cursorDay);
    final days = List.generate(widget.daysCount, (k) => startDay + k);
    final openChecks = st.checks.where((x) => x.isOpen).toList();
    const leftAxisW = 44.0;
    const centerAxisW = 56.0;

    return Column(
      children: [
        // 1) 요일/날짜 헤더
        Container(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              if (!isSingleDay) const SizedBox(width: leftAxisW),
              for (final d in days)
                Expanded(
                  child: InkWell(
                    onTap: isSingleDay ? null : () => widget.onJumpDayView(d),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Column(
                        children: [
                          Text(
                            StudyDateUtils.weekdayOf(d),
                            style: TextStyle(fontSize: 11, color: c.mute),
                          ),
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: d == st.todayIndex
                                ? BoxDecoration(
                                    color: c.pri,
                                    shape: BoxShape.circle,
                                  )
                                : null,
                            child: Text(
                              '${StudyDateUtils.dateFromDayIndex(d).day}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: d == st.todayIndex ? c.onPri : c.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),

        // 2) 종일(All-day) 줄: 여러 날 계획, 한 일, 사유, 확인 필요, 루틴 수
        Container(
          constraints: const BoxConstraints(maxHeight: 96),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: SingleChildScrollView(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isSingleDay)
                  SizedBox(
                    width: leftAxisW,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Text(
                        '종일',
                        textAlign: TextAlign.right,
                        style: TextStyle(fontSize: 10, color: c.mute),
                      ),
                    ),
                  ),
                for (final d in days)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        border: Border(left: BorderSide(color: c.line)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final b
                              in st.bars
                                  .where(
                                    (x) => x.startDay <= d && x.endDay >= d,
                                  )
                                  .take(isSingleDay ? 4 : 2))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: GestureDetector(
                                onTap: () => widget.onTapBar(b),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.parseHex(
                                      st.laneById(b.laneId)?.colorHex ??
                                          '#3150D0',
                                    ).withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Text(
                                    b.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: c.ink,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          for (final did in _collectDayItems(
                            st,
                            d,
                          ).where((x) => x.kind == 'did'))
                            Container(
                              margin: const EdgeInsets.only(bottom: 2),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: c.line),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                '· ${did.title}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 10, color: c.ink),
                              ),
                            ),
                          for (final ck in openChecks.where((x) => x.day == d))
                            GestureDetector(
                              onTap: () => widget.onTapCheck(ck),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 2),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: ck.status == .needReason
                                        ? c.need
                                        : c.amber,
                                  ),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  '${ck.status.label} · ${ck.title}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: ck.status == .needReason
                                        ? c.need
                                        : c.amber,
                                  ),
                                ),
                              ),
                            ),
                          if (d <= st.todayIndex)
                            Builder(
                              builder: (_) {
                                final activeR = st.routines
                                    .where((r) => r.isActiveOnDay(d))
                                    .toList();
                                if (activeR.isEmpty) {
                                  return const SizedBox.shrink();
                                }
                                final doneCnt = activeR
                                    .where((r) => r.doneOn(d))
                                    .length;
                                return Text(
                                  '루틴 $doneCnt/${activeR.length}',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    color: c.priText,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // 3) 계획 | (시간) | 기록 열 이름 줄
        Container(
          height: 22,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              if (!isSingleDay) const SizedBox(width: leftAxisW),
              for (int i = 0; i < days.length; i++)
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: c.line)),
                    ),
                    child: isSingleDay
                        ? Row(
                            children: [
                              Expanded(
                                child: Center(
                                  child: Text(
                                    '계획',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: c.mute,
                                    ),
                                  ),
                                ),
                              ),
                              Container(
                                width: centerAxisW,
                                decoration: BoxDecoration(
                                  border: Border.symmetric(
                                    vertical: BorderSide(color: c.line),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '시간',
                                  style: TextStyle(fontSize: 10, color: c.mute),
                                ),
                              ),
                              Expanded(
                                child: Center(
                                  child: Text(
                                    '기록',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: c.mute,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: Center(
                                  child: Text(
                                    '계획',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      color: c.mute,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              Container(width: 1, color: c.line),
                              Expanded(
                                child: Center(
                                  child: Text(
                                    '기록',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      color: c.mute,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
            ],
          ),
        ),

        // 4) 24시간 타임라인 그리드
        Expanded(
          child: SingleChildScrollView(
            controller: _scrollCtrl,
            child: SizedBox(
              height: hourHeight * 24,
              child: Stack(
                children: [
                  Row(
                    children: [
                      if (!isSingleDay)
                        SizedBox(
                          width: leftAxisW,
                          height: hourHeight * 24,
                          child: CustomPaint(
                            painter: _TimeAxisDotsPainter(
                              hourHeight: hourHeight,
                              inkColor: c.ink,
                              muteColor: c.mute,
                              centerLabels: false,
                            ),
                          ),
                        ),
                      for (final d in days)
                        Expanded(
                          child: _buildSingleDayColumn(
                            context: context,
                            c: c,
                            st: st,
                            day: d,
                            hourHeight: hourHeight,
                            isSingleDay: isSingleDay,
                            centerAxisW: centerAxisW,
                          ),
                        ),
                    ],
                  ),

                  // 지금 시각 선 (오늘이 포함된 주/일 보기에 연한 선으로 관통 표시)
                  // 축은 달력 날짜 0~24시라 하루 시작 시각과 상관없이 달력 날짜로
                  if (days.contains(
                    StudyDateUtils.dayIndexFromEpochMs(st.nowEpochMs),
                  ))
                    Positioned(
                      key: const ValueKey('now_line'),
                      left: isSingleDay ? 0 : leftAxisW,
                      right: 0,
                      top:
                          StudyDateUtils.minuteOfDayFromEpochMs(st.nowEpochMs) /
                          60.0 *
                          hourHeight,
                      child: IgnorePointer(
                        child: Container(
                          height: 2,
                          color: c.need.withValues(alpha: 0.38),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),

        // 5) 하단 범례
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.line)),
          ),
          child: ChipRow(
            spacing: 12,
            children: [
              Text(
                '■ 측정 기록(채움)',
                style: TextStyle(fontSize: 11, color: c.mute),
              ),
              Text(
                '□ 직접 남긴 기록(점선)',
                style: TextStyle(fontSize: 11, color: c.mute),
              ),
              Text(
                '▍ 일정식 계획(왼쪽 굵은 선)',
                style: TextStyle(fontSize: 11, color: c.mute),
              ),
              if (st.plannerInputMode != .view)
                Text(
                  '빈 곳을 끌면 30분 단위로 ${st.plannerInputMode == .planEdit ? '계획' : '기록'} 입력',
                  style: TextStyle(fontSize: 11, color: c.priText),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSingleDayColumn({
    required BuildContext context,
    required AppColors c,
    required AppState st,
    required int day,
    required double hourHeight,
    required bool isSingleDay,
    required double centerAxisW,
  }) {
    final timedItems = _collectDayItems(
      st,
      day,
    ).where((x) => x.kind != 'did').toList();

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final colW = constraints.maxWidth;
        final halfGap = isSingleDay ? centerAxisW / 2 : 0.0;
        final leftPlanW = colW / 2 - halfGap;
        final rightRecLeft = colW / 2 + halfGap;
        final rightRecW = colW - rightRecLeft;

        int minuteFromDy(double dy) {
          final raw = (dy / (hourHeight * 24)) * 1440.0;
          return ((raw ~/ 30) * 30).clamp(0, 1410);
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: (details) {
            if (st.plannerInputMode == .view) {
              context.showAppSnackBar('보기 모드라 바뀌지 않아요. 자물쇠 버튼으로 모드를 바꾸세요.');
              return;
            }
            if (st.plannerInputMode == .planEdit && day < st.todayIndex) {
              context.showAppSnackBar('지난 날에는 계획을 세우지 않아요. 기록 추가(펜)로 바꿔 보세요.');
              return;
            }
            if (st.plannerInputMode == .recordAdd && day > st.todayIndex) {
              context.showAppSnackBar('아직 오지 않은 날에는 기록을 남길 수 없어요.');
              return;
            }
            final slot = minuteFromDy(details.localPosition.dy);
            setState(() {
              _dragDay = day;
              _dragAnchorMin = slot;
              _dragStartMin = slot;
              _dragEndMin = slot + 30;
            });
          },
          onVerticalDragUpdate: (details) {
            if (_dragDay != day || _dragAnchorMin == null) return;
            final slot = minuteFromDy(details.localPosition.dy);
            setState(() {
              if (slot < _dragAnchorMin!) {
                _dragStartMin = slot;
                _dragEndMin = _dragAnchorMin! + 30;
              } else {
                _dragStartMin = _dragAnchorMin!;
                _dragEndMin = math.min(1440, slot + 30);
              }
            });
          },
          onVerticalDragEnd: (_) {
            if (_dragDay == day &&
                _dragStartMin != null &&
                _dragEndMin != null) {
              final s = StudyDateUtils.formatMinutesOfDay(_dragStartMin!);
              final e = StudyDateUtils.formatMinutesOfDay(
                math.min(1439, _dragEndMin!),
              );
              final isPlan = st.plannerInputMode == .planEdit;
              setState(() {
                _dragDay = null;
                _dragAnchorMin = null;
                _dragStartMin = null;
                _dragEndMin = null;
              });
              widget.onOpenRangeInput(
                day: day,
                isPlan: isPlan,
                startHhMm: s,
                endHhMm: e,
              );
            }
          },
          child: Container(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: c.line)),
            ),
            child: Stack(
              children: [
                // 시간별 가로 격자선 & 좌우 분할선 & 드래그 시 나머지 빈 칸 회색 처리
                Positioned.fill(
                  child: CustomPaint(
                    painter: _DayTimelineGridPainter(
                      hourHeight: hourHeight,
                      lineColor: c.line,
                      isSingleDay: isSingleDay,
                      centerAxisWidth: centerAxisW,
                      dimEmptyAreas: _dragDay == day,
                      dimColor: c.ink.withValues(alpha: 0.08),
                    ),
                  ),
                ),

                // 점유 시간: 기간 템플릿의 그 요일 고정 일정
                for (final occ in st.occupiedOn(day))
                  Positioned(
                    left: 0,
                    right: 0,
                    top: (occ.s / 60.0) * hourHeight,
                    height: ((occ.e - occ.s) / 60.0) * hourHeight,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        color: AppColors.parseHex(
                          occ.colorHex,
                        ).withValues(alpha: 0.12),
                        child: Text(
                          occ.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 9.5, color: c.mute),
                        ),
                      ),
                    ),
                  ),

                // 일 보기 가운데 시간 열 ('8시' + 점 표시)
                if (isSingleDay)
                  Positioned(
                    left: leftPlanW,
                    top: 0,
                    bottom: 0,
                    width: centerAxisW,
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          color: c.bg,
                          border: Border.symmetric(
                            vertical: BorderSide(color: c.line),
                          ),
                        ),
                        child: CustomPaint(
                          painter: _TimeAxisDotsPainter(
                            hourHeight: hourHeight,
                            inkColor: c.ink,
                            muteColor: c.mute,
                            centerLabels: true,
                          ),
                        ),
                      ),
                    ),
                  ),

                // 계획 블록(왼쪽) 및 기록 블록(오른쪽)
                for (final item in timedItems)
                  Builder(
                    builder: (_) {
                      final isPlan = item.kind == 'plan';
                      // 측정 기록은 중간 노드일 수 있어 영역 색으로
                      final laneColor = item.laneId != null
                          ? (nodeDotColor(st, item.laneId) ??
                                AppColors.parseHex('#3150D0'))
                          : c.amber;
                      final top = (item.startMin / 60.0) * hourHeight;
                      final height = math.max(
                        12.0,
                        ((item.endMin - item.startMin) / 60.0) * hourHeight,
                      );

                      return Positioned(
                        left: isPlan ? 0 : rightRecLeft,
                        width: isPlan ? leftPlanW : rightRecW,
                        top: top,
                        height: height,
                        child: GestureDetector(
                          onTap: () =>
                              _showBlockDetailSheet(context, st, day, item),
                          child: CustomPaint(
                            painter: _TimeBlockBorderPainter(
                              kind: item.kind,
                              color: laneColor,
                              bgColor: c.bg,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              // 블록 높이 = 시간 길이. 넘치는 줄은 잘라서 숨긴다.
                              child: ClippedColumn(
                                children: [
                                  Text(
                                    item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: c.ink,
                                    ),
                                  ),
                                  if (item.endMin - item.startMin >= 45)
                                    Text(
                                      '${StudyDateUtils.formatMinutesOfDay(item.startMin)}–${StudyDateUtils.formatMinutesOfDay(item.endMin)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        color: c.mute,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                // 드래그 선택 중인 사각형 프리뷰
                if (_dragDay == day &&
                    _dragStartMin != null &&
                    _dragEndMin != null)
                  Positioned(
                    left: st.plannerInputMode == .planEdit ? 0 : rightRecLeft,
                    width: st.plannerInputMode == .planEdit
                        ? leftPlanW
                        : rightRecW,
                    top: (_dragStartMin! / 60.0) * hourHeight,
                    height:
                        ((_dragEndMin! - _dragStartMin!) / 60.0) * hourHeight,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: c.pri.withValues(alpha: 0.2),
                          border: Border.all(color: c.pri, width: 2),
                        ),
                        child: Text(
                          '${StudyDateUtils.formatMinutesOfDay(_dragStartMin!)}–${StudyDateUtils.formatMinutesOfDay(_dragEndMin!)}',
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

class _TimeAxisDotsPainter extends CustomPainter {
  const _TimeAxisDotsPainter({
    required this.hourHeight,
    required this.inkColor,
    required this.muteColor,
    required this.centerLabels,
  });

  final double hourHeight;
  final Color inkColor;
  final Color muteColor;
  final bool centerLabels;

  @override
  void paint(Canvas canvas, Size size) {
    // 1시간 큰 점, 30분 중간 점, 5분 작은 점
    for (int m = 0; m <= 1440; m += 5) {
      final y = (m / 60.0) * hourHeight;
      final isHour = m % 60 == 0;
      final isHalf = m % 30 == 0;
      if (centerLabels && (isHour || m % 60 == 5 || m % 60 == 55)) continue;

      final r = isHour ? 2.6 : (isHalf ? 1.7 : 1.0);
      final dotX = centerLabels ? size.width / 2 : size.width - 6;
      canvas.drawCircle(
        Offset(dotX, y),
        r,
        Paint()
          ..color = isHour
              ? inkColor
              : muteColor.withValues(alpha: isHalf ? 0.85 : 0.55),
      );
    }

    // '8시'처럼 시만 표기
    for (int h = 1; h < 24; h++) {
      final y = h * hourHeight;
      final tp = TextPainter(
        text: TextSpan(
          text: '$h시',
          style: TextStyle(
            fontSize: 10,
            color: centerLabels ? inkColor : muteColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      if (centerLabels) {
        final tx = (size.width - tp.width) / 2;
        tp.paint(canvas, Offset(tx, y - tp.height / 2));
        canvas.drawCircle(Offset(tx - 5, y), 2.5, Paint()..color = inkColor);
        canvas.drawCircle(
          Offset(tx + tp.width + 5, y),
          2.5,
          Paint()..color = inkColor,
        );
      } else {
        tp.paint(canvas, Offset(size.width - tp.width - 13, y - tp.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TimeAxisDotsPainter oldDelegate) => false;
}

class _DayTimelineGridPainter extends CustomPainter {
  const _DayTimelineGridPainter({
    required this.hourHeight,
    required this.lineColor,
    required this.isSingleDay,
    required this.centerAxisWidth,
    required this.dimEmptyAreas,
    required this.dimColor,
  });

  final double hourHeight;
  final Color lineColor;
  final bool isSingleDay;
  final double centerAxisWidth;
  final bool dimEmptyAreas;
  final Color dimColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (dimEmptyAreas) {
      canvas.drawRect(Offset.zero & size, Paint()..color = dimColor);
    }
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1;
    for (int h = 1; h <= 24; h++) {
      final y = h * hourHeight;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
    if (!isSingleDay) {
      canvas.drawLine(
        Offset(size.width / 2, 0),
        Offset(size.width / 2, size.height),
        linePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DayTimelineGridPainter oldDelegate) =>
      oldDelegate.dimEmptyAreas != dimEmptyAreas;
}

/// ver.1.0.1 기록 시각 구분:
/// - 측정 기록(meas): 색상 채움 + 왼쪽 굵은 선
/// - 직접 남긴 기록(typed): 점선 테두리 + 옅은 채움
/// - 일정식 계획(plan): 흰 바탕 + 왼쪽 굵은 선
class _TimeBlockBorderPainter extends CustomPainter {
  const _TimeBlockBorderPainter({
    required this.kind,
    required this.color,
    required this.bgColor,
  });

  final String kind;
  final Color color;
  final Color bgColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (kind == 'meas') {
      canvas.drawRect(
        rect,
        Paint()
          ..color = Color.alphaBlend(color.withValues(alpha: 0.28), bgColor),
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      canvas.drawRect(
        Rect.fromLTWH(0, 0, 3, size.height),
        Paint()..color = color,
      );
    } else if (kind == 'typed') {
      canvas.drawRect(
        rect,
        Paint()
          ..color = Color.alphaBlend(color.withValues(alpha: 0.13), bgColor),
      );
      final dashPaint = Paint()
        ..color = color
        ..strokeWidth = 1.2;
      const dash = 4.0;
      const gap = 3.0;
      for (double x = 0; x < size.width; x += dash + gap) {
        canvas.drawLine(
          Offset(x, 0),
          Offset(math.min(size.width, x + dash), 0),
          dashPaint,
        );
        canvas.drawLine(
          Offset(x, size.height),
          Offset(math.min(size.width, x + dash), size.height),
          dashPaint,
        );
      }
      for (double y = 0; y < size.height; y += dash + gap) {
        canvas.drawLine(
          Offset(0, y),
          Offset(0, math.min(size.height, y + dash)),
          dashPaint,
        );
        canvas.drawLine(
          Offset(size.width, y),
          Offset(size.width, math.min(size.height, y + dash)),
          dashPaint,
        );
      }
    } else {
      // 일정식 계획: 흰 바탕 + 왼쪽 굵은 선
      canvas.drawRect(rect, Paint()..color = bgColor);
      canvas.drawRect(
        rect,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      canvas.drawRect(
        Rect.fromLTWH(0, 0, 3.5, size.height),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TimeBlockBorderPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}

/// 4) 가로 간트 보기 (연 | 월 | 주 | 일 단위, 특이사항 줄, 영역 접기, 진도 채움 막대)
class HorizontalGanttView extends ConsumerStatefulWidget {
  const HorizontalGanttView({
    super.key,
    required this.onTapBar,
    required this.onTapCheck,
    required this.onTapEmptyRowDay,
  });

  final ValueChanged<PlanBar> onTapBar;
  final ValueChanged<PlanCheckItem> onTapCheck;
  final void Function(String laneId, int day) onTapEmptyRowDay;

  @override
  ConsumerState<HorizontalGanttView> createState() =>
      _HorizontalGanttViewState();
}

class _HorizontalGanttViewState extends ConsumerState<HorizontalGanttView> {
  String _scale = 'week'; // 'year' | 'month' | 'week' | 'day'
  final Set<String> _foldedAreas = {};
  final ScrollController _hCtrl = ScrollController(initialScrollOffset: 240);

  @override
  void dispose() {
    _hCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final (from: startDay, to: endDay) = ganttRange(st);
    final totalDays = endDay - startDay + 1;
    final dayWidth = _scale == 'day'
        ? 30.0
        : (_scale == 'week' ? 12.0 : (_scale == 'month' ? 4.0 : 1.4));
    final timelineW = totalDays * dayWidth;
    final leftLabelW = context.bodyWindowSize.isCompact ? 112.0 : 164.0;
    const rowHeight = 34.0;

    final areaGroups = <String, List<LaneTarget>>{};
    for (final l in st.lanes.where((x) => !x.isHidden)) {
      areaGroups.putIfAbsent(l.area, () => []).add(l);
    }
    final orderedAreas = areaGroups.keys.toList()
      ..sort(
        (a, b) => st
            .areaRankAt(st.todayIndex, a)
            .compareTo(st.areaRankAt(st.todayIndex, b)),
      );

    final selectedBar = st.selectedBarId == null
        ? null
        : st.bars.where((b) => b.id == st.selectedBarId).firstOrNull;

    return Column(
      children: [
        // 상단 단위 전환 바 (연 | 월 | 주 | 일)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              SegmentedButton<String>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(value: 'year', label: Text('연')),
                  ButtonSegment(value: 'month', label: Text('월')),
                  ButtonSegment(value: 'week', label: Text('주')),
                  ButtonSegment(value: 'day', label: Text('일')),
                ],
                selected: {_scale},
                onSelectionChanged: (s) => setState(() => _scale = s.first),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  selectedBar != null
                      ? '${selectedBar.title} · ${StudyDateUtils.formatMonthDayWeek(selectedBar.startDay)} ~ ${StudyDateUtils.formatMonthDayWeek(selectedBar.endDay)}'
                      : '막대를 누르면 정확한 날짜가 보여요',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: c.mute),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 왼쪽 고정 이름 열
                SizedBox(
                  width: leftLabelW,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 44,
                        padding: const EdgeInsets.all(10),
                        alignment: Alignment.bottomLeft,
                        decoration: BoxDecoration(
                          color: c.surf,
                          border: Border(
                            right: BorderSide(color: c.line),
                            bottom: BorderSide(color: c.line),
                          ),
                        ),
                        child: Text(
                          '영역 · 대상',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: c.mute),
                        ),
                      ),
                      Container(
                        height: 28,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        alignment: Alignment.centerLeft,
                        decoration: BoxDecoration(
                          color: c.bg,
                          border: Border(
                            right: BorderSide(color: c.line),
                            bottom: BorderSide(color: c.line),
                          ),
                        ),
                        child: Text(
                          '특이사항',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: c.mute),
                        ),
                      ),
                      for (final area in orderedAreas) ...[
                        InkWell(
                          onTap: () => setState(() {
                            if (_foldedAreas.contains(area)) {
                              _foldedAreas.remove(area);
                            } else {
                              _foldedAreas.add(area);
                            }
                          }),
                          child: Container(
                            height: 28,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: c.surf,
                              border: Border(
                                right: BorderSide(color: c.line),
                                bottom: BorderSide(color: c.line),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _foldedAreas.contains(area)
                                      ? LucideIcons.chevronRight
                                      : LucideIcons.chevronDown,
                                  size: 14,
                                  color: c.mute,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    area,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: c.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (!_foldedAreas.contains(area))
                          for (final lane in areaGroups[area]!)
                            Container(
                              height: rowHeight,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              decoration: BoxDecoration(
                                color: c.bg,
                                border: Border(
                                  right: BorderSide(color: c.line),
                                  bottom: BorderSide(color: c.line),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: AppColors.parseHex(lane.colorHex),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      lane.shortLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: c.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                      ],
                    ],
                  ),
                ),

                // 오른쪽 가로 스크롤 간트 타임라인
                Expanded(
                  child: SingleChildScrollView(
                    controller: _hCtrl,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: timelineW,
                      child: Stack(
                        children: [
                          Column(
                            children: [
                              // 월 헤더
                              Container(
                                height: 44,
                                decoration: BoxDecoration(
                                  color: c.surf,
                                  border: Border(
                                    bottom: BorderSide(color: c.line),
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    for (int d = startDay; d <= endDay; d++)
                                      if (StudyDateUtils.dateFromDayIndex(
                                                d,
                                              ).day ==
                                              1 ||
                                          d == startDay)
                                        Positioned(
                                          left: (d - startDay) * dayWidth + 4,
                                          top: 6,
                                          child: Text(
                                            '${StudyDateUtils.dateFromDayIndex(d).year}.${StudyDateUtils.dateFromDayIndex(d).month}월',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: c.ink,
                                            ),
                                          ),
                                        ),
                                  ],
                                ),
                              ),

                              // 특이사항 줄
                              Container(
                                height: 28,
                                decoration: BoxDecoration(
                                  color: c.bg,
                                  border: Border(
                                    bottom: BorderSide(color: c.line),
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    for (final r in st.reasons)
                                      if (r.endDay >= startDay &&
                                          r.startDay <= endDay)
                                        Positioned(
                                          left:
                                              (r.startDay - startDay) *
                                              dayWidth,
                                          top: 4,
                                          bottom: 4,
                                          width: math.max(
                                            10,
                                            r.spanDays * dayWidth,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: c.reason.withValues(
                                                alpha: 0.35,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              r.text,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: c.ink,
                                              ),
                                            ),
                                          ),
                                        ),
                                    for (final ck in st.checks.where(
                                      (x) =>
                                          x.isOpen &&
                                          x.day >= startDay &&
                                          x.day <= endDay,
                                    ))
                                      Positioned(
                                        left:
                                            (ck.day - startDay) * dayWidth +
                                            dayWidth / 2 -
                                            7,
                                        top: 7,
                                        child: GestureDetector(
                                          onTap: () => widget.onTapCheck(ck),
                                          child: Container(
                                            width: 14,
                                            height: 14,
                                            decoration: BoxDecoration(
                                              color: c.bg,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              border: Border.all(
                                                color: ck.status == .needReason
                                                    ? c.need
                                                    : c.amber,
                                                width: 2,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),

                              // 영역 & 대상 줄들
                              for (final area in orderedAreas) ...[
                                Container(
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: c.surf,
                                    border: Border(
                                      bottom: BorderSide(color: c.line),
                                    ),
                                  ),
                                  child: Builder(
                                    builder: (_) {
                                      final areaLanes = areaGroups[area]!
                                          .map((l) => l.id)
                                          .toSet();
                                      final bs = st.bars
                                          .where(
                                            (b) => areaLanes.contains(b.laneId),
                                          )
                                          .toList();
                                      if (bs.isEmpty) {
                                        return const SizedBox.shrink();
                                      }
                                      final minS = bs
                                          .map((b) => b.startDay)
                                          .reduce(math.min);
                                      final maxE = bs
                                          .map((b) => b.endDay)
                                          .reduce(math.max);
                                      final col = areaColorOf(st, area);
                                      return Stack(
                                        children: [
                                          Positioned(
                                            left: (minS - startDay) * dayWidth,
                                            top: 9,
                                            height: 10,
                                            width: math.max(
                                              8,
                                              (maxE - minS + 1) * dayWidth,
                                            ),
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: col.withValues(
                                                  alpha: 0.3,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(5),
                                                border: Border.all(color: col),
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                                if (!_foldedAreas.contains(area))
                                  for (final lane in areaGroups[area]!)
                                    GestureDetector(
                                      behavior: HitTestBehavior.translucent,
                                      onTapUp: (d) {
                                        final clickedDay =
                                            startDay +
                                            (d.localPosition.dx / dayWidth)
                                                .floor();
                                        widget.onTapEmptyRowDay(
                                          lane.id,
                                          clickedDay,
                                        );
                                      },
                                      child: Container(
                                        height: rowHeight,
                                        decoration: BoxDecoration(
                                          border: Border(
                                            bottom: BorderSide(color: c.line),
                                          ),
                                        ),
                                        child: Stack(
                                          children: [
                                            for (final b in st.bars.where(
                                              (x) =>
                                                  x.laneId == lane.id &&
                                                  x.endDay >= startDay &&
                                                  x.startDay <= endDay,
                                            ))
                                              Positioned(
                                                left:
                                                    (b.startDay - startDay) *
                                                    dayWidth,
                                                top: 5,
                                                height: 24,
                                                width: math.max(
                                                  dayWidth,
                                                  (b.endDay - b.startDay + 1) *
                                                      dayWidth,
                                                ),
                                                child: GestureDetector(
                                                  onTap: () =>
                                                      widget.onTapBar(b),
                                                  child: _GanttProgressBar(
                                                    bar: b,
                                                    progress: st.progressOf(b),
                                                    color: AppColors.parseHex(
                                                      lane.colorHex,
                                                    ),
                                                    selected:
                                                        st.selectedBarId ==
                                                        b.id,
                                                  ),
                                                ),
                                              ),
                                            for (final rec
                                                in st.plannerRecords.where(
                                                  (r) =>
                                                      r.laneId == lane.id &&
                                                      r.day >= startDay &&
                                                      r.day <= endDay,
                                                ))
                                              Positioned(
                                                left:
                                                    (rec.day - startDay) *
                                                        dayWidth +
                                                    dayWidth / 2 -
                                                    2,
                                                bottom: 2,
                                                child: Container(
                                                  width: 4,
                                                  height: 4,
                                                  decoration: BoxDecoration(
                                                    color: AppColors.parseHex(
                                                      lane.colorHex,
                                                    ),
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                              ],
                            ],
                          ),

                          // 오늘 세로선
                          Positioned(
                            left:
                                (st.todayIndex - startDay) * dayWidth +
                                dayWidth / 2,
                            top: 44,
                            bottom: 0,
                            child: IgnorePointer(
                              child: Container(width: 2, color: c.need),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GanttProgressBar extends StatelessWidget {
  const _GanttProgressBar({
    required this.bar,
    required this.progress,
    required this.color,
    required this.selected,
  });

  final PlanBar bar;

  /// 0~1 진행(PlanProgress.progressOf)
  final double progress;
  final Color color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pr = progress;
    return Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: selected ? c.ink : color,
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          if (pr > 0)
            FractionallySizedBox(
              widthFactor: pr,
              heightFactor: 1,
              child: Container(color: color.withValues(alpha: 0.34)),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              bar.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: c.ink),
            ),
          ),
        ],
      ),
    );
  }
}
