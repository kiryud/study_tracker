// 노드 만료·되돌리기·삭제 동작(issues_1208 N-2·N-3). 노드를 지우거나 만료하는
// 화면은 모두 이 함수들을 쓴다.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/extensions/context_extensions.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/node_lifecycle.dart';
import '../../../models/node_tree.dart';
import 'allow_wrap.dart';

/// 직접 만료(지금 시각). 기록은 그대로 남는다.
void expireNodeWithMessage(BuildContext context, WidgetRef ref, TreeNode n) {
  final block = ref.read(appStateProvider.notifier).expireNodeNow(n.id);
  context.showAppSnackBar(switch (block) {
    null => '만료했어요. 기록은 남아요.',
    ExpireBlock.alreadyExpired => '이미 만료된 노드예요.',
    ExpireBlock.missing => '노드를 찾을 수 없어요.',
  });
}

/// 만료 되돌리기
void restoreNodeWithMessage(BuildContext context, WidgetRef ref, TreeNode n) {
  final block = ref.read(appStateProvider.notifier).restoreExpiredNode(n.id);
  context.showAppSnackBar(switch (block) {
    null => '만료를 되돌렸어요.',
    RestoreBlock.parentExpired => '상위 노드부터 되돌려 주세요.',
    RestoreBlock.periodEnded => '기간이 끝났어요. 기간을 늘려 주세요.',
    RestoreBlock.notExpired => '만료되지 않은 노드예요.',
    RestoreBlock.missing => '노드를 찾을 수 없어요.',
  });
}

enum _DeleteChoice { delete, expire }

final _compact = TextButton.styleFrom(
  visualDensity: VisualDensity.compact,
  padding: const EdgeInsets.symmetric(horizontal: 8),
);

/// 삭제 확인 창: 함께 지워지는 하위·계획·기록 수를 알리고 [취소][삭제],
/// 대신 만료하기를 고를 수 있다. 측정이 그 노드를 쟀으면 막는다.
Future<void> confirmDeleteNode(
  BuildContext context,
  WidgetRef ref,
  TreeNode n,
) async {
  final st = ref.read(appStateProvider);
  if (st.measuresAny(st.subtreeIds(n.id))) {
    context.showAppSnackBar('측정 중인 노드는 지울 수 없어요.');
    return;
  }
  final k = st.deletionCountsOf(n.id);
  final danger = Theme.of(context).colorScheme.error;
  final choice = await showDialog<_DeleteChoice>(
    context: context,
    builder: (ctx) => AlertDialog(
      key: const ValueKey('node_delete_dialog'),
      title: Text(
        "'${n.name}' 삭제",
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      content: SingleChildScrollView(
        child: AllowWrap(
          child: Text(
            '만료와 달리 완전한 삭제가 진행됩니다. 하위 노드 ${k.descendants}개, '
            '계획 ${k.plans}개, 기록 ${k.records}개가 함께 지워지고 되돌릴 수 없어요.',
          ),
        ),
      ),
      actions: [
        // 한 줄: 왼쪽 '대신 만료하기'가 남는 폭을 쓰고(좁으면 말줄임), 취소·삭제는 제 폭
        Row(
          children: [
            Expanded(
              child: n.isExpired
                  ? const SizedBox.shrink()
                  : Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        key: const ValueKey('node_delete_expire_instead'),
                        style: _compact,
                        onPressed: () =>
                            Navigator.of(ctx).pop(_DeleteChoice.expire),
                        child: const Text(
                          '대신 만료하기',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
            ),
            TextButton(
              style: _compact,
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('취소', maxLines: 1),
            ),
            const SizedBox(width: 4),
            FilledButton(
              key: const ValueKey('node_delete_confirm'),
              style: FilledButton.styleFrom(
                backgroundColor: danger,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              onPressed: () => Navigator.of(ctx).pop(_DeleteChoice.delete),
              child: const Text('삭제', maxLines: 1),
            ),
          ],
        ),
      ],
    ),
  );
  if (choice == null || !context.mounted) return;
  switch (choice) {
    case _DeleteChoice.expire:
      expireNodeWithMessage(context, ref, n);
    case _DeleteChoice.delete:
      final block = ref.read(appStateProvider.notifier).deleteNode(n.id);
      context.showAppSnackBar(switch (block) {
        null => '삭제했어요.',
        NodeDeleteBlock.measuring => '측정 중인 노드는 지울 수 없어요.',
        NodeDeleteBlock.missing => '노드를 찾을 수 없어요.',
      });
  }
}
