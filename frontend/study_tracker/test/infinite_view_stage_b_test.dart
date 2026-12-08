// spec/issues_1208.md 단계 B: ∞ 보기 무한 범위·칸 수 버튼·목차 기준점(노란 점)
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';

import 'helpers/app_harness.dart';

const _cell = 30.0;
final _dot = find.byKey(const ValueKey('inf_anchor_dot'));

Future<AppHarness> _openInfinite(
  WidgetTester t, {
  Size size = const Size(1280, 900),
  InfiniteRowUnit unit = .week,
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.calendar);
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
  testWidgets('큰 화면에서도 오른쪽 상세 영역이 없다(B-4)', (t) async {
    final h = await _openInfinite(t);
    if (h.st.bars.isNotEmpty) {
      h.n.selectPlanBar(h.st.bars.first.id);
      await AppHarness.settle(t);
    }
    expect(find.text('선택한 항목'), findsNothing);
    await h.dispose();
  });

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

  testWidgets('끝없이 내려가도 오늘 버튼으로 돌아온다(범위 무한)', (t) async {
    final h = await _openInfinite(t);
    final today = h.st.todayIndex;
    // 창 크기(4000줄)보다 멀리: 여러 번 크게 끌어 창을 옮기게 한다
    for (var i = 0; i < 6; i++) {
      final any = find.byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey<String> && k.value.startsWith('inf_day_');
      });
      await t.dragFrom(t.getCenter(any.first), const Offset(0, -600));
      await t.pumpAndSettle();
    }
    expect(_dayCell(today), findsNothing);
    h.n.jumpToToday();
    await AppHarness.settle(t);
    expect(_dayCell(today), findsOneWidget);
    expect(t.getTopLeft(_dayCell(today)).dy, closeTo(_dotY(t), 1.0));
    await h.dispose();
  });

  testWidgets('좌측 상단 칸 수 버튼은 연 단위에서도 1·3·7을 돈다', (t) async {
    final h = await _openInfinite(t, unit: .year);
    final btn = find.byKey(const ValueKey('inf_lane_cells'));
    expect(h.st.infiniteLaneCells, 3);
    await t.tap(btn);
    await AppHarness.settle(t);
    expect(h.st.infiniteLaneCells, 7);
    await t.tap(btn);
    await AppHarness.settle(t);
    expect(h.st.infiniteLaneCells, 1);
    await t.tap(btn);
    await AppHarness.settle(t);
    expect(h.st.infiniteLaneCells, 3);
    await h.dispose();
  });

  // H-5: 좌측 상단 버튼으로 전체를 바꾼 뒤에도 열마다 칸 수를 바꿀 수 있다
  for (final unit in InfiniteRowUnit.values) {
    testWidgets('${unit.name} 단위: 전체 1칸 뒤 열 하나를 3·7로', (t) async {
      final h = await _openInfinite(t, unit: unit);
      expect(h.st.infiniteLaneCells, 3, reason: '기본 3칸');
      final btn = find.byKey(const ValueKey('inf_lane_cells'));
      await t.tap(btn); // 7
      await AppHarness.settle(t);
      await t.tap(btn); // 1
      await AppHarness.settle(t);
      expect(h.st.infiniteLaneCells, 1);
      final lane = h.st.lanes.first.id;
      final dot = find.byKey(ValueKey('inf_leaf_dot_$lane'));
      expect(dot, findsNothing, reason: '1칸 폭은 고르기 전에는 이름만');
      h.n.tapInfiniteHeaderCell('L:$lane');
      await AppHarness.settle(t);
      await t.tap(dot);
      await AppHarness.settle(t);
      expect(h.st.laneCellsOf(lane), 3);
      expect(h.st.laneCellsOf(h.st.lanes.last.id), 1, reason: '다른 열은 그대로');
      await t.tap(dot);
      await AppHarness.settle(t);
      expect(h.st.laneCellsOf(lane), 7);
      expect(t.takeException(), isNull);
      await h.dispose();
    });
  }

  testWidgets('연 단위: 왼쪽 연도 줄과 본문 오늘 선이 같은 줄에 있다', (t) async {
    final h = await _openInfinite(t, unit: .year);
    final year = StudyDateUtils.dateFromDayIndex(h.st.todayIndex).year;
    final rowMid = t.getCenter(find.text('$year년')).dy;
    // 오늘 가로선의 '오늘' 꼬리표(선 위 9px)가 연도 줄 안에 있어야 한다
    final todayTags = find
        .text('오늘')
        .evaluate()
        .map((e) => t.getRect(find.byWidget(e.widget).first));
    expect(
      todayTags.any((r) => (r.center.dy - rowMid).abs() < _cell),
      isTrue,
      reason: '연도 줄 $rowMid · 오늘 표시 ${todayTags.map((r) => r.center.dy)}',
    );
    await h.dispose();
  });

  for (final size in const [
    Size(360, 780), // compact
    Size(700, 1000), // medium
    Size(1280, 800), // expanded
    Size(844, 390), // 폰 가로(heightCompact)
  ]) {
    for (final unit in InfiniteRowUnit.values) {
      testWidgets(
        '${size.width.toInt()}×${size.height.toInt()} ${unit.label} 단위: 레이아웃 오류 없음',
        (t) async {
          final h = await _openInfinite(t, size: size, unit: unit);
          expect(_dot, findsOneWidget);
          expect(t.takeException(), isNull);
          await h.dispose();
        },
      );
    }
  }
}
