// 수량 루틴 입력 시트 (리마인더에서 옮김)
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/extensions/context_extensions.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/domain_models.dart';
import 'action_sheet.dart';

/// 수량 루틴 입력 시트. 목표에 닿으면 했음으로 체크된다. 리마인더·알림함이 같이 쓴다.
Future<void> showRoutineQuantitySheet(
  BuildContext context,
  WidgetRef ref,
  RoutineEntry routine,
) async {
  int val = routine.qtyOn(ref.read(appStateProvider).todayIndex);
  await showActionSheet<void>(
    context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) {
        final c = ctx.colors;
        return ActionSheet(
          title: '${routine.title} 수량',
          description:
              '목표 ${routine.qtyGoal}${routine.qtyUnit}. 목표에 닿으면 했음으로 체크돼요.',
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('취소', maxLines: 1),
            ),
            FilledButton(
              onPressed: () {
                ref
                    .read(appStateProvider.notifier)
                    .updateRoutineQuantity(routine.id, val);
                Navigator.of(ctx).pop();
              },
              child: const Text('저장', maxLines: 1),
            ),
          ],
          children: [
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
          ],
        );
      },
    ),
  );
}
