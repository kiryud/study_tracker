import 'dart:math' as math;

/// 배치할 상자 하나(점과 그 아래 이름을 함께 감싼 사각형). [x]·[y]는 처음
/// 자리(상자 가운데).
typedef LayoutBox = ({double w, double h, double x, double y});

/// 힘 기반 배치(분석 그래프 뷰, issues_1208 D-2).
///
/// 1) 모든 상자끼리 밀고, 선으로 이은 상자끼리 당기고, 가운데로 살짝 끈다
///    (Fruchterman–Reingold, 온도를 낮추며 [iterations]번).
/// 2) 그 뒤 겹친 상자를 덜 겹친 축으로 떼어 놓아 점·글자가 겹치지 않게 한다.
///
/// 처음 자리에서 정해진 대로 계산한다(난수 없음). 결과는 상자 가운데 자리이고
/// 모두 0‥[width] × 0‥[height] 안이다.
List<({double x, double y})> forceLayout({
  required List<LayoutBox> boxes,
  required List<(int, int)> edges,
  required double width,
  required double height,
  int iterations = 300,
  double gap = 6,
}) {
  final n = boxes.length;
  if (n == 0) return const [];
  final xs = [for (final b in boxes) b.x];
  final ys = [for (final b in boxes) b.y];
  final cx = width / 2, cy = height / 2;

  void clamp(int i) {
    final hw = math.min(boxes[i].w / 2, width / 2);
    final hh = math.min(boxes[i].h / 2, height / 2);
    xs[i] = xs[i].clamp(hw, width - hw);
    ys[i] = ys[i].clamp(hh, height - hh);
  }

  // 같은 자리에 겹친 둘은 번호로 정한 방향으로 민다(난수 대신)
  (double, double) dir(int i, int j, double dx, double dy) {
    final d = math.sqrt(dx * dx + dy * dy);
    if (d > 1e-6) return (dx / d, dy / d);
    final a = (i * 7 + j * 13) % 360 * math.pi / 180;
    return (math.cos(a), math.sin(a));
  }

  // 1) 힘
  final k = math.sqrt(width * height / n) * 0.55;
  var temp = width / 8;
  final dxs = List.filled(n, 0.0), dys = List.filled(n, 0.0);
  for (var it = 0; it < iterations; it++) {
    dxs.fillRange(0, n, 0);
    dys.fillRange(0, n, 0);
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        final dx = xs[i] - xs[j], dy = ys[i] - ys[j];
        final d = math.max(1.0, math.sqrt(dx * dx + dy * dy));
        final (ux, uy) = dir(i, j, dx, dy);
        final f = k * k / d;
        dxs[i] += ux * f;
        dys[i] += uy * f;
        dxs[j] -= ux * f;
        dys[j] -= uy * f;
      }
    }
    for (final (a, b) in edges) {
      final dx = xs[a] - xs[b], dy = ys[a] - ys[b];
      final d = math.max(1.0, math.sqrt(dx * dx + dy * dy));
      final f = d * d / k;
      dxs[a] -= dx / d * f;
      dys[a] -= dy / d * f;
      dxs[b] += dx / d * f;
      dys[b] += dy / d * f;
    }
    for (var i = 0; i < n; i++) {
      dxs[i] += (cx - xs[i]) * 0.05 * k / 10;
      dys[i] += (cy - ys[i]) * 0.05 * k / 10;
      final m = math.sqrt(dxs[i] * dxs[i] + dys[i] * dys[i]);
      if (m > 1e-9) {
        final step = math.min(m, temp);
        xs[i] += dxs[i] / m * step;
        ys[i] += dys[i] / m * step;
      }
      clamp(i);
    }
    temp = math.max(0.5, temp * 0.97);
  }

  // 2) 겹침 풀기
  for (var pass = 0; pass < 500; pass++) {
    var moved = false;
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        final dx = xs[j] - xs[i], dy = ys[j] - ys[i];
        final ox = (boxes[i].w + boxes[j].w) / 2 + gap - dx.abs();
        final oy = (boxes[i].h + boxes[j].h) / 2 + gap - dy.abs();
        if (ox <= 0 || oy <= 0) continue;
        moved = true;
        final (ux, uy) = dir(j, i, dx, dy);
        if (ox < oy) {
          final s = (dx.abs() > 1e-6 ? dx.sign : (ux >= 0 ? 1 : -1)) * ox / 2;
          xs[i] -= s;
          xs[j] += s;
        } else {
          final s = (dy.abs() > 1e-6 ? dy.sign : (uy >= 0 ? 1 : -1)) * oy / 2;
          ys[i] -= s;
          ys[j] += s;
        }
        clamp(i);
        clamp(j);
      }
    }
    if (!moved) break;
  }
  return [for (var i = 0; i < n; i++) (x: xs[i], y: ys[i])];
}

/// 두 상자가 [gap]보다 가깝게 겹치는가(테스트·확인용)
bool boxesOverlap(
  ({double w, double h}) a,
  ({double x, double y}) pa,
  ({double w, double h}) b,
  ({double x, double y}) pb, {
  double gap = 0,
}) =>
    (pa.x - pb.x).abs() < (a.w + b.w) / 2 + gap - 1e-6 &&
    (pa.y - pb.y).abs() < (a.h + b.h) / 2 + gap - 1e-6;
