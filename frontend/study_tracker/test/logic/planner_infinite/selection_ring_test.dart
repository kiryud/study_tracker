// 기능: ∞ 보기: 선택 테두리
// 근거: 근거 못 찾음
// 옮기기 전: test/selection_ring_test.dart
//
// 옮기기 전 머리말:
// ∞ 보기 선택 테두리 검사 (rework_plan 2장): 범위 안쪽 칸 경계에는 선이 없고
// 바깥 경계와 오목 모서리에만 선이 있는지. 골든 대신 칸마다 들고 있는
// "그릴 변·메울 모서리" 값과 칸 위치로 검사한다.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/ui/pages/planner/views/selection_ring.dart';

const _c = Color(0xFF123456);

/// 주 단위 펼친 달력(7칸) 이웃 — 화면 코드와 같은 규칙
RingNeighbors _week7(int i) {
  final d = i % 7;
  DaySpan d1(int x) => (x, x);
  return {
    RingSide.l: d > 0 ? d1(i - 1) : null,
    RingSide.r: d < 6 ? d1(i + 1) : null,
    RingSide.t: d1(i - 7),
    RingSide.b: d1(i + 7),
    RingSide.tl: d > 0 ? d1(i - 8) : null,
    RingSide.tr: d < 6 ? d1(i - 6) : null,
    RingSide.bl: d > 0 ? d1(i + 6) : null,
    RingSide.br: d < 6 ? d1(i + 8) : null,
  };
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// 화면의 달력 칸들: 왼쪽 위 좌표 → (칸 크기, 영역 링, 줄 링)
Map<Offset, (Size, RingCell?, RingCell?)> _cells(WidgetTester t) {
  final out = <Offset, (Size, RingCell?, RingCell?)>{};
  for (final e in find.byType(SelectionRingPaint).evaluate()) {
    final w = e.widget as SelectionRingPaint;
    final box = e.renderObject! as RenderBox;
    if (!box.hasSize) continue;
    final tl = box.localToGlobal(Offset.zero);
    out[Offset(tl.dx.roundToDouble(), tl.dy.roundToDouble())] = (
      box.size,
      w.area,
      w.lane,
    );
  }
  return out;
}

/// 화면 칸들에서 한 링(영역 또는 줄)의 변·모서리가 범위 모양과 맞는지 본다.
/// 반환: (검사한 칸 수, 그려진 변 수, 메운 모서리 수)
(int, int, int) _checkRing(
  WidgetTester t,
  RingCell? Function((Size, RingCell?, RingCell?)) pick,
) {
  final cells = _cells(t);
  RingCell? at(Offset o) {
    final c = cells[o];
    return c == null ? null : pick(c);
  }

  bool has(Offset o) => cells.containsKey(o);
  var checked = 0, edges = 0, corners = 0;
  for (final MapEntry(key: o, value: v) in cells.entries) {
    final ring = pick(v);
    if (ring == null) continue;
    checked++;
    final w = v.$1.width, h = v.$1.height;
    final side = {
      RingSide.l: Offset(o.dx - w, o.dy),
      RingSide.r: Offset(o.dx + w, o.dy),
      RingSide.t: Offset(o.dx, o.dy - h),
      RingSide.b: Offset(o.dx, o.dy + h),
    };
    for (final MapEntry(key: k, value: n) in side.entries) {
      final drawn = ring.edges.contains(k);
      if (drawn) edges++;
      if (!has(n)) {
        // 좌우로 칸이 없으면(달력 끝) 바깥 경계라 선이 있어야 한다.
        // 위아래는 화면 밖 줄이 아직 안 그려졌을 수 있어 판정하지 않는다.
        if (k == RingSide.l || k == RingSide.r) {
          expect(drawn, isTrue, reason: '$o $k: 옆 칸 없음 → 바깥 경계');
        }
        continue;
      }
      final inside = at(n) != null;
      expect(
        drawn,
        !inside,
        reason: '$o $k: 이웃이 ${inside ? '범위 안 → 선 없음' : '범위 밖 → 선 있음'}',
      );
    }
    for (final k in ring.corners) {
      corners++;
      final left = k == RingSide.tl || k == RingSide.bl;
      final top = k == RingSide.tl || k == RingSide.tr;
      final sideX = Offset(o.dx + (left ? -w : w), o.dy);
      final sideY = Offset(o.dx, o.dy + (top ? -h : h));
      final diag = Offset(sideX.dx, sideY.dy);
      expect(at(sideX), isNotNull, reason: '$o $k: 옆 이웃은 범위 안');
      expect(at(sideY), isNotNull, reason: '$o $k: 위아래 이웃은 범위 안');
      expect(has(diag) && at(diag) == null, isTrue, reason: '$o $k: 대각선은 밖');
    }
  }
  return (checked, edges, corners);
}

void main() {
  group('판정(목업 paint의 out·cav)', () {
    // 10(수)~24(목): 주 경계에 안 맞아 오목 모서리가 생기는 범위
    //  주1: . . . 10 11 12 13
    //  주2: 14 15 16 17 18 19 20
    //  주3: 21 22 23 24 . . .
    const range = (s: 10, e: 24, color: _c);
    RingCell? cell(int i) => ringCellFor(range, (i, i), _week7(i));

    test('범위 밖 칸은 테두리 없음', () {
      expect(cell(9), isNull);
      expect(cell(25), isNull);
    });

    test('이웃이 범위 밖인 변만 그림', () {
      expect(cell(10)!.edges, {RingSide.l, RingSide.t});
      expect(cell(13)!.edges, {RingSide.r, RingSide.t});
      expect(cell(14)!.edges, {RingSide.l, RingSide.t});
      expect(cell(17)!.edges, isEmpty, reason: '사방이 범위 안');
      expect(cell(20)!.edges, {RingSide.r, RingSide.b});
      expect(cell(24)!.edges, {RingSide.r, RingSide.b});
    });

    test('범위 안쪽 칸끼리의 경계에는 선이 없음', () {
      for (var i = 10; i <= 24; i++) {
        final c = cell(i)!;
        final d = i % 7;
        if (d > 0 && i - 1 >= 10) expect(c.edges, isNot(contains(RingSide.l)));
        if (d < 6 && i + 1 <= 24) expect(c.edges, isNot(contains(RingSide.r)));
        if (i - 7 >= 10) expect(c.edges, isNot(contains(RingSide.t)));
        if (i + 7 <= 24) expect(c.edges, isNot(contains(RingSide.b)));
      }
    });

    test('오목 모서리만 메움(양옆 안, 대각선 밖)', () {
      // 17: 왼쪽 16·위 10 안, 왼쪽 위 9 밖 / 오른쪽 18·아래 24 안, 오른쪽 아래 25 밖
      expect(cell(17)!.corners, {RingSide.tl, RingSide.br});
      final all = <int, Set<RingSide>>{
        for (var i = 10; i <= 24; i++)
          if (cell(i)!.corners.isNotEmpty) i: cell(i)!.corners,
      };
      expect(all, {
        17: {RingSide.tl, RingSide.br},
      });
    });

    test('주 접힘(월·일 두 칸): 서로가 좌우 이웃, 대각선 없어 모서리 메움 없음', () {
      RingNeighbors folded(int i) {
        final d = i % 7;
        DaySpan d1(int x) => (x, x);
        return {
          RingSide.l: d == 6 ? d1(i - 6) : null,
          RingSide.r: d == 0 ? d1(i + 6) : null,
          RingSide.t: d1(i - 7),
          RingSide.b: d1(i + 7),
        };
      }

      const r = (s: 7, e: 20, color: _c); // 주2·주3 전체
      final mon = ringCellFor(r, (7, 7), folded(7))!;
      final sun = ringCellFor(r, (13, 13), folded(13))!;
      expect(mon.edges, {RingSide.l, RingSide.t});
      expect(sun.edges, {RingSide.r, RingSide.t});
      expect(mon.corners, isEmpty);
      expect(sun.corners, isEmpty);
    });

    test('월·연 줄: 하루가 아닌 기간 칸도 겹치면 범위 안', () {
      const r = (s: 40, e: 70, color: _c);
      final c = ringCellFor(
        r,
        (31, 59),
        {RingSide.t: (0, 30), RingSide.b: (60, 90)},
      )!;
      expect(c.edges, {RingSide.l, RingSide.r, RingSide.t});
    });
  });

  group('화면', () {
    Future<(AppStateNotifier, AppState Function())> launch(
      WidgetTester t,
    ) async {
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = const Size(1280, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      appRouter.go(AppPage.home.path);
      await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
      await _settle(t);
      final container = ProviderScope.containerOf(
        t.element(find.byType(StudyTrackerApp)),
      );
      final n = container.read(appStateProvider.notifier);
      n.selectMainTab(.planner);
      n.setPlannerSubTab(.planner);
      n.setCalendarViewMode(.infinite);
      n.setInfiniteUnit(.week);
      await _settle(t);
      if (!container.read(appStateProvider).infiniteCalExpanded) {
        n.toggleInfiniteCalendarFold();
        await _settle(t);
      }
      return (n, () => container.read(appStateProvider));
    }

    testWidgets('영역 머리를 고르면 범위 바깥 테두리 하나(칸마다 네모 아님)', (t) async {
      final (n, st) = await launch(t);
      final area = st().lanes.first.area;
      n.tapInfiniteHeaderCell('A:$area');
      await _settle(t);

      final (checked, edges, _) = _checkRing(t, (v) => v.$2);
      expect(checked, greaterThan(7), reason: '화면에 범위 칸이 여럿');
      // 칸마다 네모였다면 변이 칸 수 × 4. 바깥 테두리 하나면 훨씬 적다.
      expect(edges, lessThan(checked * 2));
      expect(
        _cells(t).values.where((v) => v.$3 != null),
        isEmpty,
        reason: '영역만 고르면 줄 테두리 없음',
      );

      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('계획 막대를 고르면 영역·줄 테두리 둘 다 바깥만', (t) async {
      final (n, st) = await launch(t);
      final today = st().todayIndex;
      final bar = st().bars.firstWhere(
        (b) => b.startDay <= today && b.endDay >= today,
      );
      n.selectPlanBar(bar.id);
      await _settle(t);

      final (aChecked, _, _) = _checkRing(t, (v) => v.$2);
      final (lChecked, _, _) = _checkRing(t, (v) => v.$3);
      expect(aChecked, greaterThan(0));
      expect(lChecked, greaterThan(0));

      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });

    List<Rect> paintRects(RingCell? area, RingCell? lane) {
      final rec = _RecordingCanvas();
      SelectionRingPainter(
        area: area,
        lane: lane,
      ).paint(rec, const Size(30, 30));
      return rec.rects;
    }

    test('그리는 위치: 영역은 칸 바깥 격자선, 줄은 영역 선 바로 안에 붙음(틈 없음)', () {
      const area = RingCell(
        color: _c,
        edges: {RingSide.l, RingSide.t},
        corners: {RingSide.br},
      );
      const lane = RingCell(
        color: _c,
        edges: {RingSide.t},
        corners: {RingSide.tl},
      );
      expect(paintRects(area, lane), [
        const Rect.fromLTRB(-1, -1, 30, 1.5), // 영역 위 변(격자선 포함)
        const Rect.fromLTRB(-1, -1, 1.5, 30), // 영역 왼 변
        const Rect.fromLTWH(28.5, 28.5, 2.5, 2.5), // 영역 오른쪽 아래 오목 메움
        const Rect.fromLTRB(0, 1.5, 30, 3), // 줄 위 변: 영역 선(~1.5) 바로 아래
        const Rect.fromLTWH(1.5, -1, 1.5, 4), // 줄 왼쪽 위 오목 메움 ①(세로)
        const Rect.fromLTWH(-1, 1.5, 4, 1.5), // 줄 왼쪽 위 오목 메움 ②(가로)
      ]);
    });

    test('영역 선이 없는 변: 줄 선이 칸 가장자리(0)에 붙음', () {
      const lane = RingCell(
        color: _c,
        edges: {RingSide.r, RingSide.b},
        corners: {RingSide.tl},
      );
      expect(paintRects(null, lane), [
        const Rect.fromLTRB(0, 28.5, 30, 30), // 줄 아래 변
        const Rect.fromLTRB(28.5, 0, 30, 30), // 줄 오른 변
        const Rect.fromLTWH(0, -1, 1.5, 2.5), // 오목 메움 ①
        const Rect.fromLTWH(-1, 0, 2.5, 1.5), // 오목 메움 ②
      ]);
    });

    test('영역 선과 줄 선 사이 틈 없음: 영역 안쪽 끝 = 줄 바깥 끝', () {
      for (final side in [RingSide.l, RingSide.r, RingSide.t, RingSide.b]) {
        final area = RingCell(color: _c, edges: {side}, corners: const {});
        final lane = RingCell(color: _c, edges: {side}, corners: const {});
        final rects = paintRects(area, lane);
        final a = rects.first, l = rects.last;
        switch (side) {
          case RingSide.l:
            expect(l.left, a.right, reason: '왼');
          case RingSide.r:
            expect(l.right, a.left, reason: '오른');
          case RingSide.t:
            expect(l.top, a.bottom, reason: '위');
          case RingSide.b:
            expect(l.bottom, a.top, reason: '아래');
          default:
        }
      }
    });
  });
}

class _RecordingCanvas implements Canvas {
  final rects = <Rect>[];

  @override
  void drawRect(Rect rect, Paint paint) => rects.add(rect);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
