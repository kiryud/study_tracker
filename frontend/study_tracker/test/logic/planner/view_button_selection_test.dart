// 기능: 플래너 툴바: 보기 버튼과 보기 메뉴의 고르기 표시
// 근거: spec/decisions.md:40
// 옮기기 전: test/selection_style_ak_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AK: 플래너 툴바의 단위 전환·보기 버튼·보기 메뉴 선택 표시는
// 프라임 바탕 + 흰 글자 하나(체크 아이콘·꺾쇠 없음).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:study_tracker/app/theme/app_theme.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(WidgetTester t, Size size) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  await AppHarness.settle(t);
  return h;
}

Color? _textColor(WidgetTester t, Finder scope, String text) => t
    .widget<Text>(find.descendant(of: scope, matching: find.text(text)).first)
    .style
    ?.color;

void main() {
  testWidgets('보기 버튼은 프라임 바탕 + 흰 글자, 꺾쇠 없음; 메뉴는 고른 항목만 프라임', (t) async {
    final h = await _open(t, const Size(390, 844));
    final c = AppColors.light;
    final btn = find.byKey(const ValueKey('planner_view_button'));
    final box = t.widget<Container>(
      find.descendant(of: btn, matching: find.byType(Container)).first,
    );
    expect((box.decoration! as BoxDecoration).color, c.pri);
    expect(
      t
          .widget<Text>(find.byKey(const ValueKey('planner_view_label')))
          .style
          ?.color,
      c.onPri,
    );
    // 글자만큼만(툴바 폭으로 늘어나지 않음)
    expect(
      t.getSize(btn).width,
      lessThan(t.getSize(find.byKey(const ValueKey('planner_units'))).width),
    );
    for (final icon in [LucideIcons.chevronDown, LucideIcons.chevronUp]) {
      expect(
        find.descendant(of: btn, matching: find.byIcon(icon)),
        findsNothing,
      );
    }
    await t.tap(btn);
    await AppHarness.settle(t);
    expect(find.byIcon(LucideIcons.check), findsNothing);
    final view = h.st.plannerView;
    for (final v in ['infinite', 'calendar', 'gantt']) {
      final item = find.byKey(ValueKey('planner_view_$v'));
      expect(item, findsOneWidget);
      final style = t.widget<MenuItemButton>(item).style!;
      final bg = style.backgroundColor?.resolve({});
      final selected = view.key == v;
      expect(bg, selected ? c.pri : isNot(c.pri));
      final label = t.widget<Text>(
        find.descendant(of: item, matching: find.byType(Text)),
      );
      expect(label.style?.color, selected ? c.onPri : c.ink);
      // 고른 것만 굵게 하지 않는다
      expect(label.style?.fontWeight, FontWeight.w600);
      if (selected) {
        expect(
          style.overlayColor?.resolve({WidgetState.hovered}),
          Colors.transparent,
        );
      }
    }
    // 고르면 버튼 글자가 바뀌고 메뉴가 닫힌다
    await t.tap(find.byKey(const ValueKey('planner_view_gantt')));
    await AppHarness.settle(t);
    expect(h.st.plannerView.key, 'gantt');
    expect(_textColor(t, btn, '간트'), c.onPri);
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
