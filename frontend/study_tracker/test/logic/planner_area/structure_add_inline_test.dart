// 기능: 구조 편집: 그 자리에서 영역·하위 추가
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:390
// 옮기기 전: test/structure_add_o_test.dart
//
// 옮기기 전 머리말:
// issues_1208 O-5: 구조 편집에서 그 자리에 영역·하위 노드 추가(생성 시각 기록)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/app_clock.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(
  WidgetTester t, {
  Size size = const Size(1280, 900),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.navigateTo(mainTab: .planner, plannerSub: .areas);
  await AppHarness.settle(t);
  await t.tap(find.text('구조 편집'));
  await AppHarness.settle(t);
  return h;
}

Future<void> _tapKey(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  // 구조 편집 목록은 보이는 줄만 만든다: 찾을 때까지 내린다
  final list = find
      .descendant(
        of: find.byKey(const ValueKey('tree_list')),
        matching: find.byType(Scrollable),
      )
      .first;
  await t.scrollUntilVisible(f, 120, scrollable: list);
  await t.ensureVisible(f);
  await AppHarness.settle(t);
  await t.tap(f);
  await AppHarness.settle(t);
}

Future<void> _typeName(WidgetTester t, String name) async {
  final f = find.byKey(const ValueKey('tree_add_input'));
  expect(f, findsOneWidget);
  // 열리자마자 바로 적을 수 있다(두 번째 추가에서도)
  expect(
    FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<TextField>()
        ?.key,
    const ValueKey('tree_add_input'),
  );
  await t.enterText(f, name);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await AppHarness.settle(t);
}

void main() {
  testWidgets('영역 추가 → 하위 추가 → 그 아래 하위 추가, 모두 그 자리에서', (t) async {
    final h = await _open(t);
    final before = h.st.nodes.length;
    await _tapKey(t, 'tree_add_area');
    await _typeName(t, '건강');
    final area = h.st.tree.roots.singleWhere((r) => r.name == '건강');
    expect(area.createdAtMs, AppClock.nowMs());
    expect(find.byKey(const ValueKey('tree_add_input')), findsNothing);
    expect(find.byKey(ValueKey('tree_${area.id}')), findsOneWidget);

    await _tapKey(t, 'tree_add_${area.id}');
    // 적는 칸은 그 영역 묶음 안(영역 줄 바로 아래)에 열린다
    expect(
      find.descendant(
        of: find.byKey(ValueKey('tree_${area.id}')),
        matching: find.byKey(const ValueKey('tree_add_input')),
      ),
      findsOneWidget,
    );
    await _typeName(t, '운동');
    final kid = h.st.tree.kidsOf(area.id).single;
    expect(kid.name, '운동');
    expect(kid.createdAtMs, AppClock.nowMs());
    expect(find.byKey(ValueKey('tree_${kid.id}')), findsOneWidget);

    await _tapKey(t, 'tree_add_${kid.id}');
    await _typeName(t, '근력');
    final grand = h.st.tree.kidsOf(kid.id).single;
    expect(grand.name, '근력');
    // 펼쳐져서 바로 보인다
    expect(find.byKey(ValueKey('tree_${grand.id}')), findsOneWidget);
    expect(h.st.nodes.length, before + 3);
    await h.dispose();
  });

  testWidgets('취소하거나 비워 두면 만들지 않는다', (t) async {
    final h = await _open(t);
    final before = h.st.nodes.length;
    final root = h.st.tree.roots.first;
    await _tapKey(t, 'tree_add_${root.id}');
    await t.enterText(find.byKey(const ValueKey('tree_add_input')), '버릴 이름');
    await _tapKey(t, 'tree_add_cancel');
    expect(find.byKey(const ValueKey('tree_add_input')), findsNothing);
    await _tapKey(t, 'tree_add_area');
    await _typeName(t, '   ');
    expect(h.st.nodes.length, before);
    await h.dispose();
  });

  for (final w in const [320.0, 600.0, 840.0]) {
    testWidgets('$w 폭 1.3배: 적는 줄과 + 버튼이 넘치지 않음', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final h = await _open(t, size: Size(w, 800));
      final root = h.st.tree.roots.firstWhere(
        (r) => !r.isExpired && h.st.tree.kidsOf(r.id).any((k) => !k.isExpired),
      );
      final kid = h.st.tree.kidsOf(root.id).firstWhere((k) => !k.isExpired);
      await _tapKey(t, 'tree_add_${kid.id}');
      expect(find.byKey(const ValueKey('tree_add_input')), findsOneWidget);
      expect(t.takeException(), isNull);
      await _tapKey(t, 'tree_add_cancel');
      await _tapKey(t, 'tree_add_area');
      expect(find.byKey(const ValueKey('tree_add_input')), findsOneWidget);
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }
}
