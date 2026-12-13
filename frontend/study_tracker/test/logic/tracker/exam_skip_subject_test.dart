// 기능: 시험: 과목 넘기기 확인, 가운데 버튼
// 근거: 근거 못 찾음
// 옮기기 전: test/exam_skip_j3_test.dart
//
// 옮기기 전 머리말:
// issues_1208 J-3·J-4: 시험 과목 넘기기는 확인 창을 거친다(전체화면도 같은 창).
// 가운데 큰 버튼은 일시정지 모양(동작은 이 과목 끝내기).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/domain_models.dart';

import '../../helpers/app_harness.dart';

const _tpl = ExamTemplate(
  id: 'j3',
  name: '넘기기',
  kind: .combined,
  area: '',
  items: [
    ExamStepItem(subjectName: '수학', minutes: 30),
    ExamStepItem(breakMinutes: 10, breakLabel: '휴식'),
    ExamStepItem(subjectName: '국어', minutes: 30),
  ],
);

Future<AppHarness> _start(WidgetTester t, {bool fullscreen = false}) async {
  final h = await AppHarness.launch(t, size: const Size(390, 844));
  h.n.selectMainTab(.tracker);
  h.n.setTrackerSubTab(TrackerSubTab.exam);
  expect(h.n.startExam(_tpl), isNull);
  if (fullscreen) h.n.setTimerFullscreen(true);
  await AppHarness.settle(t);
  return h;
}

Finder _skip(bool fullscreen) => fullscreen
    ? find.byKey(const ValueKey('fs_exam_skip'))
    : find.byTooltip('과목 건너뛰기');

void main() {
  for (final fs in [false, true]) {
    final where = fs ? '전체화면' : '일반 화면';

    testWidgets('$where: 넘기기 → 취소면 단계 그대로', (t) async {
      final h = await _start(t, fullscreen: fs);
      await t.tap(_skip(fs));
      await AppHarness.settle(t);
      expect(find.text("'수학'을 여기서 끝내고 '휴식'으로 넘길까요?"), findsOneWidget);
      // 창이 떠 있는 동안 시험 시간은 흐른다(창이 시험을 멈추지 않음)
      final before = h.st.activeExamRun!;
      h.jumpWallClock(60000);
      await AppHarness.settle(t);
      expect(h.st.activeExamRun!.stepStartMs, before.stepStartMs);
      await t.tap(find.byKey(const ValueKey('exam_skip_cancel')));
      await AppHarness.settle(t);
      expect(h.st.activeExamRun!.stepIndex, 0);
      expect(t.takeException(), isNull);
      await h.dispose();
    });

    testWidgets('$where: 넘기기 → 넘기기면 다음 단계', (t) async {
      final h = await _start(t, fullscreen: fs);
      await t.tap(_skip(fs));
      await AppHarness.settle(t);
      await t.tap(find.byKey(const ValueKey('exam_skip_confirm')));
      await AppHarness.settle(t);
      expect(h.st.activeExamRun!.stepIndex, 1);
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }

  testWidgets('마지막 과목은 시험을 마칠지 묻는다', (t) async {
    final h = await _start(t);
    h.n.advanceExamStep(skipCurrentTest: false);
    h.n.advanceExamStep(skipCurrentTest: false);
    await AppHarness.settle(t);
    await t.tap(_skip(false));
    await AppHarness.settle(t);
    expect(find.text("'국어'를 여기서 끝내고 시험을 마칠까요?"), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('exam_skip_cancel')));
    await AppHarness.settle(t);
    expect(h.st.activeExamRun!.stepIndex, 2);
    await h.dispose();
  });

  for (final fs in [false, true]) {
    testWidgets('J-4 ${fs ? '전체화면' : '일반 화면'}: 과목 중 가운데 버튼은 일시정지 모양', (
      t,
    ) async {
      final h = await _start(t, fullscreen: fs);
      expect(find.byIcon(LucideIcons.pause), findsWidgets);
      expect(find.byIcon(LucideIcons.check), findsNothing);
      if (fs) {
        await t.tap(find.byKey(const ValueKey('fs_exam_primary')));
      } else {
        await t.tap(find.byTooltip('이 과목 끝내기'));
      }
      await AppHarness.settle(t);
      expect(h.st.activeExamRun!.stepIndex, 1, reason: '동작은 이 과목 끝내기 그대로');
      await h.dispose();
    });
  }
}
