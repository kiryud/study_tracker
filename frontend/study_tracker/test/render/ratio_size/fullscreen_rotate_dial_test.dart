import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_visuals.dart';

import 'package:study_tracker/ui/pages/tracker/tracker_page.dart';
import '../../helpers/app_harness.dart';

void main() {
  testWidgets('전체화면 타이머를 돌리면 원판 크기를 돌린 뒤의 칸에 맞춤(세로 폰을 눕힘)', (t) async {
    // 세로 폰 390×844: 돌리면 칸이 844×390(가로)라 높이 390에 맞아야 함
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.selectMainTab(.tracker);
    h.n.setTrackerSubTab(.pomo);
    h.n.setPomoView(.dial);
    h.n.setTimerFullscreen(true);
    await AppHarness.settle(t);
    double disc() =>
        t.widget<PomodoroDiscWidget>(find.byType(PomodoroDiscWidget).last).size;
    final upright = disc();
    h.n.toggleFullscreenRotation();
    await AppHarness.settle(t);
    final turned = disc();
    // issues_1208 G: 원판은 짧은 변 × 비율 하나로만(버튼 자리를 빼지 않음).
    // 돌려도 짧은 변은 390이라 같은 크기.
    const want = 390 * FullscreenTimerOverlay.clockRatio;
    expect(upright, closeTo(want, 0.01));
    expect(turned, closeTo(want, 0.01));
    await h.dispose();
  });
}
