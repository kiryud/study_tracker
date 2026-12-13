// 기능: ∞ 보기: 노란 점 끌기·자리
// 근거: spec/decisions.md:86, spec/decisions.md:89, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:477
// 옮기기 전: test/infinite_ba_test.dart
//
// 옮기기 전 머리말:
// issues_1208b BA: ∞ 보기 1·3·7 버튼은 접힘·열마다 칸 수를 모두 지우고 같은
// 칸 수로, 노란 점은 첫 줄까지 끌고 다시 끌 수 있고 위치는 왼쪽 고정 영역의
// 오른쪽 세로선 위, 접힌 노드는 1칸 열 하나(이름 칸 + 접기 버튼, 빈 칸 없음).
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';

const _cell = 30.0;
final _dot = find.byKey(const ValueKey('inf_anchor_dot'));

Future<AppHarness> _open(WidgetTester t, {PlannerUnit unit = .week}) async {
  final h = await AppHarness.launch(t, size: const Size(1280, 900));
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(.infinite);
  h.n.setInfiniteUnit(unit);
  await AppHarness.settle(t);
  return h;
}

Future<void> _dragDot(WidgetTester t, double dy) async {
  final g = await t.startGesture(
    t.getCenter(_dot),
    kind: PointerDeviceKind.mouse,
  );
  for (var i = 0; i < 10; i++) {
    await g.moveBy(Offset(0, dy / 10));
    await t.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await AppHarness.settle(t);
}

void main() {
  group('BA-2 노란 점', () {
    testWidgets('머리 위까지 끌어 첫 줄(0)에 놓은 뒤에도 다시 끌 수 있다(마우스)', (t) async {
      final h = await _open(t);
      await _dragDot(t, 7 * _cell);
      expect(h.st.infiniteAnchorLine, 7);
      // 머리 위까지 끌어 올린다(점은 0번 줄에서 멈춤, 마우스는 머리 위)
      await _dragDot(t, -8 * _cell);
      expect(h.st.infiniteAnchorLine, 0);
      // 머리 버튼 위에 머문 마우스의 툴팁이 떠도 점을 덮지 않는다
      await t.pump(const Duration(seconds: 2));
      await _dragDot(t, 4 * _cell);
      expect(h.st.infiniteAnchorLine, 4, reason: '다시 끌림');
      await _dragDot(t, -4 * _cell);
      expect(h.st.infiniteAnchorLine, 0);
      await _dragDot(t, 1 * _cell);
      expect(h.st.infiniteAnchorLine, 1);
      expect(t.takeException(), isNull);
      await h.dispose();
    });

    testWidgets('머리 툴팁은 위로 떠 본문을 덮지 않는다', (t) async {
      final h = await _open(t);
      final fold = find.byTooltip('하위 접기').first;
      final g = await t.createGesture(kind: PointerDeviceKind.mouse);
      await g.addPointer(location: t.getCenter(fold));
      await t.pump();
      await g.moveTo(t.getCenter(fold) + const Offset(0, 1));
      await t.pump(const Duration(seconds: 2));
      final tip = find.text('하위 접기');
      expect(tip, findsOneWidget);
      final body = t.getRect(find.byKey(const ValueKey('inf_class_header')));
      expect(
        t.getRect(tip).bottom,
        lessThanOrEqualTo(body.bottom),
        reason: '툴팁은 머리 아래(본문)로 내려오지 않음',
      );
      await g.removePointer();
      await h.dispose();
    });
  });

  for (final unit in [PlannerUnit.week, PlannerUnit.month]) {
    testWidgets('BA-3 ${unit.name}: 노란 점 중심은 특이사항 열 오른쪽 세로선 위', (t) async {
      final h = await _open(t, unit: unit);
      for (final line in [0, 3]) {
        h.n.setInfiniteAnchorLine(line);
        await AppHarness.settle(t);
        final special = t.getRect(
          find.byKey(const ValueKey('inf_special_head')),
        );
        final header = t.getRect(
          find.byKey(const ValueKey('inf_class_header')),
        );
        final c = t.getCenter(_dot);
        // 특이사항 칸의 오른쪽 격자선(1px) 가운데
        expect(c.dx, closeTo(special.right - 0.5, 0.01));
        // 머리 아래 끝(첫 줄 위 선)에서 [line]칸 아래 가로 격자선
        expect(c.dy, closeTo(header.bottom + line * _cell, 0.5));
      }
      await h.dispose();
    });
  }
}
