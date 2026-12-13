import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('측정 결과 창 버튼은 아래 인셋(홈 표시줄) 밖', (t) async {
    t.view.padding = const FakeViewPadding(bottom: 40);
    t.view.viewPadding = const FakeViewPadding(bottom: 40);
    addTearDown(t.view.reset);
    final h = await AppHarness.launch(t, size: const Size(1024, 420));
    h.n.selectMainTab(.tracker);
    h.n.setTrackerSubTab(.stopwatch);
    h.n.startOrTogglePauseTimer();
    h.jumpWallClock(30 * 60 * 1000);
    h.n.refreshClock();
    h.n.stopActiveTimer();
    await AppHarness.settle(t);
    final buttons = t.getRect(
      find.byKey(const ValueKey('stop_result_buttons')),
    );
    expect(buttons.bottom, lessThanOrEqualTo(420 - 40));
    await h.dispose();
  });
}
