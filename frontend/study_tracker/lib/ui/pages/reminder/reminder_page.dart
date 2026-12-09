import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/enum/app_enums.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/reminder_today.dart';
import '../../../models/app_state.dart';
import '../../../models/domain_models.dart';
import '../../../models/periodic_review.dart';
import '../../widget/common/custom_input_scaffold.dart';
import '../../widget/common/nav_tab_bar.dart';
import '../../widget/common/chip_row.dart';
import '../../widget/common/routine_quantity_sheet.dart';
import '../../../models/plan_progress.dart';
import 'todo_plan_sheet.dart';
import '../../../core/utils/app_clock.dart';
import '../../../models/day_window.dart';
import '../../widget/common/app_date_time_picker.dart';
import '../../widget/common/node_picker_sheet.dart';
import '../../widget/common/app_text_controller.dart';

class ReminderPage extends ConsumerStatefulWidget {
  const ReminderPage({super.key});

  @override
  ConsumerState<ReminderPage> createState() => _ReminderPageState();
}

class _ReminderPageState extends ConsumerState<ReminderPage> {
  String? _inputBranchType; // 'routine' | 'review' | 'todo'

  Future<void> _openRoutineQuantitySheet(RoutineEntry routine) =>
      showRoutineQuantitySheet(context, ref, routine);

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

    final todayRoutines = st.todayRoutines;

