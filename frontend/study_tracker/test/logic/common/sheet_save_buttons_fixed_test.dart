import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

void main() {
  group('시트 버튼은 고정(가로 폰 780×360, 글자 1.3배)', () {
    Future<AppHarness> open(WidgetTester t) async {
      final h = await AppHarness.launch(t, size: const Size(780, 360));
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearAllTestValues);
      await AppHarness.settle(t);
      return h;
    }

    Future<void> expectOnScreen(WidgetTester t, String label) async {
      await AppHarness.settle(t);
      final f = find.text(label).last;
      expect(f, findsOneWidget);
      expect(t.getRect(f).bottom, lessThanOrEqualTo(360), reason: label);
      expect(t.getRect(f).top, greaterThanOrEqualTo(0), reason: label);
    }

    testWidgets('보기 만들기 저장', (t) async {
      final h = await open(t);
      h.n.selectMainTab(.analysis);
      h.n.setAnalysisSubTab(.views);
      await AppHarness.settle(t);
      final chip = find.widgetWithText(ActionChip, '보기 만들기');
      await t.ensureVisible(chip);
      await t.tap(chip);
      await expectOnScreen(t, '저장');
      await h.dispose();
    });

    testWidgets('기록 고치기 저장', (t) async {
      final h = await open(t);
      h.n.selectMainTab(.tracker);
      h.n.setTrackerSubTab(.log);
      await AppHarness.settle(t);
      final row = find.ancestor(
        of: find.byWidgetPredicate(
          (w) => w is Container && w.constraints?.minHeight == 58,
        ),
        matching: find.byType(InkWell),
      );
      await t.ensureVisible(row.first);
      await t.tap(row.first, warnIfMissed: false);
      await expectOnScreen(t, '저장');
      await h.dispose();
    });
  });
}
