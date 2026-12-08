// 템플릿 탭의 날짜 항목·D-day(issues_1208 L-4, issues_1208b AT-2): 목록 줄과
// 넣기·고치기 창.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/new_id.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/area_color.dart';
import '../../../models/calendar_marks.dart';
import '../../widget/common/allow_wrap.dart';
import '../../widget/common/app_date_time_picker.dart';
import '../../widget/common/app_text_controller.dart';
import '../../widget/common/chip_row.dart';
import '../../widget/common/color_choice.dart';
import '../../widget/common/date_time_range_fields.dart';
import '../../widget/common/segment_choice.dart';

/// 반복 규칙을 한 줄 글로
String repeatRuleText(RepeatRule e) {
  final day = e.fromEnd
      ? (e.day == 0 ? '마지막 날' : '마지막 날 ${e.day}일 전')
      : '${e.day}일';
  return switch (e.repeat) {
    .yearly => '매년 ${e.monthList.first}월 $day',
    .monthly => '매월 $day',
    .months => '${e.monthList.join('·')}월 $day',
    .everyN => '${e.startMonth}월부터 ${e.step}개월마다 $day',
  };
}

String _dayText(int d) =>
    '${StudyDateUtils.isoFromDayIndex(d)}(${StudyDateUtils.weekdayOf(d)})';

/// 날짜 항목이 드는 때를 한 줄 글로
String dateItemWhenText(DateItem e) => switch (e.when) {
  OnceDays(:final startDay, :final endDay) =>
    startDay == endDay
        ? _dayText(startDay)
        : '${_dayText(startDay)} ~ ${_dayText(endDay)}',
  OnceTimed(:final startMs, :final endMs) =>
    '${StudyDateUtils.isoFromDayIndex(StudyDateUtils.dayIndexFromDate(StudyDateUtils.localFieldsOf(startMs)))} '
        '${StudyDateUtils.formatHmFromEpochMs(startMs)} ~ '
        '${StudyDateUtils.isoFromDayIndex(StudyDateUtils.dayIndexFromDate(StudyDateUtils.localFieldsOf(endMs)))} '
        '${StudyDateUtils.formatHmFromEpochMs(endMs)}',
  Repeating(:final rule, :final spanDays) =>
    spanDays == 1
        ? repeatRuleText(rule)
        : '${repeatRuleText(rule)}부터 $spanDays일',
};

/// D-day 방향 칸 글자
const _ddayCountChoices = [
  (DDayCount.before, '남은 날'),
  (DDayCount.after, '지난 날'),
  (DDayCount.both, '둘 다'),
];

/// D-day 기준일·방향·간격을 한 줄 글로
String ddayRuleText(DDay d) {
  final dir = _ddayCountChoices.firstWhere((x) => x.$1 == d.count).$2;
  return '${StudyDateUtils.isoFromDayIndex(d.baseDay)} · $dir · ${d.step}일마다';
}

/// 템플릿 탭의 목록 한 줄: [색 점] 이름(왼쪽) + 규칙(오른쪽 흐리게), 누르면 고치기
class CalendarMarkRow extends StatelessWidget {
  const CalendarMarkRow({
    super.key,
    required this.title,
    required this.detail,
    required this.onTap,
    this.color,
  });

  /// 이름 앞 색 점(날짜 항목)
  final Color? color;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            if (color case final dot?) ...[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: c.mute),
              ),
            ),
            const SizedBox(width: 4),
            Icon(LucideIcons.chevronRight, size: 16, color: c.mute),
          ],
        ),
      ),
    );
  }
}

/// 목록 끝의 '추가' 버튼
class CalendarMarkAddButton extends StatelessWidget {
  const CalendarMarkAddButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(LucideIcons.plus, size: 16),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
  );
}

// ── 창 공통 ──

