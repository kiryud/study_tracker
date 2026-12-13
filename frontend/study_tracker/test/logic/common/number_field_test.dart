// 기능: 숫자 입력칸
// 근거: spec/decisions.md:44, spec/decisions.md:45, spec/decisions.md:47
// 옮기기 전: test/number_field_be_test.dart
//
// 옮기기 전 머리말:
// issues_1208b BE: 숫자 휠 대신 숫자 입력칸(−/+ 없음). 평소에는 값만,
// 누르면 지금 값이 든 숫자 키보드 입력. 0~999, 칸마다 최소·최대 밖 값은
// 저장할 때 되돌린다. 영역 관리 타이머 창·루틴 수량 시트.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/ui/widget/common/app_number_field.dart';

import '../../helpers/app_harness.dart';

Finder _field(String key) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.byType(TextField),
);

Future<void> _fieldType(WidgetTester t, String key, String text) async {
  final f = _field(key);
  await t.ensureVisible(f);
  await AppHarness.settle(t);
  await t.tap(f);
  await AppHarness.settle(t);
  await t.enterText(f, text);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await AppHarness.settle(t);
}

void main() {
  testWidgets('영역 관리 타이머 창: 숫자 입력칸, 휠·−/+ 없음, 범위 밖은 저장 때 최소·최대로', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.areas);
    await AppHarness.settle(t);
    await t.tap(find.text('구조 편집').first);
    await AppHarness.settle(t);
    final btn = find.textContaining(RegExp(r'^\d+/\d+분 · ')).first;
    await t.ensureVisible(btn);
    await AppHarness.settle(t);
    await t.tap(btn);
    await AppHarness.settle(t);
    final dialog = find.byType(AlertDialog);
    expect(
      find.descendant(of: dialog, matching: find.byIcon(LucideIcons.minus)),
      findsNothing,
    );
    expect(
      find.descendant(of: dialog, matching: find.byIcon(LucideIcons.plus)),
      findsNothing,
    );
    expect(
      find.descendant(of: dialog, matching: find.byType(ListWheelScrollView)),
      findsNothing,
    );
    await _fieldType(t, 'timer_focus', '500');
    await _fieldType(t, 'timer_break', '0');
    await t.tap(find.descendant(of: dialog, matching: find.text('저장')));
    await AppHarness.settle(t);
    // 저장한 노드(직접 고친 타이머가 최대·최소 값인 노드)
    expect(
      h.st.tree.nodes.where(
        (n) =>
            n.timer?.focusMin == AppState.focusMinRange.max &&
            n.timer?.breakMin == AppState.breakMinRange.min,
      ),
      hasLength(1),
    );
    await h.dispose();
  });

  testWidgets('루틴 수량 시트: 숫자 입력칸으로 고쳐 저장, 휠·−/+ 없음', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.selectMainTab(.reminder);
    h.n.setReminderBranch(.routine);
    await AppHarness.settle(t);
    final qty = h.st.routines.firstWhere(
      (r) => r.hasQty && r.isActiveOnDay(h.st.todayIndex),
    );
    final open = find.text(
      '${qty.qtyOn(h.st.todayIndex)}/${qty.qtyGoal}${qty.qtyUnit}',
    );
    await t.ensureVisible(open.first);
    await AppHarness.settle(t);
    await t.tap(open.first);
    await AppHarness.settle(t);
    expect(find.text('${qty.title} 수량'), findsOneWidget);
    expect(find.byIcon(LucideIcons.minus), findsNothing);
    expect(find.byType(ListWheelScrollView), findsNothing);
    // 완료를 누르지 않고 바로 저장해도 적은 값이 들어간다
    await t.tap(_field('routine_qty_field'));
    await AppHarness.settle(t);
    await t.enterText(_field('routine_qty_field'), '7');
    await t.tap(find.text('저장').last);
    await AppHarness.settle(t);
    expect(
      h.st.routines.firstWhere((r) => r.id == qty.id).qtyOn(h.st.todayIndex),
      7,
    );
    await h.dispose();
  });

  testWidgets('입력칸은 0~999, 999 넘게 적으면 999, 비우면 원래 값', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.selectMainTab(.reminder);
    h.n.setReminderBranch(.routine);
    await AppHarness.settle(t);
    final qty = h.st.routines.firstWhere(
      (r) => r.hasQty && r.isActiveOnDay(h.st.todayIndex),
    );
    final before = qty.qtyOn(h.st.todayIndex);
    await t.tap(find.text('$before/${qty.qtyGoal}${qty.qtyUnit}').first);
    await AppHarness.settle(t);
    final field = _field('routine_qty_field');
    String text() => t.widget<TextField>(field).controller!.text;
    expect(text(), '$before');
    await _fieldType(t, 'routine_qty_field', '5000');
    expect(text(), '${AppNumberField.maxValue}');
    await _fieldType(t, 'routine_qty_field', '');
    expect(text(), '${AppNumberField.maxValue}');
    await h.dispose();
  });
}
