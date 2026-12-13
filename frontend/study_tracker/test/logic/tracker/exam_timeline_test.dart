// 기능: 시험: 타임라인 표시 여부
// 근거: 근거 못 찾음
// 옮기기 전: test/exam_timeline_h4_test.dart
//
// 옮기기 전 머리말:
// issues_1208 H-4: 과목이 하나뿐인 시험은 타임라인을 그리지 않는다
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/domain_models.dart';

import '../../helpers/app_harness.dart';

Future<void> _run(WidgetTester t, ExamTemplate tpl, Matcher timeline) async {
  final h = await AppHarness.launch(t, size: const Size(390, 844));
  h.n.selectMainTab(.tracker);
  h.n.setTrackerSubTab(TrackerSubTab.exam);
  expect(h.n.startExam(tpl), isNull);
  await AppHarness.settle(t);
  expect(find.byKey(const ValueKey('exam_timeline')), timeline);
  expect(t.takeException(), isNull);
  await h.dispose();
}

void main() {
  const subject = ExamStepItem(subjectName: '과목', minutes: 30);
  const pause = ExamStepItem(breakMinutes: 10);

  testWidgets('과목 하나(쉬는 시간 포함 복합이어도): 타임라인 없음', (t) async {
    await _run(
      t,
      const ExamTemplate(
        id: 't1',
        name: '하나',
        kind: .combined,
        area: '',
        items: [subject, pause],
      ),
      findsNothing,
    );
  });

  testWidgets('과목 둘 이상: 타임라인 있음', (t) async {
    await _run(
      t,
      const ExamTemplate(
        id: 't2',
        name: '둘',
        kind: .combined,
        area: '',
        items: [
          subject,
          pause,
          ExamStepItem(subjectName: '다음', minutes: 30),
        ],
      ),
      findsOneWidget,
    );
  });
}
