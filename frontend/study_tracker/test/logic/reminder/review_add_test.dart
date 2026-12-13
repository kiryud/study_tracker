// 기능: 리마인더 추가: 복습
// 근거: 근거 못 찾음
// 옮기기 전: test/reminder_input_u_test.dart
//
// 옮기기 전 머리말:
// issues_1208 U: 리마인더 추가 화면(투두·루틴·복습)과 입력 화면 공통 틀
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

/// 리마인더에서 [button] 묶음(루틴·복습·투두)의 추가 화면을 연다
Future<AppHarness> _open(
  WidgetTester t,
  String button, {
  Size size = const Size(390, 844),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.reminder);
  await AppHarness.settle(t);
  final add = find.widgetWithText(TextButton, button);
  await t.ensureVisible(add);
  await AppHarness.settle(t);
  await t.tap(add);
  await AppHarness.settle(t);
  return h;
}

Future<void> _name(WidgetTester t, String name) async {
  await t.enterText(find.byType(TextField).first, name);
  await AppHarness.settle(t);
}

Future<void> _save(WidgetTester t) async {
  await t.tap(find.byKey(const ValueKey('input_save')));
  await AppHarness.settle(t);
}

void main() {
  tearDown(resetTestClock);

  group('복습', () {
    testWidgets('간격 칩 없음, 설정 간격을 그대로, 노드는 아무 깊이', (t) async {
      final h = await _open(t, '복습');
      expect(find.byType(InputChip), findsNothing);
      expect(find.textContaining('+ '), findsNothing);
      final area = h.st.tree.roots.firstWhere((r) => !r.isExpired);
      await _name(t, '영역 복습');
      // 영역(루트)도 고를 수 있다
      await t.tap(find.byKey(const ValueKey('reminder_node')));
      await AppHarness.settle(t);
      await t.tap(find.byKey(ValueKey('picker_kid_${area.id}')));
      await AppHarness.settle(t);
      await t.tap(find.text('이 노드로'));
      await AppHarness.settle(t);
      await _save(t);
      final r = h.st.reviews.last;
      expect(r.laneId, area.id);
      expect(r.customIntervals, isNull, reason: '항목마다 간격을 두지 않음');
      expect(r.dueDay, h.st.todayIndex + h.st.reviewIntervals.first);
    });
  });
}
