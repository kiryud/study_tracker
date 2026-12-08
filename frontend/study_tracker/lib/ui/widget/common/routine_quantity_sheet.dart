// 수량 루틴 입력 시트 (리마인더에서 옮김)
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/domain_models.dart';
import 'action_sheet.dart';
import 'app_wheel_picker.dart';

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
            // 숫자 휠(issues_1208b AS). 0보다 작은 값은 저장할 때 0으로.
            Center(
              child: SizedBox(
                width: numberWheelWidth,
                height: dayStartWheelHeight,
                child: AppNumberWheel(
                  key: const ValueKey('routine_qty_wheel'),
                  value: val,
                  unit: routine.qtyUnit ?? '',
                  onChanged: (v) => setLocal(() => val = v),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
