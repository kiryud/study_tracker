// 기능: ∞ 보기: 선택 테두리
// 근거: 근거 못 찾음
// 옮기기 전: test/selection_ring_test.dart
//
// 옮기기 전 머리말:
// ∞ 보기 선택 테두리 검사 (rework_plan 2장): 범위 안쪽 칸 경계에는 선이 없고
// 바깥 경계와 오목 모서리에만 선이 있는지. 골든 대신 칸마다 들고 있는
// "그릴 변·메울 모서리" 값과 칸 위치로 검사한다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
