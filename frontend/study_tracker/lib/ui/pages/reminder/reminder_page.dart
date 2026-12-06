import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../app/router/app_page.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/enum/app_enums.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/app_state.dart';
import '../../../models/domain_models.dart';
import '../../widget/common/custom_input_scaffold.dart';

class ReminderPage extends ConsumerStatefulWidget {
  const ReminderPage({super.key});

  @override
  ConsumerState<ReminderPage> createState() => _ReminderPageState();
}

class _ReminderPageState extends ConsumerState<ReminderPage> {
  String? _inputBranchType; // 'routine' | 'review' | 'todo'
  bool _showCompletedTodos = false;

  Future<void> _openRoutineQuantitySheet(RoutineEntry routine) async {
    int val = routine.qtyVal;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final c = ctx.colors;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${routine.title} 수량',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '목표 ${routine.qtyGoal}${routine.qtyUnit}. 목표에 닿으면 했음으로 체크돼요.',
                    style: TextStyle(fontSize: 13, color: c.mute),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: () =>
                            setLocal(() => val = (val - 5).clamp(0, 9999)),
                        icon: const Icon(LucideIcons.minus),
                      ),
                      SizedBox(
                        width: 96,
                        child: Center(
                          child: Text(
                            '$val${routine.qtyUnit}',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            setLocal(() => val = (val + 5).clamp(0, 9999)),
                        icon: const Icon(LucideIcons.plus),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('취소'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          ref
                              .read(appStateProvider.notifier)
                              .updateRoutineQuantity(routine.id, val);
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('저장'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openTodoDueSheet(AppState st, TodoEntry todo) async {
    int chosenDay = todo.dueDay ?? (st.todayIndex + 3);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final c = ctx.colors;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '기한 정하기',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '기한을 정하면 플래너의 계획(투두)이 돼요. 리마인더와 플래너 양쪽에서 보이고, 어느 쪽에서 체크해도 같은 기록이에요.',
                    style: TextStyle(fontSize: 13, color: c.mute, height: 1.45),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: StudyDateUtils.dateFromDayIndex(chosenDay),
                        firstDate: DateTime(2025, 1, 1),
                        lastDate: DateTime(2029, 12, 31),
                      );
                      if (picked != null) {
                        setLocal(
                          () => chosenDay = StudyDateUtils.dayIndexFromDate(
                            picked,
                          ),
                        );
                      }
                    },
                    icon: const Icon(LucideIcons.calendar, size: 16),
                    label: Text(StudyDateUtils.formatMonthDayWeek(chosenDay)),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (todo.dueDay != null)
                        TextButton(
                          onPressed: () {
                            ref
                                .read(appStateProvider.notifier)
                                .setTodoDueDate(todo.id, null);
                            Navigator.of(ctx).pop();
                            context.showAppSnackBar(
                              '기한을 지웠어요. 다시 리마인더에서만 보여요.',
                            );
                          },
                          child: const Text('기한 지우기'),
                        ),
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('취소'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          ref
                              .read(appStateProvider.notifier)
                              .setTodoDueDate(todo.id, chosenDay);
                          Navigator.of(ctx).pop();
                          context.showAppSnackBar('기한을 정했어요. 플래너에서도 보여요.');
                        },
                        child: const Text('저장'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);

    if (_inputBranchType != null) {
      return _ReminderInputScreen(
        branchType: _inputBranchType!,
        onExit: () => setState(() => _inputBranchType = null),
      );
    }

    final todayRoutines = st.routines
        .where((r) => r.isActiveOnDay(st.todayIndex))
        .toList();
    final dueReviews = st.reviews
        .where(
          (v) =>
              v.status == .inProgress &&
              v.dueDay != null &&
              v.dueDay! <= st.todayIndex,
        )
        .toList()
      ..sort((a, b) => a.dueDay!.compareTo(b.dueDay!));
    final upcomingReviews = st.reviews
        .where(
          (v) =>
              v.status == .inProgress &&
              v.dueDay != null &&
              v.dueDay! > st.todayIndex,
        )
        .toList()
      ..sort((a, b) => a.dueDay!.compareTo(b.dueDay!));

    final leftRoutine = todayRoutines.where((r) => !r.done).length;
    final leftReview = dueReviews.length;
    final leftTodo = st.todos
        .where((t) => !t.done && t.dueDay == st.todayIndex)
        .length;
    final leftAll = leftRoutine + leftReview + leftTodo;

    bool hasDot(ReminderBranch b) => switch (b) {
      .all => false,
      .routine => leftRoutine > 0,
      .review => leftReview > 0,
      .todo => leftTodo > 0,
    };

    return Column(
      children: [
        // 상단 미니 내비: 전체 | 루틴 | 복습 | 투두 (오늘 남은 갈래에 점 표시)
        Container(
          height: 46,
          decoration: BoxDecoration(
            color: c.bg,
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              for (final b in ReminderBranch.values)
                Expanded(
                  child: InkWell(
                    onTap: () => notifier.setReminderBranch(b),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              b.label,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: st.reminderBranch == b ? c.pri : c.mute,
                              ),
                            ),
                            if (hasDot(b)) ...[
                              const SizedBox(width: 5),
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: c.amber,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (st.reminderBranch == b)
                          Positioned(
                            bottom: 0,
                            width: 48,
                            height: 3,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: c.pri,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(3),
                                ),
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

        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.only(bottom: 56),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${StudyDateUtils.formatMonthDayWeek(st.todayIndex)}${leftAll > 0 ? ' · 오늘 남은 것 $leftAll' : ' · 오늘 할 것을 다 했어요'}',
                          style: TextStyle(fontSize: 13, color: c.mute),
                        ),
                        IconButton(
                          tooltip: '리마인더 설정',
                          onPressed: () {
                            notifier.setSettingsAnchor('reminder');
                            context.push(AppPage.settings.path);
                          },
                          icon: Icon(
                            LucideIcons.settings,
                            size: 19,
                            color: c.mute,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 1) 루틴 구역
                  if (st.reminderBranch == .all ||
                      st.reminderBranch == .routine) ...[
                    _SectionHeader(
                      title: '루틴',
                      subtitle:
                          '오늘 ${todayRoutines.where((r) => r.done).length}/${todayRoutines.length}',
                      buttonLabel: '루틴',
                      onAdd: () => setState(() => _inputBranchType = 'routine'),
                    ),
                    for (final r in todayRoutines)
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 4, 14, 4),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: c.line)),
                        ),
                        child: Row(
                          children: [
                            Checkbox(
                              value: r.done,
                              onChanged: (v) =>
                                  notifier.toggleRoutine(r.id, v ?? false),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    r.title,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: r.done ? c.mute : c.ink,
                                      decoration: r.done
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  if (r.dayRule != '매일')
                                    Text(
                                      r.dayRule,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: c.pri,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (r.hasQty)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: () => _openRoutineQuantitySheet(r),
                                  child: Text(
                                    '${r.qtyVal}/${r.qtyGoal}${r.qtyUnit}',
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                              ),
                            // 지난 6일 + 오늘 히스토리 사각형
                            Row(
                              children: [
                                for (final h in r.history6Days)
                                  Container(
                                    width: 9,
                                    height: 9,
                                    margin: const EdgeInsets.only(right: 3),
                                    decoration: BoxDecoration(
                                      color: h == null
                                          ? Colors.transparent
                                          : (h == 1
                                                ? c.pri.withValues(alpha: 0.72)
                                                : c.surf2),
                                      borderRadius: BorderRadius.circular(2),
                                      border: h == null
                                          ? Border.all(color: c.line)
                                          : null,
                                    ),
                                  ),
                                Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                    color: r.done
                                        ? c.pri.withValues(alpha: 0.8)
                                        : c.surf2,
                                    borderRadius: BorderRadius.circular(2),
                                    border: Border.all(
                                      color: c.pri,
                                      width: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],

                  // 2) 복습 구역
                  if (st.reminderBranch == .all ||
                      st.reminderBranch == .review) ...[
                    _SectionHeader(
                      title: '복습',
                      subtitle:
                          '성공 ${st.reviews.where((x) => x.status == .succeeded).length} · 진행 중 ${st.reviews.where((x) => x.status == .inProgress).length} · 만료 ${st.reviews.where((x) => x.status == .expired).length}',
                      buttonLabel: '복습',
                      onAdd: () => setState(() => _inputBranchType = 'review'),
                    ),
                    if (dueReviews.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Text(
                          '오늘 할 복습이 없어요.',
                          style: TextStyle(fontSize: 13.5, color: c.mute),
                        ),
                      )
                    else
                      for (final v in dueReviews)
                        _buildReviewRow(c, st, v, notifier, actionable: true),
                    if (st.reminderBranch == .review &&
                        upcomingReviews.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Text(
                          '다가오는 복습',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.mute,
                          ),
                        ),
                      ),
                      for (final v in upcomingReviews)
                        _buildReviewRow(c, st, v, notifier, actionable: false),
                    ],
                  ],

                  // 3) 기한 없는 투두 구역
                  if (st.reminderBranch == .all ||
                      st.reminderBranch == .todo) ...[
                    _SectionHeader(
                      title: '투두',
                      subtitle: '기한 없는 할 일',
                      buttonLabel: '투두',
                      onAdd: () => setState(() => _inputBranchType = 'todo'),
                    ),
                    for (final t in st.todos.where(
                      (x) => _showCompletedTodos || !x.done,
                    ))
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: c.line)),
                        ),
                        child: Row(
                          children: [
                            Checkbox(
                              value: t.done,
                              onChanged: (v) =>
                                  notifier.toggleTodo(t.id, v ?? false),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.title,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: t.done ? c.mute : c.ink,
                                      decoration: t.done
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  if (t.dueDay != null)
                                    Text(
                                      '기한 ${StudyDateUtils.formatMonthDayWeek(t.dueDay!)} · 플래너에도 보여요',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: c.pri,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => _openTodoDueSheet(st, t),
                              child: Text(
                                t.dueDay != null ? '기한 바꾸기' : '기한 정하기',
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (st.reminderBranch == .todo)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: TextButton(
                            onPressed: () => setState(
                              () => _showCompletedTodos = !_showCompletedTodos,
                            ),
                            child: Text(
                              _showCompletedTodos ? '끝낸 것 숨기기' : '끝낸 것 보기',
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

  Widget _buildReviewRow(
    AppColors c,
    AppState st,
    ReviewEntry v,
    AppStateNotifier notifier, {
    required bool actionable,
  }) {
    final missed = v.isMissedAt(st.todayIndex);
    final postCnt = v.effectivePostponementsAt(st.todayIndex);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.parseHex(
                st.laneById(v.laneId)?.colorHex ?? '#9BA2B0',
              ),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  v.title,
                  style: TextStyle(fontSize: 14, color: c.ink),
                ),
                Text(
                  '${v.stage + 1}회차${missed ? ' · 어제 놓침 → 미룬 것으로 셈' : ''}${postCnt > 0 ? ' · 미룸 $postCnt/${st.maxPostponements}' : ''}${!actionable && v.dueDay != null ? ' · ${StudyDateUtils.formatMonthDayWeek(v.dueDay!)}' : ''}',
                  style: TextStyle(
                    fontSize: 12,
                    color: missed ? c.amber : c.mute,
                  ),
                ),
              ],
            ),
          ),
          if (actionable) ...[
            TextButton(
              onPressed: () {
                final msg = notifier.postponeReview(v.id);
                if (msg.isNotEmpty) context.showAppSnackBar(msg);
              },
              child: const Text('미루기'),
            ),
            const SizedBox(width: 4),
            FilledButton(
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () {
                final msg = notifier.completeReview(v.id);
                if (msg.isNotEmpty) context.showAppSnackBar(msg);
              },
              child: const Text('완료'),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onAdd,
  });

  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 4),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: c.mute),
            ),
          ),
          TextButton.icon(
            onPressed: onAdd,
            icon: const Icon(LucideIcons.plus, size: 15),
            label: Text(buttonLabel),
          ),
        ],
      ),
    );
  }
}

class _ReminderInputScreen extends ConsumerStatefulWidget {
  const _ReminderInputScreen({
    required this.branchType,
    required this.onExit,
  });

  final String branchType;
  final VoidCallback onExit;

  @override
  ConsumerState<_ReminderInputScreen> createState() =>
      _ReminderInputScreenState();
}

class _ReminderInputScreenState extends ConsumerState<_ReminderInputScreen> {
  final _titleCtrl = TextEditingController();
  final _goalCtrl = TextEditingController();
  final _unitCtrl = TextEditingController(text: '개');
  String _dayRule = '매일';
  String? _laneId;
  late List<int> _intervals;

  @override
  void initState() {
    super.initState();
    _intervals = [...ref.read(appStateProvider).reviewIntervals];
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _goalCtrl.dispose();
    _unitCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _titleCtrl.text.trim();
    if (name.isEmpty) {
      context.showAppSnackBar('이름을 적어 주세요.');
      return;
    }
    final notifier = ref.read(appStateProvider.notifier);
    if (widget.branchType == 'routine') {
      notifier.addRoutineEntry(
        title: name,
        dayRule: _dayRule,
        qtyGoal: int.tryParse(_goalCtrl.text.trim()),
        qtyUnit: _unitCtrl.text,
      );
      context.showAppSnackBar('루틴을 추가했어요.');
    } else if (widget.branchType == 'review') {
      notifier.addReviewEntry(
        title: name,
        laneId: _laneId,
        intervals: _intervals,
      );
      final firstGap = _intervals.isNotEmpty ? _intervals.first : 1;
      context.showAppSnackBar('복습을 등록했어요. $firstGap일 뒤에 알려 드려요.');
    } else {
      notifier.addTodoEntry(name);
      context.showAppSnackBar('투두를 추가했어요.');
    }
    widget.onExit();
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(appStateProvider);
    final title = widget.branchType == 'routine'
        ? '루틴 만들기'
        : (widget.branchType == 'review' ? '복습 등록' : '투두 추가');
    final lead = widget.branchType == 'routine'
        ? '매일(또는 정한 요일 유형마다) 하는 것이에요. 했는지와 수량만 남기고 시간은 남기지 않아요.'
        : (widget.branchType == 'review'
              ? '지금 등록하면 정한 간격마다 다시 알려 드려요. 내가 보고 알아볼 수 있으면 무엇이든 괜찮아요.'
              : '기한 없는 할 일이에요. 기한을 정하면 플래너의 계획이 돼요.');

    return CustomInputScaffold(
      title: title,
      leadText: lead,
      onExit: widget.onExit,
      onSave: _save,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _titleCtrl,
            decoration: InputDecoration(
              labelText: widget.branchType == 'review' ? '무엇을 복습할까요' : '이름',
              hintText: widget.branchType == 'routine'
                  ? '예: 영단어'
                  : (widget.branchType == 'review'
                        ? '예: 미적분 26~30강 개념'
                        : '예: 프린터 토너 사기'),
              border: const OutlineInputBorder(),
            ),
          ),
          if (widget.branchType == 'routine') ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                for (final r in const ['매일', '평일', '주말'])
                  ChoiceChip(
                    label: Text(r),
                    selected: _dayRule == r,
                    onSelected: (_) => setState(() => _dayRule = r),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _goalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '수량 목표 (선택, 예: 30)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _unitCtrl,
                    decoration: const InputDecoration(
                      labelText: '단위',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (widget.branchType == 'review') ...[
            const SizedBox(height: 14),
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _laneId,
              decoration: const InputDecoration(
                labelText: '연결할 영역 (선택)',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('연결 없음')),
                for (final l in st.lanes)
                  DropdownMenuItem(value: l.id, child: Text(l.path)),
              ],
              onChanged: (v) => setState(() => _laneId = v),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final d in _intervals)
                  InputChip(
                    label: Text('$d일'),
                    onDeleted: _intervals.length > 1
                        ? () => setState(
                            () => _intervals =
                                _intervals.where((x) => x != d).toList(),
                          )
                        : null,
                  ),
                for (final extra in const [2, 5, 14, 30])
                  if (!_intervals.contains(extra))
                    ActionChip(
                      label: Text('+ $extra일'),
                      onPressed: () => setState(() {
                        _intervals = [..._intervals, extra]..sort();
                      }),
                    ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 위젯 테스트용: 리마인더 입력 화면(routine | review | todo)을 바로 띄운다.
@visibleForTesting
Widget debugReminderInputScreen(String branchType) =>
    _ReminderInputScreen(branchType: branchType, onExit: () {});
