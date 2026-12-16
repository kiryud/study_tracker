import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/app_page.dart';
import '../../../app/router/app_router.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../feature/platform/home_widgets.dart';
import '../../../feature/platform/measure_notice.dart';
import '../../../feature/platform/platform_bridge.dart';
import '../../../feature/platform/review_notices.dart';
import '../../../models/app_state.dart';

/// 앱 상태와 앱 바깥(상태 표시줄 알림·홈 화면 위젯)을 잇는다. Android만.
///
/// - 측정 상태가 바뀌면 측정 알림을 고친다(측정 알림의 내용은
///   [measureNoticeOf]가 상태에서 계산).
/// - 복습 데이터·설정이 바뀌면 복습 알림 예약을 통째로 다시 보낸다
///   ([reviewNoticesOf]).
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
    // 복습 알림 예약: 복습 데이터·설정·날짜가 바뀔 때만 다시 계산한다
    // (예약 목록은 '지금'에 따라 달라지지 않는다).
    ref.listenManual(
      appStateProvider.select((s) => s.initialized ? _reviewInputsOf(s) : null),
      (_, inputs) {
        if (inputs == null) return;
        PlatformBridge.setReviewNotices(
          reviewNoticesJson(reviewNoticesOf(ref.read(appStateProvider))),
        );
      },
      fireImmediately: true,
    );
    // 홈 화면 위젯: 복습·루틴·날짜가 바뀔 때만 다시 보낸다
    ref.listenManual(
      appStateProvider.select((s) => s.initialized ? _widgetInputsOf(s) : null),
      (_, inputs) {
        if (inputs == null) return;
        PlatformBridge.updateWidgets(
          homeWidgetPayloadOf(ref.read(appStateProvider)),
        );
      },
      fireImmediately: true,
    );
  }

  /// 위젯 내용이 달라질 수 있는 값들
  static Object _widgetInputsOf(AppState s) =>
      (s.todayIndex, s.reviews, s.routines, s.lanes, s.dayStartTime);

  /// 복습 알림 예약이 달라질 수 있는 값들(목록은 바뀔 때 새 객체가 된다)
  static Object _reviewInputsOf(AppState s) => (
    s.pushReviewEnabled,
    s.todayIndex,
    s.reviews,
    s.reviewMarks,
    s.trackerLogs,
    s.plannerRecords,
    s.nodes,
    s.lanes,
    (s.intervalReviewMinute, s.dailyReviewMinute, s.weeklyReviewMinute),
    (s.weeklyReviewWeekday, s.weekStartDay, s.dayStartTime),
    s.periodicReviewSinceDay,
  );

  Future<void> _drainInbox() async {
    if (!ref.read(appStateProvider).initialized) return;
    final inbox = await PlatformBridge.takeInbox();
    if (!mounted || inbox.isEmpty) return;
    _apply(inbox);
  }

  /// 받은 것을 처리하고, 눌러서 연 곳으로 옮겼는데 메인 페이지 위에 다른
  /// 화면(설정·알림함 등)이 떠 있으면 메인 페이지로 돌아간다. 로그인·나에게
  /// 맞추기처럼 메인 페이지에 들어오기 전 화면은 그대로 둔다.
  void _apply(PlatformInbox inbox) {
    final opened = ref
        .read(appStateProvider.notifier)
        .applyPlatformInbox(inbox);
    if (!opened) return;
    // 맨 위에 떠 있는 화면(push로 올린 것 포함)
    final at = appRouter.routerDelegate.currentConfiguration.last.route.path;
    if (_overHome.any((p) => p.path == at)) appRouter.go(AppPage.home.path);
  }

  /// 메인 페이지에서 들어가는 화면들
  static const _overHome = <AppPage>[
    .settings,
    .dashboardSettings,
    .profile,
    .syncPage,
    .specialList,
    .notifications,
    .plannerDesign,
  ];

  Future<Object?> _onCall(MethodCall call) async {
    if (!ref.read(appStateProvider).initialized) {
      throw PlatformException(code: 'not_ready');
    }
    final args = Map<Object?, Object?>.from(
      (call.arguments as Map?) ?? const {},
    );
    // 받아 두었다가 넘기는 것과 같은 길로 처리한다
    _apply(switch (call.method) {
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
