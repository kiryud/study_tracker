// 기능: ∞ 보기 머리: 툴팁은 위로 떠 본문을 덮지 않는다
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

Future<AppHarness> _open(WidgetTester t, {PlannerUnit unit = .week}) async {
  final h = await AppHarness.launch(t, size: const Size(1280, 900));
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(.infinite);
  h.n.setInfiniteUnit(unit);
  await AppHarness.settle(t);
  return h;
}

void main() {
  group('BA-2 노란 점', () {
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
}
