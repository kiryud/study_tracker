// 기능: 나에게 맞추기 5/8 시험 미리보기
// 근거: spec/decisions.md:63
// 옮기기 전: test/onboarding_exam_preview_bb_test.dart
//
// 옮기기 전 머리말:
// issues_1208b BB: 나에게 맞추기 5/8 측정 방식의 시험 미리보기는 트래커 시험
// 화면(ExamTimerView)을 그대로 축소해 보인다. 템플릿이 있으면 과목 칩·시간표
// 줄이 보이고, 없으면 시험을 고르기 전 빈 화면. 누를 수 없다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';
import 'package:study_tracker/ui/pages/tracker/tracker_page.dart';

import '../../helpers/app_harness.dart';

final _next = find.byKey(const ValueKey('onb_next'));
final _preview = find.byKey(const ValueKey('onb_exam_preview'));

Finder _inPreview(Finder f) => find.descendant(of: _preview, matching: f);

Future<AppHarness> _openExam(
  WidgetTester t,
  Size size, {
  double textScale = 1,
  bool empty = false,
}) async {
  t.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final h = await AppHarness.launch(
    t,
    size: size,
    overrides: [
      ...AppHarness.offlineServer,
      if (empty)
        appSeedLoaderProvider.overrideWithValue(
          () async => <String, dynamic>{},
        ),
    ],
  );
  appRouter.go(AppPage.onboarding.path);
  await AppHarness.settle(t);
  String now() => t.widget<Text>(find.byKey(const ValueKey('onb_title'))).data!;
  for (var i = 0; i < 20 && now() != '측정 방식'; i++) {
    await t.ensureVisible(_next);
    await t.tap(_next);
    await AppHarness.settle(t);
  }
  expect(now(), '측정 방식');
  await t.tap(find.text('시험').first);
  await AppHarness.settle(t);
  return h;
}

const _sizes = [
  Size(320, 640),
  Size(600, 900),
  Size(840, 900),
  Size(1280, 900),
  Size(844, 390),
];

void main() {
  for (final size in _sizes) {
    for (final s in [1.0, 1.3]) {
      final tag = '${size.width.toInt()}×${size.height.toInt()} s=$s';

      testWidgets('템플릿 있음: 시험 이름·교시, 과목 칩, 시간표 줄 ($tag)', (t) async {
        final h = await _openExam(t, size, textScale: s);
        expect(t.takeException(), isNull);
        final tpl = h.st.selectedExamTemplate!;
        final first = tpl.testOnlyItems.first;
        expect(_preview, findsOneWidget);
        expect(_inPreview(find.byType(ExamTimerView)), findsOneWidget);
        // 대상 줄: 시험 이름 · 1/n교시 · 첫 과목
        expect(_inPreview(find.text(tpl.name)), findsOneWidget);
        expect(
          _inPreview(
            find.text('1/${tpl.testOnlyItems.length}교시 · ${first.subjectName}'),
          ),
          findsOneWidget,
        );
        // 남은 시간: 첫 과목 시간 전부
        expect(
          _inPreview(
            find.text(
              StudyDateUtils.formatCountdownClock(first.minutes * 60.0),
              findRichText: true,
            ),
          ),
          findsWidgets,
        );
        // 과목 칩(과목마다 하나)과 시간표 줄
        for (final it in tpl.testOnlyItems) {
          expect(_inPreview(find.text(it.subjectName!)), findsWidgets);
        }
        expect(
          _inPreview(find.byKey(const ValueKey('exam_timeline'))),
          findsOneWidget,
        );
        // 미리보기는 진행 중 시험을 만들지 않는다
        expect(h.st.activeExamRun, isNull);
        await h.dispose();
      });

      testWidgets('템플릿 없음: 시험 고르기 전 빈 화면 ($tag)', (t) async {
        final h = await _openExam(t, size, textScale: s, empty: true);
        expect(t.takeException(), isNull);
        expect(h.st.examTemplates, isEmpty);
        expect(_preview, findsOneWidget);
        expect(_inPreview(find.text('시험 고르기')), findsOneWidget);
        expect(
          _inPreview(find.byKey(const ValueKey('exam_timeline'))),
          findsNothing,
        );
        await h.dispose();
      });
    }
  }

  testWidgets('미리보기는 누를 수 없다: 눌러도 시험이 시작되거나 창이 뜨지 않음', (t) async {
    final h = await _openExam(t, const Size(390, 844));
    final routes = find.byType(BottomSheet);
    for (final f in [
      find.byIcon(LucideIcons.pause),
      find.text(h.st.selectedExamTemplate!.name),
    ]) {
      final hit = _inPreview(f);
      if (hit.evaluate().isEmpty) continue;
      await t.tap(hit.first, warnIfMissed: false);
      await AppHarness.settle(t);
    }
    expect(h.st.activeExamRun, isNull);
    expect(routes, findsNothing);
    await h.dispose();
  });
}
