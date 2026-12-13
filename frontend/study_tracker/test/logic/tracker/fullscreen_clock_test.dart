// 기능: 전체화면 시계: 크기 비율, 버튼 숨김
// 근거: CLAUDE.md:24, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:231
// 옮기기 전: test/fullscreen_clock_ratio_test.dart
//
// 옮기기 전 머리말:
// spec/issues_1208.md G: 전체화면 시계는 화면 짧은 변 × 비율 하나(세로·가로·회전 같음)
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/pages/tracker/tracker_page.dart';
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_visuals.dart';

import '../../helpers/app_harness.dart';

const _sizes = {
  '폰 세로': Size(390, 844),
  '폰 가로': Size(844, 390),
  '태블릿 세로': Size(820, 1180),
  '태블릿 가로': Size(1180, 820),
};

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

/// 시계가 화면 짧은 변에서 차지하는 비율(원판은 지름, 숫자는 긴 쪽 폭)
double _ratio(WidgetTester t, Size screen, _Mode mode) {
  final short = math.min(screen.width, screen.height);
  if (mode == _Mode.dial) {
    return t
            .widget<PomodoroDiscWidget>(find.byType(PomodoroDiscWidget).last)
            .size /
        short;
  }
  final r = t.getRect(find.byType(DigitalClockDisplay).last);
  return math.max(r.width, r.height) / short;
}

void main() {
  const want = FullscreenTimerOverlay.clockRatio;
  for (final MapEntry(key: name, value: size) in _sizes.entries) {
    for (final mode in _Mode.values) {
      for (final rotated in [false, true]) {
        testWidgets('$name ${mode.name}${rotated ? ' 회전' : ''}: 짧은 변의 $want', (
          t,
        ) async {
          final h = await _open(t, size, mode);
          if (rotated) {
            h.n.toggleFullscreenRotation();
            await AppHarness.settle(t);
          }
          expect(_ratio(t, size, mode), closeTo(want, 0.005));
          // 시계 칸은 화면 가운데(안전 영역과 상관없이)
          final c = t.getCenter(find.byKey(FullscreenTimerOverlay.clockKey));
          expect(c.dx, closeTo(size.width / 2, 0.01));
          expect(c.dy, closeTo(size.height / 2, 0.01));
          expect(t.takeException(), isNull);
          await h.dispose();
        });
      }
    }
  }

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
