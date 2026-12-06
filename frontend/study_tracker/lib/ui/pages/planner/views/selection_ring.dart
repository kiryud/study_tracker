import 'package:flutter/widgets.dart';

/// ∞ 보기 왼쪽 달력의 선택 범위 테두리.
///
/// 목업(2026-12-03) Gantt의 `paint(r, nb)`를 옮긴 것. 칸마다 이웃 칸이 범위
/// 밖일 때만 그 변을 그려 범위 전체에 바깥 테두리 하나만 남기고, 오목한
/// 모서리(양옆 이웃은 범위 안인데 대각선 이웃이 밖)는 작은 사각형으로 메워
/// 선이 끊기지 않게 한다.
///
/// - 영역(바깥 링): 칸 바깥 격자선 위 굵은 선(목업의 2.5px 모서리 메움과 맞물림)
/// - 줄(안쪽 링): 칸 안쪽 2.5px 지점의 1.5px 선(목업 `.sring`)

/// 선택 범위: [s, e]는 하루 번호.
typedef RingRange = ({int s, int e, Color color});

/// 칸 하나가 덮는 하루 범위 [s, e]
typedef DaySpan = (int, int);

/// 칸의 이웃. 키가 없으면 "그 방향 이웃 없음(판정 안 함)", 값이 null이면
/// "그 자리에 칸이 없음(범위 밖으로 봄)". 목업의 undefined / null 구분과 같다.
typedef RingNeighbors = Map<RingSide, DaySpan?>;

enum RingSide { l, r, t, b, tl, tr, bl, br }

/// 칸 하나에 그릴 테두리: 그릴 변과 메울 오목 모서리
@immutable
class RingCell {
  const RingCell({
    required this.color,
    required this.edges,
    required this.corners,
  });

  final Color color;

  /// 그릴 변 (l, r, t, b 중)
  final Set<RingSide> edges;

  /// 메울 오목 모서리 (tl, tr, bl, br 중)
  final Set<RingSide> corners;

  @override
  bool operator ==(Object other) =>
      other is RingCell &&
      other.color == color &&
      _setEq(other.edges, edges) &&
      _setEq(other.corners, corners);

  @override
  int get hashCode => Object.hash(
    color,
    Object.hashAllUnordered(edges),
    Object.hashAllUnordered(corners),
  );

  static bool _setEq(Set<RingSide> a, Set<RingSide> b) =>
      a.length == b.length && a.containsAll(b);

  @override
  String toString() => 'RingCell(edges: $edges, corners: $corners)';
}

/// 목업 `hit`: 범위와 칸이 겹치는가
bool ringHit(RingRange? range, int s, int e) =>
    range != null && s <= range.e && e >= range.s;

/// 목업 `paint`의 변·모서리 판정. 칸이 범위에 안 걸리면 null.
RingCell? ringCellFor(RingRange? range, DaySpan cell, RingNeighbors nb) {
  if (!ringHit(range, cell.$1, cell.$2)) return null;
  // out: 이웃 칸이 없거나 범위 밖
  bool out(RingSide k) {
    final n = nb[k];
    return n == null || !ringHit(range, n.$1, n.$2);
  }

  // cav: 양옆 이웃은 범위 안인데 대각선 이웃이 (있고) 밖
  bool cav(RingSide a, RingSide b, RingSide d) =>
      !out(a) && !out(b) && nb.containsKey(d) && out(d);

  return RingCell(
    color: range!.color,
    edges: {
      for (final k in const [RingSide.l, RingSide.r, RingSide.t, RingSide.b])
        if (out(k)) k,
    },
    corners: {
      if (cav(RingSide.l, RingSide.t, RingSide.tl)) RingSide.tl,
      if (cav(RingSide.r, RingSide.t, RingSide.tr)) RingSide.tr,
      if (cav(RingSide.l, RingSide.b, RingSide.bl)) RingSide.bl,
      if (cav(RingSide.r, RingSide.b, RingSide.br)) RingSide.br,
    },
  );
}

/// 칸 위에 영역·줄 테두리를 그린다. 칸 크기는 바꾸지 않는다.
class SelectionRingPaint extends StatelessWidget {
  const SelectionRingPaint({
    super.key,
    required this.area,
    required this.lane,
    required this.child,
  });

  final RingCell? area;
  final RingCell? lane;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (area == null && lane == null) return child;
    return CustomPaint(
      foregroundPainter: SelectionRingPainter(area: area, lane: lane),
      child: child,
    );
  }
}

