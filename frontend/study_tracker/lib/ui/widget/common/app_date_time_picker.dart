// 앱 전용 일시 고르기 창(issues_1208 X). 날짜를 고르는 모든 곳이 이 창
// 하나를 쓴다. 달력은 설정의 주 시작 요일부터, 빨간 날은 AppState.isRedDay를
// 따른다. 시각까지 고르면 하루 시작 시각부터 다음 하루 시작 전까지(자정을
// 넘긴 새벽 포함) 고르고, 고른 일시 하나(epoch ms)를 돌려준다.
import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/app_state.dart';
import '../../../models/day_window.dart';

/// 날짜만 고른다. 고른 날(달력 날짜 번호), 취소하면 null.
Future<int?> pickAppDate(
  BuildContext context, {
  required int initialDay,
  String? title,
}) async {
  final r = await showDialog<_Picked>(
    context: context,
    builder: (_) => _AppDateTimeDialog(
      title: title ?? '날짜 고르기',
      initialDay: initialDay,
      initialOffset: null,
    ),
  );
  return r?.day;
}

/// 날짜와 시각을 고른다. 고른 일시(epoch ms), 취소하면 null.
/// 시각은 고른 날의 하루 시작 시각부터 24시간 안이다(다음 날 새벽 포함).
Future<int?> pickAppDateTime(
  BuildContext context,
  WidgetRef ref, {
  required int initialMs,
  String? title,
}) async {
  final st = ref.read(appStateProvider);
  final day = st.dayOf(initialMs);
  final w = DayWindow.of(st, day);
  final offset = ((initialMs - w.fromMs) ~/ 60000).clamp(0, minutesPerDay - 1);
  final r = await showDialog<_Picked>(
    context: context,
    builder: (_) => _AppDateTimeDialog(
      title: title ?? '일시 고르기',
      initialDay: day,
      initialOffset: offset,
    ),
  );
  if (r == null) return null;
  return DayWindow.of(st, r.day).epochAt(r.offset!);
}

/// 창이 돌려주는 값: 날(하루 번호)과 하루 창 안 자리(분, 시각을 고를 때만)
typedef _Picked = ({int day, int? offset});

class _AppDateTimeDialog extends ConsumerStatefulWidget {
  const _AppDateTimeDialog({
    required this.title,
    required this.initialDay,
    required this.initialOffset,
  });

  final String title;
  final int initialDay;

  /// null이면 날짜만 고른다
  final int? initialOffset;

  @override
  ConsumerState<_AppDateTimeDialog> createState() => _AppDateTimeDialogState();
}

class _AppDateTimeDialogState extends ConsumerState<_AppDateTimeDialog> {
  late int _day = widget.initialDay;
  late int? _offset = widget.initialOffset;

  /// 보고 있는 달(그달 1일의 날짜)
  late DateTime _month = () {
    final d = StudyDateUtils.dateFromDayIndex(widget.initialDay);
    return DateTime.utc(d.year, d.month);
  }();

  late final FixedExtentScrollController _hourCtrl;
  late final FixedExtentScrollController _minuteCtrl;

  bool get _withTime => widget.initialOffset != null;

  /// 하루 시작 시각(시계 분). 시각 목록은 이 시각의 시부터 24시간.
  int get _startMin => DayWindow.of(ref.read(appStateProvider), _day).startMin;

  @override
  void initState() {
    super.initState();
    final st = ref.read(appStateProvider);
    final w = DayWindow.of(st, _day);
    final clock = w.clockOfOffset(_offset ?? 0);
    _hourCtrl = FixedExtentScrollController(
      initialItem: _hourIndexOf(clock ~/ 60, w.startMin),
    );
    _minuteCtrl = FixedExtentScrollController(initialItem: clock % 60);
  }

  @override
  void dispose() {
    _hourCtrl.dispose();
    _minuteCtrl.dispose();
    super.dispose();
  }

  /// 시 목록은 하루 시작 시각의 시부터: [hour]가 놓이는 자리
  static int _hourIndexOf(int hour, int startMin) =>
      (hour - startMin ~/ 60 + 24) % 24;

  static int _hourAt(int index, int startMin) => (startMin ~/ 60 + index) % 24;

  /// 지금 고른 시·분 → 하루 창 안 자리
  void _setClock({int? hour, int? minute}) {
    final w = DayWindow.of(ref.read(appStateProvider), _day);
    final clock = w.clockOfOffset(_offset ?? 0);
    final h = hour ?? clock ~/ 60, m = minute ?? clock % 60;
    setState(() => _offset = w.offsetOfClock(h * 60 + m));
  }

