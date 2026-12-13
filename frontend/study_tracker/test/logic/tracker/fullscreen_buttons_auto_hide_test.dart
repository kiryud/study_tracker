import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_visuals.dart';

import '../../helpers/app_harness.dart';

enum _Mode { dial, digits, stopwatch, exam }

Future<AppHarness> _open(WidgetTester t, Size size, _Mode mode) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.tracker);
  switch (mode) {
    case _Mode.dial || _Mode.digits:
      h.n.setTrackerSubTab(.pomo);
      h.n.setPomoView(mode == _Mode.dial ? .dial : .countdown);
    case _Mode.stopwatch:
      // 전체화면 숫자 시계는 재고 있는 스톱워치일 때
      h.n.setTrackerSubTab(.stopwatch);
      h.n.startOrTogglePauseTimer();
    case _Mode.exam:
      h.n.setTrackerSubTab(.exam);
      h.n.startExam(h.st.examTemplates.first);
  }
  h.n.setTimerFullscreen(true);
  await AppHarness.settle(t);
  return h;
}

void main() {
  testWidgets('버튼은 시계 위에 떠 있고 자동으로 숨었다가 탭하면 다시 보인다', (t) async {
    final h = await _open(t, const Size(390, 844), _Mode.dial);
    final disc = t
        .widget<PomodoroDiscWidget>(find.byType(PomodoroDiscWidget).last)
        .size;
    Finder opacity() => find.ancestor(
      of: find.byTooltip('전체 화면 나가기'),
      matching: find.byType(AnimatedOpacity),
    );
    expect(t.widget<AnimatedOpacity>(opacity().first).opacity, 1);
    await t.pump(const Duration(seconds: 4));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.widget<AnimatedOpacity>(opacity().first).opacity, 0);
    // 숨어도 시계 크기는 그대로(버튼 자리와 무관)
    expect(
      t.widget<PomodoroDiscWidget>(find.byType(PomodoroDiscWidget).last).size,
      disc,
    );
    await t.tapAt(const Offset(195, 422));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.widget<AnimatedOpacity>(opacity().first).opacity, 1);
    await h.dispose();
  });
}