class SelectionRingPainter extends CustomPainter {
  const SelectionRingPainter({this.area, this.lane});

  final RingCell? area;
  final RingCell? lane;

  /// 영역 선: 바깥 격자선(왼쪽·위는 이웃 칸의 1px)부터 안쪽 1.5px까지
  static const areaOut = 1.0;
  static const areaIn = 1.5;

  /// 줄 선: 칸 안쪽 2.5px 지점, 굵기 1.5px
  static const laneInset = 2.5;
  static const laneWidth = 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final a = area;
    if (a != null) {
      final p = Paint()..color = a.color;
      // 오른쪽·아래는 다음 칸이 나중에 그려져 덮으므로 칸 안(자기 격자선 포함)에만 그린다.
      if (a.edges.contains(RingSide.t)) {
        canvas.drawRect(Rect.fromLTRB(-areaOut, -areaOut, w, areaIn), p);
      }
      if (a.edges.contains(RingSide.l)) {
        canvas.drawRect(Rect.fromLTRB(-areaOut, -areaOut, areaIn, h), p);
      }
      if (a.edges.contains(RingSide.r)) {
        canvas.drawRect(Rect.fromLTRB(w - areaIn, -areaOut, w, h), p);
      }
      if (a.edges.contains(RingSide.b)) {
        canvas.drawRect(Rect.fromLTRB(-areaOut, h - areaIn, w, h), p);
      }
      // 오목 모서리: 목업 {[x]:-1,[y]:-1,width:2.5,height:2.5}
      for (final k in a.corners) {
        final left = k == RingSide.tl || k == RingSide.bl;
        final top = k == RingSide.tl || k == RingSide.tr;
        canvas.drawRect(
          Rect.fromLTWH(
            left ? -areaOut : w - areaIn,
            top ? -areaOut : h - areaIn,
            areaOut + areaIn,
            areaOut + areaIn,
          ),
          p,
        );
      }
    }

    final l = lane;
    if (l != null) {
      final p = Paint()..color = l.color;
      // 목업 .sring::before: 밖인 변만 2.5px 들어와 1.5px 선, 아닌 변은 칸 끝까지
      final il = l.edges.contains(RingSide.l) ? laneInset : 0.0;
      final ir = l.edges.contains(RingSide.r) ? laneInset : 0.0;
      final it = l.edges.contains(RingSide.t) ? laneInset : 0.0;
      final ib = l.edges.contains(RingSide.b) ? laneInset : 0.0;
      final box = Rect.fromLTRB(il, it, w - ir, h - ib);
      if (l.edges.contains(RingSide.t)) {
        canvas.drawRect(
          Rect.fromLTRB(box.left, box.top, box.right, box.top + laneWidth),
          p,
        );
      }
      if (l.edges.contains(RingSide.b)) {
        canvas.drawRect(
          Rect.fromLTRB(box.left, box.bottom - laneWidth, box.right, box.bottom),
          p,
        );
      }
      if (l.edges.contains(RingSide.l)) {
        canvas.drawRect(
          Rect.fromLTRB(box.left, box.top, box.left + laneWidth, box.bottom),
          p,
        );
      }
      if (l.edges.contains(RingSide.r)) {
        canvas.drawRect(
          Rect.fromLTRB(box.right - laneWidth, box.top, box.right, box.bottom),
          p,
        );
      }
      // 오목 모서리: 목업 {[x]:2.5,width:1.5,[y]:-1,height:5} + {[x]:-1,width:5,[y]:2.5,height:1.5}
      for (final k in l.corners) {
        final left = k == RingSide.tl || k == RingSide.bl;
        final top = k == RingSide.tl || k == RingSide.tr;
        final x0 = left ? laneInset : w - laneInset - laneWidth;
        final y0 = top ? -1.0 : h + 1 - 5;
        canvas.drawRect(Rect.fromLTWH(x0, y0, laneWidth, 5), p);
        final x1 = left ? -1.0 : w + 1 - 5;
        final y1 = top ? laneInset : h - laneInset - laneWidth;
        canvas.drawRect(Rect.fromLTWH(x1, y1, 5, laneWidth), p);
      }
    }
  }

  @override
  bool shouldRepaint(SelectionRingPainter old) =>
      old.area != area || old.lane != lane;
}