  void _shiftMonth(int by) =>
      setState(() => _month = DateTime.utc(_month.year, _month.month + by));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final first = StudyDateUtils.dayIndexFromDate(_month);
    final lead = ((first % 7) - st.weekStartDay + 7) % 7;
    final gridStart = first - lead;

    // 고른 일시 한 줄: 시각이 하루 시작보다 이르면 다음 달력 날짜(새벽)
    final pickedMs = _withTime
        ? DayWindow.of(st, _day).epochAt(_offset!)
        : null;
    final summary = pickedMs == null
        ? StudyDateUtils.formatMonthDayWeek(_day)
        : '${StudyDateUtils.formatYmdWeekFromEpochMs(pickedMs)} '
              '${StudyDateUtils.formatHmFromEpochMs(pickedMs)}';

    /// [height]가 있으면 그 높이 안에 6주를 나눠 넣는다(폰 가로). 없으면
    /// 칸 폭만큼(최대 40) 높이로.
    Widget calendar(double width, [double? height]) {
      final cell = width / 7;
      List<Widget> weeks(double rowH) => [
        for (var r = 0; r < 6; r++)
          CalendarWeekRow(
            st: st,
            firstDay: gridStart + r * 7,
            cellWidth: cell,
            rowHeight: rowH,
            month: _month.month,
            selectedDay: _day,
            keyed: true,
            onTapDay: (d) => setState(() {
              _day = d;
              final date = StudyDateUtils.dateFromDayIndex(d);
              if (date.month != _month.month) {
                _month = DateTime.utc(date.year, date.month);
              }
            }),
          ),
      ];

      final body = <Widget>[
        Row(
          children: [
            IconButton(
              key: const ValueKey('dtp_prev'),
              tooltip: '이전 달',
              visualDensity: VisualDensity.compact,
              onPressed: () => _shiftMonth(-1),
              icon: const Icon(LucideIcons.chevronLeft, size: 18),
            ),
            Expanded(
              child: Text(
                '${_month.year}년 ${_month.month}월',
                key: const ValueKey('dtp_month'),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
            ),
            IconButton(
              key: const ValueKey('dtp_next'),
              tooltip: '다음 달',
              visualDensity: VisualDensity.compact,
              onPressed: () => _shiftMonth(1),
              icon: const Icon(LucideIcons.chevronRight, size: 18),
            ),
          ],
        ),
        CalendarWeekdayRow(st: st, cellWidth: cell, keyed: true),
        if (height == null)
          ...weeks(math.min(cell, 40.0))
        else
          Expanded(
            child: LayoutBuilder(
              builder: (context, g) =>
                  Column(children: weeks(math.min(cell, g.maxHeight / 6))),
            ),
          ),
      ];
      final grid = Column(
        mainAxisSize: height == null ? MainAxisSize.min : MainAxisSize.max,
        children: body,
      );
      return height == null ? grid : SizedBox(height: height, child: grid);
    }

    Widget timeWheels(double height) {
      final startMin = _startMin;
      Widget wheel({
        required Key key,
        required FixedExtentScrollController controller,
        required int count,
        required String Function(int) label,
        required ValueChanged<int> onChanged,
      }) => SizedBox(
        height: height,
        child: CupertinoPicker(
          key: key,
          scrollController: controller,
          itemExtent: 32,
          onSelectedItemChanged: onChanged,
          children: [
            for (var i = 0; i < count; i++)
              Center(
                child: Text(
                  label(i),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, color: c.ink),
                ),
              ),
          ],
        ),
      );

      return Row(
        children: [
          Expanded(
            flex: 3,
            child: wheel(
              key: const ValueKey('dtp_hour'),
              controller: _hourCtrl,
              count: 24,
              label: (i) {
                final h = _hourAt(i, startMin);
                // 하루 시작보다 이른 시는 자정을 넘긴 다음 날 새벽
                final next = h * 60 + 59 < startMin;
                return '${h.toString().padLeft(2, '0')}시${next ? ' (다음 날)' : ''}';
              },
              onChanged: (i) => _setClock(hour: _hourAt(i, startMin)),
            ),
          ),
          Expanded(
            flex: 2,
            child: wheel(
              key: const ValueKey('dtp_minute'),
              controller: _minuteCtrl,
              count: 60,
              label: (i) => '${i.toString().padLeft(2, '0')}분',
              onChanged: (i) => _setClock(minute: i),
            ),
          ),
        ],
      );
    }

