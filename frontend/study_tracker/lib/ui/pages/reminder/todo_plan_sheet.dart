// 투두 기한 정하기: 명칭·기간·노드를 정해 플래너 계획(투두)으로 만든다.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/domain_models.dart';
import '../../../models/plan_progress.dart';
import '../../widget/common/action_sheet.dart';
import '../../widget/common/node_picker_sheet.dart';

Future<void> showTodoPlanSheet(BuildContext context, TodoEntry todo) =>
    showActionSheet<void>(context, builder: (_) => _TodoPlanSheet(todo: todo));

class _TodoPlanSheet extends ConsumerStatefulWidget {
  const _TodoPlanSheet({required this.todo});

  final TodoEntry todo;

  @override
  ConsumerState<_TodoPlanSheet> createState() => _TodoPlanSheetState();
}

class _TodoPlanSheetState extends ConsumerState<_TodoPlanSheet> {
  late final TextEditingController _name;
  late int _start;
  late int _end;
  String? _laneId;

  @override
  void initState() {
    super.initState();
    final st = ref.read(appStateProvider);
    final plan = st.todoPlanOf(widget.todo.id);
    _name = TextEditingController(text: plan?.title ?? widget.todo.title);
    _start = plan?.startDay ?? st.todayIndex;
    _end = plan?.endDay ?? _start;
    _laneId = plan?.laneId;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<int?> _pickDay(int initial) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: StudyDateUtils.dateFromDayIndex(initial),
      firstDate: StudyDateUtils.dateFromDayIndex(0),
      lastDate: StudyDateUtils.dateFromDayIndex(
        StudyDateUtils.totalWeeks * 7 - 1,
      ),
    );
    return picked == null ? null : StudyDateUtils.dayIndexFromDate(picked);
  }

  Widget _dayButton(String label, int day, ValueChanged<int> onPicked) =>
      OutlinedButton.icon(
        key: ValueKey('todo_plan_$label'),
        onPressed: () async {
          final d = await _pickDay(day);
          if (d != null) onPicked(d);
        },
        icon: const Icon(LucideIcons.calendar, size: 16),
        label: Text(
          '$label ${StudyDateUtils.formatMonthDayWeek(day)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    final hasPlan = st.todoPlanOf(widget.todo.id) != null;
    final lane = st.laneById(_laneId);
    final canSave = _name.text.trim().isNotEmpty && lane != null;
    return ActionSheet(
      title: '기한 정하기',
      description:
          '기한을 정하면 플래너의 계획(투두)이 돼요. 리마인더와 플래너 양쪽에서 보이고, 어느 쪽에서 체크해도 같은 기록이에요.',
      actions: [
        if (hasPlan)
          TextButton(
            onPressed: () {
              notifier.clearTodoPlan(widget.todo.id);
              Navigator.of(context).pop();
              context.showAppSnackBar('기한을 지웠어요. 다시 리마인더에서만 보여요.');
            },
            child: const Text('기한 지우기', maxLines: 1),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('취소', maxLines: 1),
        ),
        FilledButton(
          key: const ValueKey('todo_plan_save'),
          onPressed: !canSave
              ? null
              : () {
                  notifier.setTodoPlan(
                    widget.todo.id,
                    title: _name.text,
                    startDay: _start,
                    endDay: _end,
                    laneId: lane.id,
                  );
                  Navigator.of(context).pop();
                  context.showAppSnackBar('기한을 정했어요. 플래너에서도 보여요.');
                },
          child: const Text('저장', maxLines: 1),
        ),
      ],
      children: [
        TextField(
          key: const ValueKey('todo_plan_name'),
          controller: _name,
          maxLines: 1,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: '명칭',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _dayButton(
                '시작',
                _start,
                (d) => setState(() {
                  _start = d;
                  if (_end < d) _end = d;
                }),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _dayButton(
                '기한',
                _end,
                (d) => setState(() {
                  _end = d;
                  if (_start > d) _start = d;
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          key: const ValueKey('todo_plan_node'),
          onPressed: () async {
            final t = await showNodePickerSheet(
              context,
              title: '노드 고르기',
              verb: '이 노드로',
              allowPlanLink: false,
              start: _laneId,
            );
            if (t?.nodeId != null) setState(() => _laneId = t!.nodeId);
          },
          icon: const Icon(LucideIcons.gitBranch, size: 16),
          label: Text(
            lane?.path ?? '노드 고르기',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (_laneId != null && lane == null) ...[
          const SizedBox(height: 6),
          Text(
            '영역 아래 노드를 골라요.',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, color: c.mute),
          ),
        ],
      ],
    );
  }
}
