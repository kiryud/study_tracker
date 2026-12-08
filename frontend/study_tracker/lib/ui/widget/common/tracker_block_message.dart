import 'package:flutter/widgets.dart';

import '../../../core/enum/app_enums.dart';
import '../../../core/extensions/context_extensions.dart';

/// 트래커 칸 이동·측정 시작이 막혔을 때 알리는 문구. 문구는 여기 한 곳에서만 만든다.
extension TrackerBlockMessage on BuildContext {
  void showTrackerBlocked(TrackerBlock block) =>
      showAppSnackBar(switch (block) {
        .pendingResult => '측정 결과를 먼저 저장하거나 버려 주세요.',
        .measuring => '측정 중에는 바꿀 수 없어요. 멈춘 뒤 바꿔 주세요.',
      });

  void showLeaveBlocked(LeaveBlock block) => showAppSnackBar(switch (block) {
    .examRunning => '시험 중에는 트래커 밖으로 나갈 수 없어요. 시험을 멈춘 뒤 이동해 주세요.',
  });
}