    return Column(
      children: [
        // 상단 미니 내비: 전체 | 투두 | 루틴 | 복습(순서는 ReminderBranch)
        NavCapsuleBar(
          items: [
            for (final b in ReminderBranch.values)
              NavTabItem(
                icon: switch (b) {
                  .all => LucideIcons.list,
                  .routine => LucideIcons.repeat,
                  .review => LucideIcons.rotateCcw,
                  .todo => LucideIcons.squareCheck,
                },
                label: b.label,
                selected: st.reminderBranch == b,
                onTap: () => notifier.setReminderBranch(b),
              ),
          ],
        ),

        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.only(top: 8, bottom: 56),
                children: [
                  // 1) 투두 구역(기한은 줄마다 정하거나 바꾼다)
                  if (st.reminderBranch == .all ||
                      st.reminderBranch == .todo) ...[
                    _SectionHeader(
                      title: '투두',
                      subtitle:
                          '완료 ${st.todos.where((x) => x.done).length}/${st.todos.length}',
                      buttonLabel: '투두',
                      onAdd: () => setState(() => _inputBranchType = 'todo'),
                    ),
                    for (final t in st.todos)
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
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (st.todoPlanOf(t.id) case final plan?)
                                    Text(
                                      '기한 ${StudyDateUtils.formatMonthDayWeek(plan.endDay)} · 플래너에도 보여요',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: c.priText,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => showTodoPlanSheet(context, t),
                              child: Text(
                                st.todoPlanOf(t.id) != null
                                    ? '기한 바꾸기'
                                    : '기한 정하기',
                                maxLines: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],

                  // 2) 루틴 구역
                  if (st.reminderBranch == .all ||
                      st.reminderBranch == .routine) ...[
                    _SectionHeader(
                      title: '루틴',
                      subtitle:
                          '오늘 ${todayRoutines.where((r) => r.doneOn(st.todayIndex)).length}/${todayRoutines.length}',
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
                              value: r.doneOn(st.todayIndex),
                              onChanged: (v) =>
                                  notifier.toggleRoutine(r.id, v ?? false),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    r.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: r.doneOn(st.todayIndex)
                                          ? c.mute
                                          : c.ink,
                                      decoration: r.doneOn(st.todayIndex)
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  if (routineDaysLabel(
                                        r.weekdays,
                                        st.weekStartDay,
                                      )
                                      case final days?)
                                    Text(
                                      days,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: c.priText,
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
                                    '${r.qtyOn(st.todayIndex)}/${r.qtyGoal}${r.qtyUnit}',
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                              ),
                            // 지난 6일 + 오늘 히스토리 사각형
                            Row(
                              children: [
                                for (final h in r.historyBefore(st.todayIndex))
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
                                    color: r.doneOn(st.todayIndex)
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

                  // 3) 복습 구역: 간격 / 일일 / 주간(issues_1208b AM2)
                  if (st.reminderBranch == .all ||
                      st.reminderBranch == .review) ...[
                    _SectionHeader(
                      title: '복습',
                      subtitle: _reviewCounts(st),
                      buttonLabel: '복습',
                      onAdd: () => setState(() => _inputBranchType = 'review'),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                      child: ChipRow(
                        children: [
                          for (final k in ReviewKind.values)
                            ChoiceChip(
                              key: ValueKey('review_kind_${k.key}'),
                              label: Text(k.label, maxLines: 1),
                              selected: st.reminderReviewKind == k,
                              onSelected: (_) =>
                                  notifier.setReminderReviewKind(k),
                            ),
                        ],
                      ),
                    ),
                    ...switch (st.reminderReviewKind) {
                      .interval => _reviewList<ReviewEntry>(
                        c,
                        all: st.reviews,
                        statusOf: (v) => v.status,
                        dueDayOf: (v) => v.dueDay,
                        today: st.todayIndex,
                        noneText: '오늘 할 복습이 없어요.',
                        allDoneText: '오늘 복습을 다 했어요.',
                        row: (v, actionable) => _buildReviewRow(
                          c,
                          st,
                          v,
                          notifier,
                          actionable: actionable,
                        ),
                      ),
                      .daily => _reviewList<PeriodicReview>(
                        c,
                        all: st.dailyReviews,
                        statusOf: (r) => r.status,
                        dueDayOf: (r) => r.dueDay,
                        today: st.todayIndex,
                        noneText: '오늘 할 일일 복습이 없어요.',
                        allDoneText: '오늘 일일 복습을 다 했어요.',
                        row: (r, actionable) => _PeriodicReviewBlock(
                          st: st,
                          r: r,
                          actionable: actionable,
                        ),
                      ),
                      .weekly => _reviewList<PeriodicReview>(
                        c,
                        all: st.weeklyReviews,
                        statusOf: (r) => r.status,
                        dueDayOf: (r) => r.dueDay,
                        today: st.todayIndex,
                        noneText: '이번 주에 할 주간 복습이 없어요.',
                        allDoneText: '이번 주 주간 복습을 다 했어요.',
                        row: (r, actionable) => _PeriodicReviewBlock(
                          st: st,
                          r: r,
                          actionable: actionable,
                        ),
                      ),
                    },
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 복습 한 종류의 목록: 오늘까지 할 것(누를 수 있음) → 다가오는 것 →
  /// 끝난 것(성공·만료·안 함)을 상태별로. 머리 부제의 개수와 같은 것을 모두 보인다.
  List<Widget> _reviewList<T>(
    AppColors c, {
    required List<T> all,
    required ReviewItemStatus Function(T) statusOf,
    required int? Function(T) dueDayOf,
    required int today,
    required String noneText,
    required String allDoneText,
    required Widget Function(T item, bool actionable) row,
  }) {
    int byDue(T a, T b) => (dueDayOf(a) ?? 0).compareTo(dueDayOf(b) ?? 0);
    final open = all.where((x) => statusOf(x) == .inProgress).toList()
      ..sort(byDue);
    bool isDue(T x) => switch (dueDayOf(x)) {
      final d? => d <= today,
      null => false,
    };
    final due = open.where(isDue).toList();
    final upcoming = open.where((x) => !isDue(x)).toList();
    return [
      if (due.isEmpty)
        _emptyLine(c, all.isEmpty ? noneText : allDoneText)
      else
        for (final x in due) row(x, true),
      if (upcoming.isNotEmpty) ...[
        _subHeader(c, '다가오는 복습'),
        for (final x in upcoming) row(x, false),
      ],
      for (final s in ReviewItemStatus.values)
        if (s != .inProgress)
          if (all.where((x) => statusOf(x) == s).toList().reversed.toList()
              case final closed when closed.isNotEmpty) ...[
            _subHeader(c, s.label),
            for (final x in closed) row(x, false),
          ],
    ];
  }

  /// 복습 칸 부제: 보고 있는 종류의 상태별 개수
  String _reviewCounts(AppState st) {
    String count(Iterable<ReviewItemStatus> all, List<ReviewItemStatus> show) =>
        [
          for (final x in show) '${x.label} ${all.where((y) => y == x).length}',
        ].join(' · ');
    return switch (st.reminderReviewKind) {
      .interval => count(st.reviews.map((x) => x.status), const [
        .succeeded,
        .inProgress,
        .expired,
      ]),
      .daily => count(st.dailyReviews.map((x) => x.status), const [
        .succeeded,
        .inProgress,
        .expired,
      ]),
      .weekly => count(st.weeklyReviews.map((x) => x.status), const [
        .succeeded,
        .inProgress,
        .skipped,
      ]),
    };
  }

  Widget _emptyLine(AppColors c, String text) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 13.5, color: c.mute),
    ),
  );

  Widget _subHeader(AppColors c, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: c.mute,
      ),
    ),
  );

  Widget _buildReviewRow(
    AppColors c,
    AppState st,
    ReviewEntry v,
    AppStateNotifier notifier, {
    required bool actionable,
  }) {
    final postCnt = v.effectivePostponementsAt(st.todayIndex);
    return ReviewRow(
      color: AppColors.parseHex(st.laneById(v.laneId)?.colorHex ?? '#9BA2B0'),
      title: v.title,
      notes: [
        (text: '${v.stage + 1}회차', warn: false),
        if (postCnt > 0)
          (text: '미룸 $postCnt/${st.maxPostponements}', warn: true),
        if (!actionable && v.status == .inProgress && v.dueDay != null)
          (text: StudyDateUtils.formatMonthDayWeek(v.dueDay!), warn: false),
      ],
      actions: [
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
            style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
            onPressed: () {
              final msg = notifier.completeReview(v.id);
              if (msg.isNotEmpty) context.showAppSnackBar(msg);
            },
            child: const Text('완료'),
          ),
        ],
      ],
    );
  }
}

/// 일일·주간 복습 하나: 머리 줄(이름 · 체크 수 · 일일만 [미루기]) 아래에
/// 그날·그 주에 측정·기록한 노드를 하나씩 체크한다. 모두 체크하면 성공.
class _PeriodicReviewBlock extends ConsumerWidget {
  const _PeriodicReviewBlock({
    required this.st,
    required this.r,
    required this.actionable,
  });

  final AppState st;
  final PeriodicReview r;

  /// false면 미뤄 둔 것(다가오는 복습): 보기만
  final bool actionable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final notifier = ref.read(appStateProvider.notifier);
    final today = st.todayIndex;
    final post = r.effectivePostponementsAt(today);
    final tag = '${r.kind.key}_${r.day}';
    return Column(
      key: ValueKey('review_block_$tag'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReviewRow(
          color: c.pri,
          title: st.periodicReviewTitle(r),
          notes: [
            (text: '노드 ${r.checkedCount}/${r.nodeIds.length}', warn: false),
            if (post > 0) (text: '미룸 $post/${st.maxPostponements}', warn: true),
            if (!actionable && r.status == .inProgress)
              (text: StudyDateUtils.formatMonthDayWeek(r.dueDay), warn: false),
          ],
          actions: [
            // 미루기는 간격·일일 복습만(주간 복습은 미룰 수 없다)
            if (actionable && r.kind == .daily)
              TextButton(
                key: ValueKey('review_postpone_$tag'),
                onPressed: () {
                  final msg = notifier.postponeDailyReview(r.day);
                  if (msg.isNotEmpty) context.showAppSnackBar(msg);
                },
                child: const Text('미루기', maxLines: 1),
              ),
          ],
        ),
        // 끝난 것(성공·만료·안 함)은 머리 줄만: 지난 복습이 목록을 채우지 않게
        if (r.status == .inProgress)
          for (final id in r.nodeIds)
            Container(
              key: ValueKey('review_node_${tag}_$id'),
              padding: const EdgeInsets.fromLTRB(26, 0, 14, 0),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.line)),
              ),
              child: Row(
                children: [
                  Checkbox(
                    value: r.checked.contains(id),
                    onChanged: actionable
                        ? (v) => notifier.toggleReviewNode(
                            r.kind,
                            r.day,
                            id,
                            v ?? false,
                          )
                        : null,
                  ),
                  Container(
                    width: 4,
                    height: 18,
                    decoration: BoxDecoration(
                      color: switch (st.nodeColorHex(id)) {
                        final hex? => AppColors.parseHex(hex),
                        null => c.mute,
                      },
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      st.nodeLabel(id),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, color: c.ink),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

/// 복습 줄 부제의 항목 하나. [warn]이면 주황(미룬 횟수), 아니면 회색.
typedef ReviewNote = ({String text, bool warn});

/// 복습 한 줄: 색 막대 · 이름 · 부제(회차·미룬 횟수·날짜) · 오른쪽 버튼들.
/// 리마인더 목록과 나에게 맞추기 미리보기가 같이 쓴다.
class ReviewRow extends StatelessWidget {
  const ReviewRow({
    super.key,
    required this.color,
    required this.title,
    required this.notes,
    this.actions = const [],
  });

  final Color color;
  final String title;

  /// 부제 항목들(' · '로 이어 한 줄). 서로 다른 정보는 색이 다르다.
  final List<ReviewNote> notes;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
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
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 14, color: c.ink),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text.rich(
                  TextSpan(
                    children: [
                      for (final (i, n) in notes.indexed) ...[
                        if (i > 0) const TextSpan(text: ' · '),
                        TextSpan(
                          text: n.text,
                          style: n.warn ? TextStyle(color: c.amber) : null,
                        ),
                      ],
                    ],
                  ),
                  style: TextStyle(fontSize: 12, color: c.mute),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          ...actions,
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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

/// 루틴 요일 표시: 매일이면 null, 평일·주말이면 그 말, 아니면 주 시작
/// 요일부터 '월·수·금'
String? routineDaysLabel(Set<int> days, int weekStart) {
  if (days.length == 7) return null;
  if (setEquals(days, RoutineEntry.weekdayDays)) return '평일';
  if (setEquals(days, RoutineEntry.weekendDays)) return '주말';
  return [
    for (var k = 0; k < 7; k++)
      if (days.contains((weekStart + k) % 7))
        StudyDateUtils.weekdaysKo[(weekStart + k) % 7],
  ].join('·');
}

class _ReminderInputScreen extends ConsumerStatefulWidget {
  const _ReminderInputScreen({required this.branchType, required this.onExit});

  final String branchType;
  final VoidCallback onExit;

  @override
  ConsumerState<_ReminderInputScreen> createState() =>
      _ReminderInputScreenState();
}

class _ReminderInputScreenState extends ConsumerState<_ReminderInputScreen> {
  final _titleCtrl = AppTextEditingController();
  final _goalCtrl = AppTextEditingController();
  final _unitCtrl = AppTextEditingController();

  /// 루틴이 하는 요일(0=월 … 6=일)
  Set<int> _days = RoutineEntry.everyDay;

  /// 연결할 노드(투두·루틴·복습 공통, 선택)
  String? _nodeId;

  /// 투두 기한 일시(선택)
  int? _deadlineMs;

  bool get _hasGoal => (int.tryParse(_goalCtrl.text.trim()) ?? 0) > 0;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _goalCtrl.dispose();
    _unitCtrl.dispose();
    super.dispose();
  }

  /// 투두 기한이 있을 때 저장을 막는 이유(없으면 null): 기한 계획은 노드
  /// 줄에 놓이므로 줄이 있는 노드가 있어야 하고, 기한은 지금보다 뒤
  String? _deadlineProblem(AppState st) {
    final d = _deadlineMs;
    if (widget.branchType != 'todo' || d == null) return null;
    if (_nodeId == null) return '기한을 정하면 연결할 노드도 골라요.';
    if (st.laneById(_nodeId) == null) return '기한을 정하려면 영역 아래 노드를 골라요.';
    if (d <= AppClock.nowMs()) return '기한이 이미 지났어요.';
    return null;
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
        weekdays: _days,
        qtyGoal: int.tryParse(_goalCtrl.text.trim()),
        qtyUnit: _unitCtrl.text,
        nodeId: _nodeId,
      );
      context.showAppSnackBar('루틴을 추가했어요.');
    } else if (widget.branchType == 'review') {
      notifier.addReviewEntry(title: name, laneId: _nodeId);
      final iv = ref.read(appStateProvider).reviewIntervals;
      context.showAppSnackBar(
        iv.isEmpty ? '복습을 등록했어요.' : '복습을 등록했어요. ${iv.first}일 뒤에 알려 드려요.',
      );
    } else {
      notifier.addTodoEntry(name, nodeId: _nodeId, deadlineMs: _deadlineMs);
      context.showAppSnackBar(
        _deadlineMs == null ? '투두를 추가했어요.' : '투두를 추가했어요. 플래너에도 보여요.',
      );
    }
    widget.onExit();
  }

  Future<void> _pickNode() async {
    final t = await showNodePickerSheet(
      context,
      title: '연결할 노드',
      verb: '이 노드로',
      allowPlanLink: false,
      start: _nodeId,
    );
    if (!mounted || t?.nodeId == null) return;
    setState(() => _nodeId = t!.nodeId);
  }

  Future<void> _pickDeadline() async {
    final st = ref.read(appStateProvider);
    final picked = await pickAppDateTime(
      context,
      ref,
      initialMs: _deadlineMs ?? DayWindow.of(st, st.todayIndex).toMs,
      title: '기한',
    );
    if (!mounted || picked == null) return;
    setState(() => _deadlineMs = picked);
  }

  /// 고르기 칸: [버튼(값 또는 안내)] [지우기 ×]
  Widget _pickField({
    required Key key,
    required IconData icon,
    required String text,
    required VoidCallback onPick,
    VoidCallback? onClear,
  }) => Row(
    children: [
      Expanded(
        child: OutlinedButton.icon(
          key: key,
          style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft),
          onPressed: onPick,
          icon: Icon(icon, size: 16),
          label: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
      if (onClear != null)
        IconButton(
          tooltip: '지우기',
          onPressed: onClear,
          icon: const Icon(LucideIcons.x, size: 18),
        ),
    ],
  );

  Widget _nodeField(AppState st) => _pickField(
    key: const ValueKey('reminder_node'),
    icon: LucideIcons.gitBranch,
    text: _nodeId == null ? '연결할 노드 (선택)' : st.nodePath(_nodeId),
    onPick: _pickNode,
    onClear: _nodeId == null ? null : () => setState(() => _nodeId = null),
  );

  /// 루틴 요일: [매일][평일][주말]과 요일 7개(주 시작 요일부터)
  Widget _daysField(AppState st) {
    const presets = [
      ('매일', RoutineEntry.everyDay),
      ('평일', RoutineEntry.weekdayDays),
      ('주말', RoutineEntry.weekendDays),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChipRow(
          spacing: 8,
          children: [
            for (final (label, days) in presets)
              ChoiceChip(
                key: ValueKey('routine_preset_$label'),
                label: Text(label, maxLines: 1),
                selected: setEquals(_days, days),
                onSelected: (_) => setState(() => _days = days),
              ),
          ],
        ),
        const SizedBox(height: 8),
        // 요일 7칸은 폭을 똑같이 나눠 한 줄에 모두 보인다(좁은 폰에서도)
        Row(
          children: [
            for (var k = 0; k < 7; k++)
              if ((st.weekStartDay + k) % 7 case final d) ...[
                if (k > 0) const SizedBox(width: 4),
                Expanded(
                  child: FilterChip(
                    key: ValueKey('routine_day_$d'),
                    showCheckmark: false,
                    padding: EdgeInsets.zero,
                    labelPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    label: Center(
                      child: Text(
                        StudyDateUtils.weekdaysKo[d],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    selected: _days.contains(d),
                    // 요일이 하나도 없으면 루틴이 아니라 마지막 하나는 못 끈다
                    onSelected: (on) {
                      if (!on && _days.length == 1) return;
                      setState(
                        () => _days = on
                            ? {..._days, d}
                            : ({..._days}..remove(d)),
                      );
                    },
                  ),
                ),
              ],
          ],
        ),
      ],
    );
  }

  /// 수량 목표와 단위(한 묶음). 목표를 비우면 단위는 흐리게 막는다.
  Widget _qtyField(BuildContext context) {
    final goal = TextField(
      key: const ValueKey('routine_goal'),
      controller: _goalCtrl,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (_) => setState(() {
        // 목표를 처음 넣을 때만 단위 기본값
        if (_hasGoal && _unitCtrl.text.trim().isEmpty) _unitCtrl.text = '개';
      }),
      decoration: const InputDecoration(
        labelText: '수량 목표',
        hintText: '선택, 예: 30',
        border: OutlineInputBorder(),
      ),
    );
    final unit = TextField(
      key: const ValueKey('routine_unit'),
      controller: _unitCtrl,
      enabled: _hasGoal,
      decoration: const InputDecoration(
        labelText: '단위',
        hintText: '예: 개',
        border: OutlineInputBorder(),
      ),
    );
    // 폰(좁은 창·가로 폰)은 두 칸을 위아래로
    final stacked = context.windowSize.isCompact || context.isHeightCompact;
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [goal, const SizedBox(height: 10), unit],
      );
    }
    return Row(
      children: [
        Expanded(child: goal),
        const SizedBox(width: 10),
        Expanded(child: unit),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final title = widget.branchType == 'routine'
        ? '루틴 만들기'
        : (widget.branchType == 'review' ? '복습 등록' : '투두 추가');
    final problem = _deadlineProblem(st);

    return CustomInputScaffold(
      title: title,
      onExit: widget.onExit,
      onSave: _save,
      saveEnabled: problem == null,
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
          if (widget.branchType == 'todo') ...[
            const SizedBox(height: 14),
            _pickField(
              key: const ValueKey('todo_deadline'),
              icon: LucideIcons.calendarClock,
              text: switch (_deadlineMs) {
                null => '기한 (선택)',
                final ms =>
                  '기한 ${StudyDateUtils.formatYmdWeekFromEpochMs(ms)} '
                      '${StudyDateUtils.formatHmFromEpochMs(ms)}',
              },
              onPick: _pickDeadline,
              onClear: _deadlineMs == null
                  ? null
                  : () => setState(() => _deadlineMs = null),
            ),
          ],
          if (widget.branchType == 'routine') ...[
            const SizedBox(height: 14),
            _daysField(st),
            const SizedBox(height: 14),
            _qtyField(context),
          ],
          const SizedBox(height: 14),
          _nodeField(st),
          if (problem != null) ...[
            const SizedBox(height: 6),
            Text(
              problem,
              key: const ValueKey('reminder_input_problem'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, color: c.need),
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
