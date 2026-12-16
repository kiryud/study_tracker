// 기능: 상태 표시줄 알림의 종료 = 앱 안 모두 멈추기와 같은 기록 저장
// 근거: 뼈대 (최신):189 "상태 표시줄 알림에는 종료 버튼이 있다. 누르면 모두
//       멈추기와 같고, 기록은 저장된다.", spec/notify_widget_1216.md A
//       "상단바에서 종료하면 기록만 저장하고 결과 창은 띄우지 않는다"
// 승인: spec/notify_widget_1216.md 테스트 2번(2026-12-16 사용자 승인)
//
// 위치: 트래커(카운트업 측정 중) · 네이티브가 `study_tracker/platform` 채널로
//       보내는 'stop' → PlatformBridgeHost → AppStateNotifier.applyPlatformInbox
// 전제: 측정 중이고, 측정 알림이 떠 있고, 그 측정의 기록은 아직 없다
// 동작: 알림의 종료를 누름(네이티브가 보내는 것과 같은 메시지를 채널에 넣음)
// 안쪽: 측정 상태가 비고, 결과 대기가 없고, 저장된 기록이 앱 안에서 모두
//       멈추기 → 등록 없이 넘기기를 했을 때와 같다
// 바깥쪽: 결과 창이 화면에 없고, 측정 알림을 내리라는 호출이 네이티브로 간다
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/app_clock.dart';
import 'package:study_tracker/feature/platform/platform_bridge.dart';
import 'package:study_tracker/models/app_state.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

const _min = 60 * 1000;
const _measured = 5 * _min;
const _resultDialog = ValueKey('stop_result_dialog');

/// 기록에서 식별값을 뺀 내용(두 측정을 견주려고 시각은 측정 시작부터 잰 값)
typedef _LogContent = ({
  int start,
  int? end,
  String? nodeId,
  String? barId,
  bool registered,
  String kind,
  String title,
  bool isExam,
  bool crashed,
});

List<_LogContent> _contentOf(AppState st, String sessionId, int base) => [
  for (final l in st.trackerLogs.where((l) => l.sessionId == sessionId))
    (
      start: l.startMs - base,
      end: l.endMs == null ? null : l.endMs! - base,
      nodeId: l.nodeId,
      barId: l.barId,
      registered: l.registered,
      kind: l.kind,
      title: l.title,
      isExam: l.isExam,
      crashed: l.crashed,
    ),
];

/// 앱이 네이티브로 보낸 호출을 받아 적는다
List<MethodCall> _recordNativeCalls(WidgetTester t) {
  final calls = <MethodCall>[];
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    PlatformBridge.channel,
    (call) async {
      calls.add(call);
      return null;
    },
  );
  addTearDown(
    () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      PlatformBridge.channel,
      null,
    ),
  );
  return calls;
}

/// 카운트업으로 [_measured]만큼 잰 상태
Future<AppHarness> _measuring(WidgetTester t) async {
  final h = await AppHarness.launch(t);
  h.n.selectMainTab(.tracker);
  h.n.setTrackerSubTab(TrackerSubTab.stopwatch);
  h.n.startOrTogglePauseTimer();
  await h.advance(_measured);
  return h;
}

void main() {
  testWidgets('상태 표시줄의 종료: 앱 안 모두 멈추기와 같은 기록이 남고 측정 상태가 비며 결과 창은 안 뜸', (
    t,
  ) async {
    // 견줄 값: 앱 안에서 모두 멈추기 → 결과 창 → 등록 없이 넘기기
    var h = await _measuring(t);
    var run = h.st.activeRun!;
    h.n.stopActiveTimer();
    await AppHarness.settle(t);
    expect(find.byKey(_resultDialog), findsOneWidget, reason: '앱 안에서는 결과 창');
    h.n.finalizeStopResult(registerToPlanner: false);
    final inApp = _contentOf(h.st, run.sessionId, run.startMs);
    expect(inApp, hasLength(1));
    expect(inApp.single.end, _measured);
    await h.dispose();

    // 상태 표시줄 알림이 붙은 앱(Android)
    PlatformBridge.enabled = true;
    addTearDown(() => PlatformBridge.enabled = false);
    final native = _recordNativeCalls(t);
    h = await _measuring(t);
    run = h.st.activeRun!;

    // 전제
    expect(h.st.activeRun, isNotNull);
    expect(h.st.pendingStopResult, isNull);
    expect(h.st.trackerLogs.where((l) => l.sessionId == run.sessionId), isEmpty);
    expect(find.byKey(_resultDialog), findsNothing);
    expect(
      native.where((c) => c.method == 'measureShow'),
      isNotEmpty,
      reason: '측정 알림이 떠 있음',
    );
    expect(native.where((c) => c.method == 'measureHide'), isEmpty);

    // 동작: 알림의 종료(MeasureStopReceiver가 보내는 값: 측정 식별값 + 누른 순간의 시계)
    final at = AppClock.read();
    Object? reply;
    await t.binding.defaultBinaryMessenger.handlePlatformMessage(
      PlatformBridge.channel.name,
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('stop', {
          'key': run.sessionId,
          'wallMs': at.wallMs,
          'monoMs': at.monoMs,
          'bootKind': 'exact',
          'bootValue': testBoot.toJson()['value'],
        }),
      ),
      (data) => reply = const StandardMethodCodec().decodeEnvelope(data!),
    );
    await AppHarness.settle(t);
    expect(reply, isTrue, reason: '앱이 종료를 받아 처리함');

    // 안쪽
    expect(h.st.activeRun, isNull);
    expect(h.st.pendingStopResult, isNull);
    expect(_contentOf(h.st, run.sessionId, run.startMs), inApp);

    // 바깥쪽
    expect(find.byKey(_resultDialog), findsNothing);
    expect(native.where((c) => c.method == 'measureHide'), hasLength(1));
    await h.dispose();
  });
}
