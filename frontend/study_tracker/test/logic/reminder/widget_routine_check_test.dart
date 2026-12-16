// 기능: 홈 화면 위젯의 루틴 체크 = 앱의 루틴 체크와 같은 저장
// 근거: 연결 (최신):54 "루틴 체크는 위젯에서 바로 끝난다", 연결 (최신):203
//       "체크는 위젯에서 바로 끝나고", spec/notify_widget_1216.md C "체크는 앱의
//       루틴 체크와 같은 이벤트로 저장한다. 앱이 열려 있으면 화면에 바로
//       반영되고, 앱 상태가 위젯 체크를 덮어쓰지 않아야 한다."
// 승인: spec/notify_widget_1216.md 테스트 3번(2026-12-16 사용자 승인)
//
// 위치: 리마인더 › 루틴 · 네이티브(WidgetCheckReceiver)가 `study_tracker/platform`
//       채널로 보내는 'routineCheck' → PlatformBridgeHost →
//       AppStateNotifier.applyPlatformInbox → toggleRoutine, 그리고 앱이 꺼져
//       있을 때 받아 둔 체크를 앱이 상태를 읽을 때 가져오는 'takeInbox'
// 전제: 오늘 하는 루틴 둘이 아직 안 한 상태이고, 화면의 체크박스도 비어 있고,
//       위젯으로 보낸 내용에도 안 한 것으로 들어 있다
// 동작: (1) 앱이 켜져 있을 때 위젯에서 첫 루틴을 체크 (2) 앱을 끄고, 꺼져 있는
//       동안 위젯에서 둘째 루틴을 체크한 뒤 앱을 다시 켬
// 안쪽: 두 루틴 모두 저장된 상태에 오늘 체크가 있고, 앱을 한 번 더 껐다 켜도
//       남는다
// 바깥쪽: 리마인더 루틴 화면의 그 체크박스가 채워져 있고, 위젯으로 보낸 마지막
//         내용에도 한 것으로 들어 있다
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/app_clock.dart';
import 'package:study_tracker/feature/platform/platform_bridge.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/reminder_today.dart';

import '../../helpers/app_harness.dart';

/// 위젯으로 보낸 내용에서 오늘(첫 날)의 그 루틴이 한 것으로 들어 있는가
bool _doneInWidget(String payloadJson, String routineId) {
  final days = (jsonDecode(payloadJson) as Map)['days'] as List;
  final routines = (days.first as Map)['routines'] as List;
  return routines.cast<Map>().singleWhere((r) => r['id'] == routineId)['done']
      as bool;
}

/// 리마인더 루틴 화면에서 그 루틴 줄의 체크박스 값
bool? _checkboxOf(WidgetTester t, RoutineEntry r) => t
    .widget<Checkbox>(
      find.descendant(
        of: find
            .ancestor(of: find.text(r.title), matching: find.byType(Row))
            .first,
        matching: find.byType(Checkbox),
      ),
    )
    .value;

void main() {
  testWidgets('위젯의 루틴 체크: 그날 체크로 저장되고, 화면·위젯에 보이고, 앱을 다시 켜도 남음', (t) async {
    PlatformBridge.enabled = true;
    addTearDown(() => PlatformBridge.enabled = false);
    final sent = <String>[];
    // 앱이 꺼져 있는 동안 네이티브가 받아 둔 것(앱이 상태를 읽을 때 한 번 넘김)
    var kept = <Map<String, Object?>>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      PlatformBridge.channel,
      (call) async {
        switch (call.method) {
          case 'widgetsUpdate':
            sent.add((call.arguments as Map)['payload'] as String);
          case 'takeInbox':
            final out = {'routineChecks': kept};
            kept = [];
            return out;
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        PlatformBridge.channel,
        null,
      ),
    );

    var h = await AppHarness.launch(t);
    h.n.navigateTo(mainTab: .reminder, reminderBranch: ReminderBranch.routine);
    await AppHarness.settle(t);
    final today = h.st.todayIndex;
    final open = h.st.todayRoutines
        .where((r) => !r.doneOn(today) && !r.hasQty)
        .toList();
    expect(open.length, greaterThanOrEqualTo(2), reason: '오늘 안 한 루틴이 둘 이상');
    final first = open[0], second = open[1];
    RoutineEntry now(RoutineEntry r) =>
        h.st.routines.singleWhere((x) => x.id == r.id);

    // 전제
    for (final r in [first, second]) {
      expect(now(r).doneOn(today), isFalse);
      expect(_checkboxOf(t, r), isFalse);
      expect(_doneInWidget(sent.last, r.id), isFalse);
    }

    // 동작 1: 앱이 켜져 있을 때 위젯에서 체크(WidgetCheckReceiver가 보내는 값)
    Object? reply;
    await t.binding.defaultBinaryMessenger.handlePlatformMessage(
      PlatformBridge.channel.name,
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('routineCheck', {
          'routineId': first.id,
          'done': true,
          'atMs': AppClock.read().wallMs,
        }),
      ),
      (data) => reply = const StandardMethodCodec().decodeEnvelope(data!),
    );
    await AppHarness.settle(t);
    expect(reply, isTrue, reason: '앱이 체크를 받아 처리함');

    // 안쪽·바깥쪽: 화면에 바로 반영, 다른 루틴은 그대로
    expect(now(first).doneOn(today), isTrue);
    expect(now(second).doneOn(today), isFalse);
    expect(_checkboxOf(t, first), isTrue);
    expect(_checkboxOf(t, second), isFalse);
    expect(_doneInWidget(sent.last, first.id), isTrue);

    // 동작 2: 앱이 꺼져 있는 동안 위젯에서 체크 → 네이티브가 받아 둠 → 앱을 켬
    kept = [
      {'routineId': second.id, 'done': true, 'atMs': AppClock.read().wallMs},
    ];
    h = await h.relaunch();
    h.n.navigateTo(mainTab: .reminder, reminderBranch: ReminderBranch.routine);
    await AppHarness.settle(t);

    // 안쪽: 앞의 체크는 저장돼 있었고, 받아 둔 체크도 들어옴
    expect(now(first).doneOn(today), isTrue);
    expect(now(second).doneOn(today), isTrue);
    // 바깥쪽
    expect(_checkboxOf(t, first), isTrue);
    expect(_checkboxOf(t, second), isTrue);
    expect(_doneInWidget(sent.last, first.id), isTrue);
    expect(_doneInWidget(sent.last, second.id), isTrue);

    // 앱 상태를 다시 읽어도 남는다(받아 둔 것은 이미 비었다)
    expect(kept, isEmpty);
    h = await h.relaunch();
    expect(now(first).doneOn(today), isTrue);
    expect(now(second).doneOn(today), isTrue);
    await h.dispose();
  });
}
