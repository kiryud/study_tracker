// 기능: 시험: 진행 중 템플릿이 없어져도 이어짐
// 근거: 근거 못 찾음
// 옮기기 전: test/audit_stage4_test.dart
//
// 옮기기 전 머리말:
// 감사(spec/audit_gemini_1207.md) 4단계: 시간·날짜 P1 재현 테스트
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/domain_models.dart';

import '../../helpers/app_harness.dart';

void main() {
  group('진행 중 시험의 템플릿이 없어져도', () {
    test('진행 중 시험은 시작할 때의 템플릿으로 감(목록에 없어도)', () {
      const tpl = ExamTemplate(
        id: 'x',
        name: '모의고사',
        kind: ExamKind.single,
        area: '',
        items: [ExamStepItem(subjectName: '국어', minutes: 80)],
      );
      final st = AppState.initial().copyWith(
        examTemplates: const [],
        activeExamRun: const ActiveExamRun(
          template: tpl,
          stepIndex: 0,
          stepStartMs: 0,
          overallStartMs: 0,
          outcomes: [],
        ),
      );
      expect(st.activeExamTemplate, same(tpl));
    });

    testWidgets('시험 전체 화면이 그려지고 끝까지 감', (t) async {
      final h = await AppHarness.launch(t);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(TrackerSubTab.exam);
      h.n.startExam(h.st.examTemplates.first);
      h.n.setTimerFullscreen(true);
      await AppHarness.settle(t);
      expect(t.takeException(), isNull);
      h.n.setTimerFullscreen(false);
      await AppHarness.settle(t);
      h.n.stopEntireExam();
      h.n.finalizeStopResult(registerToPlanner: false);
      expect(h.st.startBlock, isNull);
      await h.dispose();
    });
  });
}
