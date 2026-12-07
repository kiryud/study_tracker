import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/monotonic_clock.dart';
import '../../../feature/local/provider/app_state_provider.dart';

/// 앱이 백그라운드에서 돌아오면 바로 '지금'을 맞춘다.
///
/// 측정 시간은 저장한 시각에서 계산하므로 쉬는 동안 타이머가 멈춰도 틀리지
/// 않는다. 다만 다음 틱(최대 250ms)을 기다리지 않고, 쉬는 동안 지난 시험 단계도
/// 돌아오는 즉시 따라잡게 한다. 단조 시계는 기기가 잠든 동안 멈췄을 수 있어
/// 네이티브 시계로 다시 맞춘 뒤 한 번 더 맞춘다. 수명 주기는 UI 계층에서 받아
/// 상태에 알린다.
class ResumeClockRefresh extends ConsumerStatefulWidget {
  const ResumeClockRefresh({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ResumeClockRefresh> createState() => _ResumeClockRefreshState();
}

class _ResumeClockRefreshState extends ConsumerState<ResumeClockRefresh> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(
      onResume: () async {
        final n = ref.read(appStateProvider.notifier);
        n.refreshClock();
        await MonotonicClock.instance.sync();
        if (mounted) n.refreshClock();
      },
    );
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
