// 기능: ∞ 보기: 노란 점과 스크롤
// 근거: 근거 못 찾음
// 옮기기 전: test/infinite_view_stage_b_test.dart
//
// 옮기기 전 머리말:
// spec/issues_1208.md 단계 B: ∞ 보기 무한 범위·칸 수 버튼·목차 기준점(노란 점)
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';

const _cell = 30.0;
final _dot = find.byKey(const ValueKey('inf_anchor_dot'));

Future<AppHarness> _openInfinite(
  WidgetTester t, {
  Size size = const Size(1280, 900),
  PlannerUnit unit = .week,
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(.infinite);
  h.n.setInfiniteUnit(unit);
  await AppHarness.settle(t);
  return h;
}

double _dotY(WidgetTester t) => t.getCenter(_dot).dy;

Finder _dayCell(int day) => find.byKey(ValueKey('inf_day_$day'));

/// 오늘 칸에서 본문을 [dy]만큼 끌고(손 떼면 스냅) 가라앉힌다
Future<void> _scrollBody(WidgetTester t, int fromDay, double dy) async {
  await t.dragFrom(t.getCenter(_dayCell(fromDay)), Offset(0, dy));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('노란 점: 꾹 눌러 두 칸 내리면 저장값 2, 점도 두 칸 아래', (t) async {
    final h = await _openInfinite(t);
    expect(h.st.infiniteAnchorLine, 0);
    final y0 = _dotY(t);
    final g = await t.startGesture(t.getCenter(_dot));
    await t.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await g.moveBy(const Offset(0, 2 * _cell));
    await t.pump();
    await g.up();
    await AppHarness.settle(t);
    expect(h.st.infiniteAnchorLine, 2);
    expect(_dotY(t), closeTo(y0 + 2 * _cell, 0.5));
    await h.dispose();
  });

  // H-1: 점 위에서 시작한 제스처는 스크롤보다 우선한다(기다리지 않고 바로 끔)
  for (final kind in const [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('노란 점: 스크롤 영역 위에서 바로 끌어도 점만 움직임(${kind.name})', (t) async {
      final h = await _openInfinite(t);
      final today = h.st.todayIndex;
      final rowY0 = t.getTopLeft(_dayCell(today)).dy;
      final y0 = _dotY(t);
      final g = await t.startGesture(t.getCenter(_dot), kind: kind);
      for (var i = 0; i < 6; i++) {
        await g.moveBy(const Offset(0, 0.5 * _cell));
        await t.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await AppHarness.settle(t);
      expect(h.st.infiniteAnchorLine, 3);
      expect(_dotY(t), closeTo(y0 + 3 * _cell, 0.5));
      expect(
        t.getTopLeft(_dayCell(today)).dy,
        closeTo(rowY0, 0.5),
        reason: '본문은 스크롤되지 않음',
      );
      // 다시 위로 끌어 올리기
      final g2 = await t.startGesture(t.getCenter(_dot), kind: kind);
      await g2.moveBy(const Offset(0, -2 * _cell));
      await t.pump();
      await g2.up();
      await AppHarness.settle(t);
      expect(h.st.infiniteAnchorLine, 1);
      await h.dispose();
    });
  }

  testWidgets('노란 점은 스크롤해도 같은 자리, 스크롤은 격자선에 맞춰 멈춘다', (t) async {
    final h = await _openInfinite(t);
    h.n.setInfiniteAnchorLine(3);
    await AppHarness.settle(t);
    final today = h.st.todayIndex;
    final y0 = _dotY(t);
    // 점만 옮기면 내용은 그대로: 오늘 줄은 처음 자리(점 세 칸 위)
    expect(t.getTopLeft(_dayCell(today)).dy, closeTo(y0 - 3 * _cell, 1.0));

    // 어중간한 거리(4.4칸)만큼 끌어도 격자선에 맞춰 멈춘다
    await _scrollBody(t, today, -4.4 * _cell);
    expect(_dotY(t), closeTo(y0, 0.5));
    final shown = find.byWidgetPredicate((w) {
      final k = w.key;
      return k is ValueKey<String> && k.value.startsWith('inf_day_');
    });
    expect(shown, findsWidgets);
    final off = (t.getTopLeft(shown.first).dy - y0) / _cell;
    expect((off - off.round()).abs(), lessThan(0.02), reason: '격자선에 스냅');
    await h.dispose();
  });
}
