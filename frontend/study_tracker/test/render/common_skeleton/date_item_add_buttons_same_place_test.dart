// 기능: 템플릿 탭: 세 구역의 추가 버튼은 같은 위젯·왼쪽 끝·높이
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:534, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:536, spec/decisions.md:96, spec/decisions.md:98, spec/decisions.md:99
// 옮기기 전: test/calendar_marks_l4_test.dart
//
// 옮기기 전 머리말:
// issues_1208 L-4 → issues_1208b AT-2: 템플릿 탭에서 날짜 항목·D-day를 넣고
// 고치고 지운다. 플래너 디자인 설정에는 더 없다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/pages/planner/calendar_marks_editor.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(
  WidgetTester t, {
  Size size = const Size(1280, 900),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.templates);
  await AppHarness.settle(t);
  return h;
}

void main() {
  // 같은 기능(추가)은 세 구역 모두 같은 모양·같은 자리
  for (final size in const [Size(320, 640), Size(840, 900), Size(1280, 900)]) {
    testWidgets('세 구역의 추가 버튼은 같은 위젯·왼쪽 끝·높이 (${size.width})', (t) async {
      final h = await _open(t, size: size);
      expect(find.byType(FloatingActionButton), findsNothing);
      final rects = <Rect>[];
      for (final key in ['tpl_add', 'item_add', 'dday_add']) {
        final f = find.byKey(ValueKey(key));
        await t.scrollUntilVisible(
          f,
          200,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('templates_list')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await AppHarness.settle(t);
        expect(t.widget(f), isA<CalendarMarkAddButton>());
        rects.add(
          t.getRect(find.descendant(of: f, matching: find.byType(TextButton))),
        );
      }
      for (final r in rects.skip(1)) {
        expect(r.left, closeTo(rects.first.left, 0.5));
        expect(r.height, closeTo(rects.first.height, 0.5));
      }
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }
}
