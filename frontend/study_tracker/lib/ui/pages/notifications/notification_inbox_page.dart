// 알림함 (2026-12-07 지시): 처리할 것·복습·루틴 중 지금 할 일이 남은 것만.
// 앱 바 알림 버튼에서 들어오고, 여기서 처리하면 리마인더·플래너에도 같은 결과.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/app_state.dart';
import '../../../models/domain_models.dart';
import '../../../models/inbox.dart';
import '../../../models/periodic_review.dart';
import '../../widget/common/check_resolve_dialog.dart';
import '../../widget/common/routine_quantity_sheet.dart';

class NotificationInboxPage extends ConsumerWidget {
  const NotificationInboxPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final checks = st.openChecksSorted;
    final reviews = st.inboxReviews;
    final periodic = st.inboxPeriodicReviews;
    final routines = st.inboxRoutines;

    Widget header(String label, int n) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Text(
        '$label $n',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: c.priText,
        ),
      ),
    );

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        leading: IconButton(
          tooltip: '뒤로',
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: () => context.pop(),
        ),
        title: const Text('알림'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
            children: [
              if (st.inboxCount == 0)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    '알림이 없어요.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, color: c.mute),
                  ),
                ),
              if (checks.isNotEmpty) ...[
                header('처리할 것', checks.length),
                for (final ck in checks) _CheckRow(st: st, ck: ck),
              ],
              if (reviews.isNotEmpty || periodic.isNotEmpty) ...[
                header('복습', reviews.length + periodic.length),
                for (final v in reviews) _ReviewRow(st: st, v: v),
                for (final r in periodic) _PeriodicReviewRow(st: st, r: r),
              ],
              if (routines.isNotEmpty) ...[
                header('루틴', routines.length),
                for (final r in routines) _RoutineRow(r: r),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckRow extends ConsumerWidget {
  const _CheckRow({required this.st, required this.ck});

  final AppState st;
  final PlanCheckItem ck;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return ListTile(
      key: ValueKey('inbox_check_${ck.id}'),
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3),
          border: Border.all(
            color: ck.status == .needReason ? c.need : c.amber,
            width: 2,
          ),
        ),
      ),
      title: Text(ck.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${StudyDateUtils.formatMonthDayWeek(ck.day)} · ${st.laneById(ck.laneId)?.shortLabel ?? ''} · ${ck.status.label}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(LucideIcons.chevronRight, size: 18),
      onTap: () => resolveCheckOutsidePlanner(context, ref, ck),
    );
  }
}

class _ReviewRow extends ConsumerWidget {
  const _ReviewRow({required this.st, required this.v});

  final AppState st;
  final ReviewEntry v;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final notifier = ref.read(appStateProvider.notifier);
    final missed = v.isMissedAt(st.todayIndex);
    return Container(
      key: ValueKey('inbox_review_${v.id}'),
      padding: const EdgeInsets.symmetric(vertical: 6),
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: c.ink),
                ),
                Text(
                  '${v.stage + 1}회차 · ${missed ? '놓침 ${StudyDateUtils.formatMonthDayWeek(v.dueDay!)}' : '오늘'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: missed ? c.amber : c.mute,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              final msg = notifier.postponeReview(v.id);
              if (msg.isNotEmpty) context.showAppSnackBar(msg);
            },
            child: const Text('미루기', maxLines: 1),
          ),
          const SizedBox(width: 4),
          FilledButton(
            style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
            onPressed: () {
              final msg = notifier.completeReview(v.id);
              if (msg.isNotEmpty) context.showAppSnackBar(msg);
            },
            child: const Text('완료', maxLines: 1),
          ),
        ],
      ),
    );
  }
}

/// 일일·주간 복습 한 줄: 누르면 리마인더 복습 칸의 그 종류로 간다(노드
/// 체크는 거기서).
class _PeriodicReviewRow extends ConsumerWidget {
  const _PeriodicReviewRow({required this.st, required this.r});

  final AppState st;
  final PeriodicReview r;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final missed = r.isMissedAt(st.todayIndex);
    return ListTile(
      key: ValueKey('inbox_${r.kind.key}_review_${r.day}'),
      contentPadding: EdgeInsets.zero,
      leading: Icon(LucideIcons.rotateCcw, size: 18, color: c.mute),
      title: Text(
        st.periodicReviewTitle(r),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '노드 ${r.checkedCount}/${r.nodeIds.length}${missed ? ' · 놓침' : ''}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: missed ? c.amber : null),
      ),
      onTap: () {
        ref.read(appStateProvider.notifier)
          ..selectMainTab(.reminder)
          ..setReminderBranch(.review)
          ..setReminderReviewKind(r.kind);
        context.pop();
      },
    );
  }
}

class _RoutineRow extends ConsumerWidget {
  const _RoutineRow({required this.r});

  final RoutineEntry r;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final notifier = ref.read(appStateProvider.notifier);
    final today = ref.watch(appStateProvider.select((s) => s.todayIndex));
    return Container(
      key: ValueKey('inbox_routine_${r.id}'),
      padding: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          if (r.hasQty)
            const SizedBox(width: 48)
          else
            Checkbox(
              value: r.doneOn(today),
              onChanged: (v) => notifier.toggleRoutine(r.id, v ?? false),
            ),
          Expanded(
            child: Text(
              r.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14, color: c.ink),
            ),
          ),
          if (r.hasQty)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () => showRoutineQuantitySheet(context, ref, r),
              child: Text(
                '${r.qtyOn(today)}/${r.qtyGoal}${r.qtyUnit}',
                maxLines: 1,
                style: const TextStyle(fontSize: 12.5),
              ),
            ),
        ],
      ),
    );
  }
}
