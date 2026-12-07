// 확인 필요 처리 창(나중에 / 못 했음 / 했음). 플래너·알림함·특이사항 목록이 같이 쓴다.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_page.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/app_state.dart';
import '../../../models/domain_models.dart';
import 'allow_wrap.dart';

/// 확인 필요 처리 창. 못 했음은 [onNotDone](사유 입력 열기), 했음은 바로 확인 처리.
Future<void> showCheckResolveDialog(
  BuildContext context,
  WidgetRef ref,
  AppState st,
  PlanCheckItem ck, {
  required VoidCallback onNotDone,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(ck.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      content: AllowWrap(
        child: Text(
          '${StudyDateUtils.formatMonthDayWeek(ck.day)} · ${st.laneById(ck.laneId)?.path ?? ''} · ${ck.kindLabel}\n시간이 지났는데 기록이 없어요. 했나요?',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('나중에'),
        ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: context.colors.amber,
          ),
          onPressed: () {
            Navigator.of(ctx).pop();
            onNotDone();
          },
          child: const Text('못 했음'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(ctx).pop();
            ref.read(appStateProvider.notifier).markCheckDone(ck.id);
            context.showAppSnackBar('했음으로 확인했어요.');
          },
          child: const Text('했음'),
        ),
      ],
    ),
  );
}

/// 플래너 밖(알림함·특이사항 목록)에서 확인 항목을 누를 때.
/// 사유 필요는 바로, 확인 필요는 창에서 못 했음을 고르면 플래너 사유 입력으로 간다.
Future<void> resolveCheckOutsidePlanner(
  BuildContext context,
  WidgetRef ref,
  PlanCheckItem ck,
) async {
  void toReason() {
    ref.read(appStateProvider.notifier).requestCheckReason(ck.id);
    context.go(AppPage.home.path);
  }

  if (ck.status == .needReason) {
    toReason();
    return;
  }
  await showCheckResolveDialog(
    context,
    ref,
    ref.read(appStateProvider),
    ck,
    onNotDone: toReason,
  );
}
