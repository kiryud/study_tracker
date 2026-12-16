import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../feature/local/provider/app_state_provider.dart';
import '../../../feature/platform/measure_notice.dart';
import '../../../feature/platform/platform_bridge.dart';

/// 앱 상태와 앱 바깥(상태 표시줄 알림·홈 화면 위젯)을 잇는다. Android만.
///
/// - 측정 상태가 바뀌면 측정 알림을 고친다(측정 알림의 내용은
///   [measureNoticeOf]가 상태에서 계산).
/// - 네이티브가 보내는 일(상태 표시줄의 종료, 위젯의 루틴 체크, 눌러서 연
///   곳)을 앱 안 동작과 같은 이벤트로 처리한다. 앱 상태를 아직 읽지 않았으면
///   거절하고, 네이티브가 받아 두었다가 앱 상태를 읽을 때 넘긴다.
/// - 앱이 앞으로 돌아오면 받아 둔 것을 가져와 처리한다.
class PlatformBridgeHost extends ConsumerStatefulWidget {
  const PlatformBridgeHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PlatformBridgeHost> createState() => _PlatformBridgeHostState();
}

class _PlatformBridgeHostState extends ConsumerState<PlatformBridgeHost> {
  AppLifecycleListener? _listener;

  @override
  void initState() {
    super.initState();
    if (!PlatformBridge.enabled) return;
    PlatformBridge.channel.setMethodCallHandler(_onCall);
    _listener = AppLifecycleListener(onResume: _drainInbox);
    ref.listenManual(
      appStateProvider.select((s) => s.initialized ? measureNoticeOf(s) : null),
      (_, next) {
        if (!ref.read(appStateProvider).initialized) return;
        PlatformBridge.showMeasure(next?.toJson());
      },
    );
  }

  Future<void> _drainInbox() async {
    if (!ref.read(appStateProvider).initialized) return;
    final inbox = await PlatformBridge.takeInbox();
    if (!mounted || inbox.isEmpty) return;
    ref.read(appStateProvider.notifier).applyPlatformInbox(inbox);
  }

  Future<Object?> _onCall(MethodCall call) async {
    if (!ref.read(appStateProvider).initialized) {
      throw PlatformException(code: 'not_ready');
    }
    final n = ref.read(appStateProvider.notifier);
    final args = Map<Object?, Object?>.from(
      (call.arguments as Map?) ?? const {},
    );
    // 받아 두었다가 넘기는 것과 같은 길로 처리한다
    n.applyPlatformInbox(switch (call.method) {
      'stop' => PlatformInbox(stop: MeasureStop.fromMap(args)),
      'routineCheck' => PlatformInbox(
        routineChecks: [RoutineCheck.fromMap(args)],
      ),
      'open' => PlatformInbox(open: args['where']! as String),
      _ => throw MissingPluginException(call.method),
    });
    return true;
  }

  @override
  void dispose() {
    _listener?.dispose();
    if (PlatformBridge.enabled) {
      PlatformBridge.channel.setMethodCallHandler(null);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