/// 왼쪽 라벨 + 오른쪽 입력 한 줄
Widget _field(String label, Widget control) => Padding(
  padding: const EdgeInsets.only(top: 8),
  child: Row(
    children: [
      SizedBox(
        width: 72,
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      const SizedBox(width: 8),
      Expanded(child: control),
    ],
  ),
);

Widget _dropdown<T>({
  required Key key,
  required T value,
  required List<(T, String)> items,
  required ValueChanged<T> onChanged,
}) => DropdownButton<T>(
  key: key,
  value: value,
  isExpanded: true,
  items: [
    for (final (v, l) in items)
      DropdownMenuItem(
        value: v,
        child: Text(l, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
  ],
  onChanged: (v) {
    if (v != null) onChanged(v);
  },
);

/// 고치기 창 버튼 줄: 왼쪽 '삭제'(고칠 때만), 오른쪽 취소·저장
Widget _actions({
  required BuildContext ctx,
  required String keyPrefix,
  required VoidCallback? onDelete,
  required VoidCallback? onSave,
}) {
  final danger = Theme.of(ctx).colorScheme.error;
  return Row(
    children: [
      Expanded(
        child: onDelete == null
            ? const SizedBox.shrink()
            : Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  key: ValueKey('${keyPrefix}_delete'),
                  style: TextButton.styleFrom(foregroundColor: danger),
                  onPressed: onDelete,
                  child: const Text(
                    '삭제',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
      ),
      TextButton(
        onPressed: () => Navigator.pop(ctx),
        child: const Text('취소', maxLines: 1),
      ),
      FilledButton(
        key: ValueKey('${keyPrefix}_save'),
        onPressed: onSave,
        child: const Text('저장', maxLines: 1),
      ),
    ],
  );
}

/// '[name]' 삭제 확인. 지우면 true.
Future<bool> _confirmDelete(BuildContext context, String name) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text("'$name' 삭제", maxLines: 1, overflow: TextOverflow.ellipsis),
      content: const SingleChildScrollView(
        child: AllowWrap(child: Text('달력에서 사라지고 되돌릴 수 없어요.')),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('취소', maxLines: 1),
        ),
        FilledButton(
          key: const ValueKey('mark_delete_confirm'),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('삭제', maxLines: 1),
        ),
      ],
    ),
  );
  return ok ?? false;
}

// ── D-day ──

/// D-day 넣기([existing]이 null) 또는 고치기 창
Future<void> editDDay(BuildContext context, WidgetRef ref, {DDay? existing}) =>
    showDialog<void>(
      context: context,
      builder: (_) => _DDayDialog(existing: existing),
    );

class _DDayDialog extends ConsumerStatefulWidget {
  const _DDayDialog({this.existing});

  final DDay? existing;

  @override
  ConsumerState<_DDayDialog> createState() => _DDayDialogState();
}

class _DDayDialogState extends ConsumerState<_DDayDialog> {
  late final _name = AppTextEditingController(
    text: widget.existing?.name ?? '',
  );
  late final _step = AppTextEditingController(
    text: widget.existing?.step.toString() ?? '',
  );
  late int _base =
      widget.existing?.baseDay ?? ref.read(appStateProvider).todayIndex;
  late DDayCount _count = widget.existing?.count ?? DDayCount.before;

  @override
  void dispose() {
    _name.dispose();
    _step.dispose();
    super.dispose();
  }

