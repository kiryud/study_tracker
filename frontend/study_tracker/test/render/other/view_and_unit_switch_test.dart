// 기능: 플래너: 보기 전환, 단위 전환
// 근거: 근거 못 찾음
// 옮기기 전: test/planner_view_p_test.dart
//
// 옮기기 전 머리말:
// issues_1208 P: 플래너 보기 구조 — 하위 탭 이름 '플래너', [보기] 버튼(∞ /
// 캘린더 / 간트)과 따로인 [연 월 주 일] 단위 전환, 보기마다 단위 기억(저장),
// ∞ 좌측 상단은 1·3·7만, 간트 가로 축척
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/ui/pages/planner/views/infinite_calendar_view.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(
  WidgetTester t, {
  Size size = const Size(390, 844),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.navigateTo(mainTab: .planner, plannerSub: .planner);
  await AppHarness.settle(t);
  return h;
}

void main() {
  testWidgets('하위 탭 이름은 플래너(캘린더 아님), 화면 제목도 플래너', (t) async {
    final h = await _open(t);
    expect(PlannerSubTab.planner.label, '플래너');
    expect(find.text('캘린더'), findsNothing, reason: '보기 버튼은 ∞, 하위 탭은 플래너');
    expect(find.text('플래너'), findsWidgets);
    await h.dispose();
  });

  testWidgets('∞ 좌측 상단 맨 위 행에는 1·3·7 버튼만(연·월·주·일 없음)', (t) async {
    final h = await _open(t);
    final top = t.getRect(find.byKey(const ValueKey('inf_lane_cells')));
    for (final u in PlannerUnit.values) {
      // 맨 위 행(1·3·7 버튼과 같은 줄)에는 단위 글자가 없다. 아래 줄 요일
      // 머리 '월'은 다른 행.
      final inTopRow = find
          .descendant(
            of: find.byType(InfiniteCalendarView),
            matching: find.text(u.label),
          )
          .evaluate()
          .where((e) {
            final r = t.getRect(find.byWidget(e.widget));
            return r.center.dy >= top.top && r.center.dy <= top.bottom;
          });
      expect(inTopRow, isEmpty, reason: u.label);
      // 단위 전환은 툴바에
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('planner_toolbar')),
          matching: find.byKey(ValueKey('planner_unit_${u.key}')),
        ),
        findsOneWidget,
      );
    }
    expect(find.byKey(const ValueKey('inf_lane_cells')), findsOneWidget);
    await h.dispose();
  });
}
