// 기능: 플래너 툴바: 단위 전환·보기 버튼 선택 표시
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
  for (final size in [const Size(390, 844), const Size(1280, 900)]) {
    testWidgets('${size.width}: 단위 전환 고른 칸만 프라임 바탕 + 흰 글자', (t) async {
      final h = await _open(t, size);
      final c = AppColors.light;
      for (final u in ['year', 'month', 'week', 'day']) {
        final cell = find.descendant(
          of: find.byKey(ValueKey('planner_unit_$u')),
          matching: find.byType(Container),
        );
        final box = t.widget<Container>(cell.first);
        final label = t.widget<Text>(
          find.descendant(
            of: find.byKey(ValueKey('planner_unit_$u')),
            matching: find.byType(Text),
          ),
        );
        final selected = box.color == c.pri;
        if (selected) {
          expect(label.style?.color, c.onPri);
        } else {
          expect(box.color, isNull);
          expect(label.style?.color, c.mute);
        }
      }
      // 고른 칸은 꼭 하나
      final selectedCount = ['year', 'month', 'week', 'day'].where((u) {
        final box = t.widget<Container>(
          find
              .descendant(
                of: find.byKey(ValueKey('planner_unit_$u')),
                matching: find.byType(Container),
              )
              .first,
        );
        return box.color == c.pri;
      }).length;
      expect(selectedCount, 1);
      // 다른 단위를 누르면 그 칸이 프라임
      await t.tap(find.byKey(const ValueKey('planner_unit_month')));
      await AppHarness.settle(t);
      expect(
        t
            .widget<Container>(
              find
                  .descendant(
                    of: find.byKey(const ValueKey('planner_unit_month')),
                    matching: find.byType(Container),
                  )
                  .first,
            )
            .color,
        c.pri,
      );
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }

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
