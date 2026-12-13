// 기능: 측정: 여러 구간 세션의 계획·등록
// 근거: 근거 못 찾음
// 옮기기 전: test/audit_stage4_test.dart
//
// 옮기기 전 머리말:
// 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/domain_models.dart';

import '../../helpers/app_harness.dart';

const _sec = 1000;
const _min = 60 * _sec;

void main() {
  group('여러 구간 세션', () {
    testWidgets('측정 중 계획을 옮기면 구간마다 그 계획의 제목', (t) async {
      final h = await AppHarness.launch(t);
      final bars = h.st.bars.where((b) => b.title.isNotEmpty).toList();
      final a = bars.first;
      final b = bars.firstWhere((x) => x.title != a.title);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.stopwatch);
      h.n.setTrackerTarget(TrackerTarget(nodeId: a.laneId, barId: a.id));
      h.n.startOrTogglePauseTimer();
      h.jumpWallClock(10 * _min);
      h.n.moveActiveTarget(TrackerTarget(nodeId: b.laneId, barId: b.id));
      h.jumpWallClock(5 * _min);
      h.n.stopActiveTimer();
      final sid = h.st.pendingStopResult!.sessionId;
      h.n.finalizeStopResult(registerToPlanner: false);
      final logs = h.st.trackerLogs.where((l) => l.sessionId == sid).toList()
        ..sort((x, y) => x.startMs.compareTo(y.startMs));
      expect([for (final l in logs) l.title], [a.title, b.title]);
      await h.dispose();
    });

    testWidgets('마지막 구간만 대상이 없어도 플래너에 등록할 수 있음(앞 구간만 등록)', (t) async {
      final h = await AppHarness.launch(t);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.stopwatch);
      final node = h.st.trackerTarget!.nodeId!;
      h.n.startOrTogglePauseTimer();
      h.jumpWallClock(10 * _min);
      h.n.moveActiveTarget(const TrackerTarget());
      h.jumpWallClock(5 * _min);
      h.n.stopActiveTimer();
      await AppHarness.settle(t);
      final btn = t.widget<FilledButton>(
        find.ancestor(
          of: find.text('플래너에 등록'),
          matching: find.byType(FilledButton),
        ),
      );
      expect(btn.onPressed, isNotNull);
      final sid = h.st.pendingStopResult!.sessionId;
      btn.onPressed!();
      final logs = h.st.trackerLogs.where((l) => l.sessionId == sid).toList()
        ..sort((x, y) => x.startMs.compareTo(y.startMs));
      expect(
        [for (final l in logs) (l.nodeId, l.registered)],
        [(node, true), (null, false)],
      );
      await h.dispose();
    });
  });
}