    final head = Text(
      summary,
      key: const ValueKey('dtp_summary'),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 13, color: c.priText),
    );
    // 폰 가로(낮은 창)에서 시각까지 고르면 달력 왼쪽, 시각 오른쪽
    final size = MediaQuery.sizeOf(context);
    final side = _withTime && size.width > size.height;
    return Dialog(
      key: const ValueKey('dtp_dialog'),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: side ? 620 : 360),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 4),
              head,
              // 내용만 밀리고 버튼은 고정
              Flexible(
                child: LayoutBuilder(
                  builder: (context, cons) {
                    final width = cons.maxWidth;
                    if (side) {
                      // 남는 높이 안에 달력과 시각을 나란히(밀지 않음)
                      final h = math.min(cons.maxHeight, 360.0);
                      final calW = width * 0.58;
                      return SizedBox(
                        height: h,
                        child: Row(
                          children: [
                            SizedBox(width: calW, child: calendar(calW, h)),
                            SizedBox(width: width * 0.03),
                            Expanded(child: timeWheels(h)),
                          ],
                        ),
                      );
                    }
                    return SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          calendar(width),
                          if (_withTime) ...[
                            const SizedBox(height: 8),
                            timeWheels(128),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: TextButton(
                      key: const ValueKey('dtp_cancel'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(
                        '취소',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FilledButton(
                      key: const ValueKey('dtp_ok'),
                      onPressed: () => Navigator.of(
                        context,
                      ).pop<_Picked>((day: _day, offset: _offset)),
                      child: const Text(
                        '확인',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 달력 요일 머리 한 줄: 설정의 주 시작 요일부터, 빨간 요일은 빨강.
/// 일시 고르기 창과 나에게 맞추기 미리보기가 같이 쓴다.
class CalendarWeekdayRow extends StatelessWidget {
  const CalendarWeekdayRow({
    super.key,
    required this.st,
    required this.cellWidth,
    this.weekStart,
    this.keyed = false,
  });

  final AppState st;
  final double cellWidth;

  /// 주 시작 요일(0=월). 없으면 설정값.
  final int? weekStart;

  /// true면 칸마다 `dtp_weekday_$i` 키
  final bool keyed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final start = weekStart ?? st.weekStartDay;
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          SizedBox(
            width: cellWidth,
            height: 22,
            child: Center(
              child: Text(
                StudyDateUtils.weekdaysKo[(start + i) % 7],
                key: keyed ? ValueKey('dtp_weekday_$i') : null,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: st.redDays.redWeekday((start + i) % 7)
                      ? c.redDay
                      : c.mute,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 달력 한 주(7칸): [firstDay]부터. 빨간 날은 [AppState.isRedDay], 오늘은
/// 프라임 색 고리, 고른 날은 프라임 색 채움. [month]가 있으면 그 달 밖의
/// 날은 흐리게.
class CalendarWeekRow extends StatelessWidget {
  const CalendarWeekRow({
    super.key,
    required this.st,
    required this.firstDay,
    required this.cellWidth,
    required this.rowHeight,
    this.month,
    this.selectedDay,
    this.onTapDay,
    this.keyed = false,
  });

  final AppState st;
  final int firstDay;
  final double cellWidth;
  final double rowHeight;
  final int? month;
  final int? selectedDay;
  final ValueChanged<int>? onTapDay;

  /// true면 날마다 `dtp_day_$day` 키
  final bool keyed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final today = st.todayIndex;
    Widget dayCell(int d) {
      final date = StudyDateUtils.dateFromDayIndex(d);
      final inMonth = month == null || date.month == month;
      final selected = d == selectedDay;
      final isToday = d == today;
      final color = selected
          ? c.onPri
          : st.isRedDay(d)
          ? c.redDay
          : c.ink;
      return SizedBox(
        width: cellWidth,
        height: rowHeight,
        child: Center(
          child: InkResponse(
            key: keyed ? ValueKey('dtp_day_$d') : null,
            radius: rowHeight / 2,
            onTap: onTapDay == null ? null : () => onTapDay!(d),
            child: Container(
              width: rowHeight - 4,
              height: rowHeight - 4,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? c.pri : null,
                border: isToday && !selected
                    ? Border.all(color: c.pri, width: 1.5)
                    : null,
              ),
              child: Center(
                child: Text(
                  '${date.day}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected || isToday
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: inMonth || selected
                        ? color
                        : color.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(children: [for (var k = 0; k < 7; k++) dayCell(firstDay + k)]);
  }
}
