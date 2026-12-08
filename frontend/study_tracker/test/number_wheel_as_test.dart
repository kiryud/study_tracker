// issues_1208b AS: 숫자 입력을 휠로(−/+ 삭제). 휠은 0~999, 칸마다 최소·최대
// 밖 값은 저장할 때 되돌린다. 영역 관리 타이머 창·루틴 수량 시트.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/ui/widget/common/app_wheel_picker.dart';

import 'helpers/app_harness.dart';

Future<void> _wheelType(WidgetTester t, String key, String text) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await AppHarness.settle(t);
  await t.tap(f);
  await AppHarness.settle(t);
  await t.enterText(find.byKey(AppWheelPicker.editKey), text);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await AppHarness.settle(t);
}

void main() {
  testWidgets('영역 관리 타이머 창: 숫자 휠, −/+ 없음, 범위 밖은 저장 때 최소·최대로', (t) async {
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
    await _wheelType(t, 'timer_focus', '500');
    await _wheelType(t, 'timer_break', '0');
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

  testWidgets('루틴 수량 시트: 숫자 휠로 고쳐 저장, −/+ 없음', (t) async {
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
    await _wheelType(t, 'routine_qty_wheel', '7');
    await t.tap(find.text('저장').last);
    await AppHarness.settle(t);
    expect(
      h.st.routines.firstWhere((r) => r.id == qty.id).qtyOn(h.st.todayIndex),
      7,
    );
    await h.dispose();
  });

  testWidgets('휠은 0~999를 돌고 999 넘게 적으면 999', (t) async {
    final h = await AppHarness.launch(t, size: const Size(390, 844));
    h.n.selectMainTab(.reminder);
    h.n.setReminderBranch(.routine);
    await AppHarness.settle(t);
    final qty = h.st.routines.firstWhere(
      (r) => r.hasQty && r.isActiveOnDay(h.st.todayIndex),
    );
    await t.tap(
      find
          .text('${qty.qtyOn(h.st.todayIndex)}/${qty.qtyGoal}${qty.qtyUnit}')
          .first,
    );
    await AppHarness.settle(t);
    final wheel = find.descendant(
      of: find.byKey(const ValueKey('routine_qty_wheel')),
      matching: find.byType(AppWheelPicker),
    );
    expect(t.widget<AppWheelPicker>(wheel).values.first, 0);
    expect(
      t.widget<AppWheelPicker>(wheel).values.last,
      AppNumberWheel.maxValue,
    );
    expect(t.widget<AppWheelPicker>(wheel).loop, isTrue);
    await _wheelType(t, 'routine_qty_wheel', '5000');
    expect(t.widget<AppWheelPicker>(wheel).value, AppNumberWheel.maxValue);
    await h.dispose();
  });
}
