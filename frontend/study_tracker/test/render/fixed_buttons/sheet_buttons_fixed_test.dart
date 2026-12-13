import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/widget/common/help_sheet.dart';
import 'package:study_tracker/ui/widget/common/node_picker_sheet.dart';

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

    BuildContext ctxOf(WidgetTester t) =>
        t.element(find.byType(Scaffold).first);

    testWidgets('도움말 닫기', (t) async {
      final h = await open(t);
      showScreenHelpSheet(ctxOf(t), 'analysis');
      await expectOnScreen(t, '닫기');
      await h.dispose();
    });

    testWidgets('대상 고르기 확정', (t) async {
      final h = await open(t);
      showNodePickerSheet(ctxOf(t), start: 'math');
      await expectOnScreen(t, '이 노드로 재기');
      await h.dispose();
    });
  });
}
