// 반복 일정·D-day 관리(issues_1208 L-4). 플래너 디자인 설정 페이지의 두
// 구역과 넣기·고치기 창.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/new_id.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/calendar_marks.dart';
import '../../widget/common/allow_wrap.dart';
import '../../widget/common/chip_row.dart';

/// 반복 규칙을 한 줄 글로
String recurringRuleText(RecurringEvent e) {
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

/// D-day 기준일·간격을 한 줄 글로
String ddayRuleText(DDay d) =>
    '${StudyDateUtils.isoFromDayIndex(d.baseDay)} · ${d.step}일마다';

/// 설정 페이지의 목록 한 줄: 이름(왼쪽) + 규칙(오른쪽 흐리게), 누르면 고치기
class CalendarMarkRow extends StatelessWidget {
  const CalendarMarkRow({
    super.key,
    required this.title,
    required this.detail,
    required this.onTap,
  });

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
        child: AllowWrap(child: Text('캘린더에서 사라지고 되돌릴 수 없어요.')),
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
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _step = TextEditingController(
    text: widget.existing?.step.toString() ?? '',
  );
  late int _base =
      widget.existing?.baseDay ?? ref.read(appStateProvider).todayIndex;

  @override
  void dispose() {
    _name.dispose();
    _step.dispose();
    super.dispose();
  }

  Future<void> _pickBase() async {
    final d = StudyDateUtils.dateFromDayIndex(_base);
    final (first, last) = StudyDateUtils.pickerBounds(_base);
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(d.year, d.month, d.day),
      firstDate: first,
      lastDate: last,
    );
    if (picked != null) {
      setState(() => _base = StudyDateUtils.dayIndexFromDate(picked));
    }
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
                    ),
                  );
                  Navigator.pop(context);
                },
        ),
      ],
    );
  }
}

// ── 반복 일정 ──

/// 반복 일정 넣기([existing]이 null) 또는 고치기 창
Future<void> editRecurringEvent(
  BuildContext context,
  WidgetRef ref, {
  RecurringEvent? existing,
}) => showDialog<void>(
  context: context,
  builder: (_) => _EventDialog(existing: existing),
);

class _EventDialog extends ConsumerStatefulWidget {
  const _EventDialog({this.existing});

  final RecurringEvent? existing;

  @override
  ConsumerState<_EventDialog> createState() => _EventDialogState();
}

class _EventDialogState extends ConsumerState<_EventDialog> {
  static const _monthsAll = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];

  late final DateTime _today = StudyDateUtils.dateFromDayIndex(
    ref.read(appStateProvider).todayIndex,
  );
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late RepeatMonths _repeat = widget.existing?.repeat ?? RepeatMonths.yearly;

  /// 고른 달들(고른 달 반복). 처음엔 저장값, 없으면 이번 달.
  late final Set<int> _months = {
    ...?widget.existing?.monthList,
    if (widget.existing?.monthList.isEmpty ?? true) _today.month,
  };

  /// 매년의 달
  late int _yearMonth = _months.first;
  late int _step = math.max(2, widget.existing?.step ?? 3);
  late int _startMonth = widget.existing?.startMonth ?? _today.month;
  late bool _fromEnd = widget.existing?.fromEnd ?? false;
  late int _day = widget.existing?.day ?? _today.day;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final list = switch (_repeat) {
      .yearly => [_yearMonth],
      .months => (_months.toList()..sort()),
      .monthly || .everyN => const <int>[],
    };
    ref
        .read(appStateProvider.notifier)
        .saveRecurringEvent(
          RecurringEvent(
            id: widget.existing?.id ?? newId('ev'),
            name: _name.text.trim(),
            repeat: _repeat,
            monthList: list,
            step: _repeat == RepeatMonths.everyN ? _step : 1,
            startMonth: _startMonth,
            day: _day,
            fromEnd: _fromEnd,
          ),
        );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final existing = widget.existing;
    final valid =
        _name.text.trim().isNotEmpty &&
        (_repeat != RepeatMonths.months || _months.isNotEmpty);
    return AlertDialog(
      key: const ValueKey('event_dialog'),
      title: Text(
        existing == null ? '반복 일정 추가' : '반복 일정 고치기',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey('event_name'),
              controller: _name,
              maxLines: 1,
              decoration: const InputDecoration(
                labelText: '이름',
                hintText: '예: 부가세 신고',
              ),
              onChanged: (_) => setState(() {}),
            ),
            _field(
              '반복',
              _dropdown<RepeatMonths>(
                key: const ValueKey('event_repeat'),
                value: _repeat,
                items: const [
                  (RepeatMonths.yearly, '매년'),
                  (RepeatMonths.monthly, '매월'),
                  (RepeatMonths.months, '고른 달'),
                  (RepeatMonths.everyN, 'n개월마다'),
                ],
                onChanged: (v) => setState(() => _repeat = v),
              ),
            ),
            if (_repeat == RepeatMonths.yearly)
              _field(
                '달',
                _dropdown<int>(
                  key: const ValueKey('event_month'),
                  value: _yearMonth,
                  items: [for (final m in _monthsAll) (m, '$m월')],
                  onChanged: (v) => setState(() => _yearMonth = v),
                ),
              ),
            if (_repeat == RepeatMonths.months)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ChipRow(
                  children: [
                    for (final m in _monthsAll)
                      FilterChip(
                        key: ValueKey('event_months_$m'),
                        label: Text('$m월', maxLines: 1),
                        selected: _months.contains(m),
                        onSelected: (on) => setState(
                          () => on ? _months.add(m) : _months.remove(m),
                        ),
                      ),
                  ],
                ),
              ),
            if (_repeat == RepeatMonths.everyN) ...[
              _field(
                '시작 달',
                _dropdown<int>(
                  key: const ValueKey('event_start_month'),
                  value: _startMonth,
                  items: [for (final m in _monthsAll) (m, '$m월')],
                  onChanged: (v) => setState(() => _startMonth = v),
                ),
              ),
              _field(
                '간격',
                _dropdown<int>(
                  key: const ValueKey('event_step'),
                  value: _step,
                  items: [for (var k = 2; k <= 12; k++) (k, '$k개월마다')],
                  onChanged: (v) => setState(() => _step = v),
                ),
              ),
            ],
            _field(
              '날',
              _dropdown<bool>(
                key: const ValueKey('event_from_end'),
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
                key: const ValueKey('event_day'),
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
        ),
      ),
      actions: [
        _actions(
          ctx: context,
          keyPrefix: 'event',
          onDelete: existing == null
              ? null
              : () async {
                  if (!await _confirmDelete(context, existing.name)) return;
                  ref
                      .read(appStateProvider.notifier)
                      .deleteRecurringEvent(existing.id);
                  if (context.mounted) Navigator.pop(context);
                },
          onSave: valid ? _save : null,
        ),
      ],
    );
  }
}
