// 기능: 플래너 툴바: 단위 전환 고른 칸만 프라임 바탕 + 흰 글자
// 근거: spec/decisions.md:40
// 옮기기 전: test/selection_style_ak_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AK: 플래너 툴바의 단위 전환·보기 버튼·보기 메뉴 선택 표시는
// 프라임 바탕 + 흰 글자 하나(체크 아이콘·꺾쇠 없음).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/theme/app_theme.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(WidgetTester t, Size size) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  await AppHarness.settle(t);
  return h;
}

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
}