  Future<void> _pickBase() async {
    final picked = await pickAppDate(context, initialDay: _base, title: '기준일');
    if (picked != null) setState(() => _base = picked);
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    final notifier = ref.read(appStateProvider.notifier);
    final n = int.tryParse(_step.text.trim());
    final valid = _name.text.trim().isNotEmpty && n != null && n >= 1;
    return AlertDialog(
      key: const ValueKey('dday_dialog'),
      title: Text(
        existing == null ? 'D-day 추가' : 'D-day 고치기',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey('dday_name'),
              controller: _name,
              maxLines: 1,
              decoration: const InputDecoration(
                labelText: '이름',
                hintText: '예: 수능',
              ),
              onChanged: (_) => setState(() {}),
            ),
            _field(
              '기준 날짜',
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(
                  key: const ValueKey('dday_base'),
                  onPressed: _pickBase,
                  child: Text(
                    StudyDateUtils.isoFromDayIndex(_base),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: SegmentChoice<DDayCount>(
                choices: _ddayCountChoices,
                value: _count,
                keyOf: (v) => ValueKey('dday_count_${v.key}'),
                onTap: (v) => setState(() => _count = v),
              ),
            ),
            _field(
              '간격(일)',
              TextField(
                key: const ValueKey('dday_step'),
                controller: _step,
                maxLines: 1,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: '예: 100'),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
      ),
      actions: [
        _actions(
          ctx: context,
          keyPrefix: 'dday',
          onDelete: existing == null
              ? null
              : () async {
                  if (!await _confirmDelete(context, existing.name)) return;
                  notifier.deleteDDay(existing.id);
                  if (context.mounted) Navigator.pop(context);
                },
          onSave: !valid
              ? null
              : () {
                  notifier.saveDDay(
                    DDay(
                      id: existing?.id ?? newId('dd'),
                      name: _name.text.trim(),
                      baseDay: _base,
                      step: n,
                      count: _count,
                    ),
                  );
                  Navigator.pop(context);
                },
        ),
      ],
    );
  }
}

// ── 날짜 항목 ──

/// 날짜 항목 넣기([existing]이 null) 또는 고치기 창
Future<void> editDateItem(
  BuildContext context,
  WidgetRef ref, {
  DateItem? existing,
}) => showDialog<void>(
  context: context,
  builder: (_) => _DateItemDialog(existing: existing),
);

class _DateItemDialog extends ConsumerStatefulWidget {
  const _DateItemDialog({this.existing});

  final DateItem? existing;

  @override
  ConsumerState<_DateItemDialog> createState() => _DateItemDialogState();
}

class _DateItemDialogState extends ConsumerState<_DateItemDialog> {
  static const _monthsAll = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];

  late final int _todayIdx = ref.read(appStateProvider).todayIndex;
  late final DateTime _today = StudyDateUtils.dateFromDayIndex(_todayIdx);
  late final _name = AppTextEditingController(
    text: widget.existing?.name ?? '',
  );

  /// 고른 색(null이면 저장할 때 자동 배정)
  late String? _color = widget.existing?.colorHex;

  late final RepeatRule? _rule0 = switch (widget.existing?.when) {
    Repeating(:final rule) => rule,
    _ => null,
  };

  /// 반복(null = 안 함)
  late RepeatMonths? _repeat = _rule0?.repeat;

  /// 고른 달들(고른 달 반복). 처음엔 저장값, 없으면 이번 달.
  late final Set<int> _months = {
    ...?_rule0?.monthList,
    if (_rule0?.monthList.isEmpty ?? true) _today.month,
  };
  late int _yearMonth = _months.first;
  late int _step = math.max(2, _rule0?.step ?? 3);
  late int _startMonth = _rule0?.startMonth ?? _today.month;
  late bool _fromEnd = _rule0?.fromEnd ?? false;
  late int _day = _rule0?.day ?? _today.day;
  late int _span = switch (widget.existing?.when) {
    Repeating(:final spanDays) => spanDays,
    _ => 1,
  };

  /// 반복 안 함: 시각 있는지, 날짜 범위, 일시 범위
  late bool _timed = widget.existing?.when is OnceTimed;
  late int _startDay = switch (widget.existing?.when) {
    OnceDays(:final startDay) => startDay,
    _ => _todayIdx,
  };
  late int _endDay = switch (widget.existing?.when) {
    OnceDays(:final endDay) => endDay,
    _ => _todayIdx,
  };
  late final DateTimeRangeController _range;

  @override
  void initState() {
    super.initState();
    _range = switch (widget.existing?.when) {
      OnceTimed(:final startMs, :final endMs) => DateTimeRangeController(
        startMs: startMs,
        endMs: endMs,
      ),
      _ => DateTimeRangeController(
        startMs: StudyDateUtils.epochMsAt(_todayIdx, 9 * 60),
      ),
    }..addListener(_rebuild);
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    _name.dispose();
    _range.dispose();
    super.dispose();
  }

  /// 안 고른 색: 다른 날짜 항목과 겹치지 않는 팔레트 색
  String _autoColor() => autoAreaColorHex(AppColors.areaPaletteHex, [
    for (final e in ref.read(appStateProvider).dateItems)
      if (e.id != widget.existing?.id) e.colorHex,
  ]);

  DateItemWhen? get _when {
    final r = _repeat;
    if (r != null) {
      return Repeating(
        RepeatRule(
          repeat: r,
          monthList: switch (r) {
            .yearly => [_yearMonth],
            .months => (_months.toList()..sort()),
            .monthly || .everyN => const <int>[],
          },
          // n개월마다만 쓰는 값은 다른 반복에서 기본값으로(같은 규칙은 같은 값)
          step: r == RepeatMonths.everyN ? _step : 1,
          startMonth: r == RepeatMonths.everyN ? _startMonth : 1,
          day: _day,
          fromEnd: _fromEnd,
        ),
        _span,
      );
    }
    if (_timed) {
      if (_range.errorOf() != null) return null;
      final v = _range.range!;
      return OnceTimed(v.startMs, v.endMs);
    }
    return OnceDays(_startDay, _endDay);
  }

  bool get _valid =>
      _name.text.trim().isNotEmpty &&
      (_repeat != RepeatMonths.months || _months.isNotEmpty) &&
      _when != null;

  void _save() {
    ref
        .read(appStateProvider.notifier)
        .saveDateItem(
          DateItem(
            id: widget.existing?.id ?? newId('di'),
            name: _name.text.trim(),
            colorHex: _color ?? _autoColor(),
            when: _when!,
          ),
        );
    Navigator.pop(context);
  }

  Future<void> _pickDay({required bool start}) async {
    final picked = await pickAppDate(
      context,
      initialDay: start ? _startDay : _endDay,
      title: start ? '시작일' : '끝일',
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        // 시작일을 옮기면 끝일도 같은 만큼(기간 길이 유지)
        _endDay += picked - _startDay;
        _startDay = picked;
      } else {
        _endDay = math.max(picked, _startDay);
      }
    });
  }

  Widget _dayButton(String key, int day, VoidCallback onPressed) => Align(
    alignment: Alignment.centerLeft,
    child: OutlinedButton(
      key: ValueKey(key),
      onPressed: onPressed,
      child: Text(_dayText(day), maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final existing = widget.existing;
    final repeat = _repeat;
    return AlertDialog(
      key: const ValueKey('item_dialog'),
      title: Text(
        existing == null ? '날짜 항목 추가' : '날짜 항목 고치기',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const ValueKey('item_name'),
                controller: _name,
                maxLines: 1,
                decoration: const InputDecoration(
                  labelText: '이름',
                  hintText: '예: 가족 기념일',
                ),
                onChanged: (_) => setState(() {}),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: ColorChoiceRow(
                  keyPrefix: 'item_color',
                  selectedHex: _color ?? _autoColor(),
                  onPick: (h) => setState(() => _color = h),
                ),
              ),
              _field(
                '반복',
                _dropdown<RepeatMonths?>(
                  key: const ValueKey('item_repeat'),
                  value: repeat,
                  items: const [
                    (null, '안 함'),
                    (RepeatMonths.yearly, '매년'),
                    (RepeatMonths.monthly, '매월'),
                    (RepeatMonths.months, '고른 달'),
                    (RepeatMonths.everyN, 'n개월마다'),
                  ],
                  onChanged: (v) => setState(() => _repeat = v),
                ),
              ),
              if (repeat == null) ...[
                _field(
                  '시각',
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Switch(
                      key: const ValueKey('item_timed'),
                      value: _timed,
                      onChanged: (v) => setState(() => _timed = v),
                    ),
                  ),
                ),
                if (_timed)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: DateTimeRangeFields(
                      controller: _range,
                      keyPrefix: 'item_range',
                      error: _range.errorOf(),
                    ),
                  )
                else ...[
                  _field(
                    '시작일',
                    _dayButton(
                      'item_start',
                      _startDay,
                      () => _pickDay(start: true),
                    ),
                  ),
                  _field(
                    '끝일',
                    _dayButton(
                      'item_end',
                      _endDay,
                      () => _pickDay(start: false),
                    ),
                  ),
                ],
              ] else ...[
                if (repeat == RepeatMonths.yearly)
                  _field(
                    '달',
                    _dropdown<int>(
                      key: const ValueKey('item_month'),
                      value: _yearMonth,
                      items: [for (final m in _monthsAll) (m, '$m월')],
                      onChanged: (v) => setState(() => _yearMonth = v),
                    ),
                  ),
                if (repeat == RepeatMonths.months)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: ChipRow(
                      children: [
                        for (final m in _monthsAll)
                          FilterChip(
                            key: ValueKey('item_months_$m'),
                            label: Text('$m월', maxLines: 1),
                            selected: _months.contains(m),
                            onSelected: (on) => setState(
                              () => on ? _months.add(m) : _months.remove(m),
                            ),
                          ),
                      ],
                    ),
                  ),
                if (repeat == RepeatMonths.everyN) ...[
                  _field(
                    '시작 달',
                    _dropdown<int>(
                      key: const ValueKey('item_start_month'),
                      value: _startMonth,
                      items: [for (final m in _monthsAll) (m, '$m월')],
                      onChanged: (v) => setState(() => _startMonth = v),
                    ),
                  ),
                  _field(
                    '간격',
                    _dropdown<int>(
                      key: const ValueKey('item_step'),
                      value: _step,
                      items: [for (var k = 2; k <= 12; k++) (k, '$k개월마다')],
                      onChanged: (v) => setState(() => _step = v),
                    ),
                  ),
                ],
                _field(
                  '날',
                  _dropdown<bool>(
                    key: const ValueKey('item_from_end'),
                    value: _fromEnd,
                    items: const [(false, '날짜'), (true, '달 끝에서')],
                    onChanged: (v) => setState(() {
                      _fromEnd = v;
                      _day = v ? 0 : 1;
                    }),
                  ),
                ),
                _field(
                  '',
                  _dropdown<int>(
                    key: const ValueKey('item_day'),
                    value: _day,
                    items: _fromEnd
                        ? [
                            (0, '마지막 날'),
                            for (var k = 1; k <= 27; k++) (k, '마지막 날 $k일 전'),
                          ]
                        : [for (var k = 1; k <= 31; k++) (k, '$k일')],
                    onChanged: (v) => setState(() => _day = v),
                  ),
                ),
                _field(
                  '기간',
                  _dropdown<int>(
                    key: const ValueKey('item_span'),
                    value: _span,
                    items: [
                      (1, '하루'),
                      for (var k = 2; k <= 31; k++) (k, '$k일'),
                    ],
                    onChanged: (v) => setState(() => _span = v),
                  ),
                ),
                if (!_fromEnd && _day > 28)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: AllowWrap(
                      child: Text(
                        '그 날이 없는 달에는 표시하지 않아요.',
                        style: TextStyle(fontSize: 12, color: c.mute),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        _actions(
          ctx: context,
          keyPrefix: 'item',
          onDelete: existing == null
              ? null
              : () async {
                  if (!await _confirmDelete(context, existing.name)) return;
                  ref
                      .read(appStateProvider.notifier)
                      .deleteDateItem(existing.id);
                  if (context.mounted) Navigator.pop(context);
                },
          onSave: _valid ? _save : null,
        ),
      ],
    );
  }
}
