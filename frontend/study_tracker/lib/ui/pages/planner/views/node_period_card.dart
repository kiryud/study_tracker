import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/utils/study_date_utils.dart';
import '../../../../feature/local/provider/app_state_provider.dart';
import '../../../../models/node_tree.dart';
import '../../../widget/common/allow_wrap.dart';

/// 노드 상세의 "기간" 카드 (목업 2026-12-03 PeriodBox).
///
/// - 자기 기간: 시작·끝 날짜, "N일 · 약 M주", 상위 기간 따르기 / 무기한으로,
///   하위 노드 기간이 밖에 있으면 경고.
/// - 자기 기간 없음: 물려받은 기간(어느 노드의 기간인지) 또는 무기한, 기간 정하기.
/// - 상위 기간을 넘게 고르면 창: 상위까지 늘리기 / 상위 기간 안으로 맞추기 / 취소.
class NodePeriodCard extends ConsumerWidget {
  const NodePeriodCard({super.key, required this.nodeId});

  final String nodeId;

  static String _fmt(int day) => StudyDateUtils.formatMonthDayWeek(day);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final tree = st.tree;
    final node = tree.nodeOf(nodeId);
    if (node == null) return const SizedBox.shrink();

    final own = node.ownPeriod;
    final inherited = own == null ? tree.effectivePeriod(nodeId) : null;
    final parent = tree.parentPeriod(nodeId);
    final kidsOut = tree.descendantsOutside(nodeId);

    Future<void> apply(NodePeriod? v) => _apply(context, ref, v);

    final body = own != null
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _DateButton(
                      label: '시작',
                      day: own.s,
                      onPicked: (d) => apply((s: d, e: own.e < d ? d : own.e)),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text('~', style: TextStyle(color: c.mute)),
                  ),
                  Expanded(
                    child: _DateButton(
                      label: '끝',
                      day: own.e,
                      onPicked: (d) =>
                          apply((s: own.s, e: d < own.s ? own.s : d)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${own.e - own.s + 1}일 · 약 ${((own.e - own.s + 1) / 7).ceil()}주',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: c.mute),
                    ),
                  ),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => apply(null),
                        child: Text(
                          parent != null ? '상위 기간 따르기' : '무기한으로',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (kidsOut.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  '하위 ${kidsOut.map((k) => k.name).join(', ')}의 기간이 이 기간 밖에 있어요.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: c.amber),
                ),
              ],
            ],
          )
        : Row(
            children: [
              Expanded(
                child: Text(
                  inherited != null
                      ? '${_fmt(inherited.s)} ~ ${_fmt(inherited.e)} '
                            '(${tree.nodeOf(inherited.by)?.name ?? ''}의 기간)'
                      : '무기한',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: c.ink),
                ),
              ),
              Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      final b = inherited != null
                          ? (s: inherited.s, e: inherited.e)
                          : (s: st.todayIndex, e: st.todayIndex + 364);
                      apply(b);
                    },
                    child: const Text(
                      '기간 정하기',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ],
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '기간',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          key: const ValueKey('node-period-card'),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.line),
          ),
          child: body,
        ),
      ],
    );
  }

  /// 기간 적용. 상위 기간을 넘으면 창으로 묻는다.
  Future<void> _apply(
    BuildContext context,
    WidgetRef ref,
    NodePeriod? v,
  ) async {
    final notifier = ref.read(appStateProvider.notifier);
    final r = notifier.setNodePeriod(nodeId, v);
    if (r is! PeriodExceedsParent || !context.mounted) return;
    final choice = await showExceedsParentDialog(
      context,
      parentName:
          ref.read(appStateProvider).tree.nodeOf(r.parent.by)?.name ?? '',
      parent: (s: r.parent.s, e: r.parent.e),
      wanted: r.wanted,
    );
    switch (choice) {
      case ExceedsParentChoice.widen:
        notifier.widenNodePeriodToFit(nodeId, r.wanted);
      case ExceedsParentChoice.clamp:
        notifier.clampNodePeriodToParent(nodeId, r.wanted);
      case ExceedsParentChoice.cancel || null:
        break;
    }
  }
}

enum ExceedsParentChoice { widen, clamp, cancel }

/// 상위 기간을 넘었을 때 묻는 창 (목업 "상위 기간을 넘어요")
Future<ExceedsParentChoice?> showExceedsParentDialog(
  BuildContext context, {
  required String parentName,
  required NodePeriod parent,
  required NodePeriod wanted,
}) {
  String f(int d) => StudyDateUtils.formatMonthDayWeek(d);
  Widget label(String t) =>
      Text(t, maxLines: 1, overflow: TextOverflow.ellipsis);
  return showDialog<ExceedsParentChoice>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: label('상위 기간을 넘어요'),
      content: AllowWrap(
        child: Text(
          '$parentName의 기간은 ${f(parent.s)} ~ ${f(parent.e)}이에요. '
          '고른 기간은 ${f(wanted.s)} ~ ${f(wanted.e)}예요.',
          style: TextStyle(fontSize: 14, color: ctx.colors.mute),
        ),
      ),
      actionsOverflowDirection: VerticalDirection.down,
      actions: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(ExceedsParentChoice.widen),
              child: label('상위까지 늘리기'),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(ExceedsParentChoice.clamp),
              child: label('상위 기간 안으로 맞추기'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(ctx).pop(ExceedsParentChoice.cancel),
              child: label('취소'),
            ),
          ],
        ),
      ],
    ),
  );
}

/// 날짜 칸: 누르면 날짜 고르기 창
class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.day,
    required this.onPicked,
  });

  final String label;
  final int day;
  final ValueChanged<int> onPicked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: label,
      button: true,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          minimumSize: const Size(0, 36),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          side: BorderSide(color: c.line),
          foregroundColor: c.ink,
        ),
        onPressed: () async {
          // 앱 달력이 다루는 범위(2024-12-30 ~ 2029-12-31) 안에서 고른다
          final d = StudyDateUtils.dateFromDayIndex(day);
          final first = StudyDateUtils.epochMondayUtc;
          final picked = await showDatePicker(
            context: context,
            initialDate: DateTime(d.year, d.month, d.day),
            firstDate: DateTime(first.year, first.month, first.day),
            lastDate: DateTime(2029, 12, 31),
            helpText: label,
          );
          if (picked != null) onPicked(StudyDateUtils.dayIndexFromDate(picked));
        },
        child: Text(
          StudyDateUtils.isoFromDayIndex(day),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13),
        ),
      ),
    );
  }
}
