// 분석 그래프 뷰 힘 기반 배치(issues_1208 D-2): 겹치지 않음·영역 안·정해진 결과
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/models/force_layout.dart';

/// 별 모양 트리: 0 ← 1‥a, 각 i ← 그 아래 b개
(List<LayoutBox>, List<(int, int)>) _star(int a, int b, {double at = 200}) {
  final boxes = <LayoutBox>[(w: 40, h: 44, x: at, y: at)];
  final edges = <(int, int)>[];
  for (var i = 0; i < a; i++) {
    boxes.add((w: 60, h: 36, x: at, y: at));
    final p = boxes.length - 1;
    edges.add((0, p));
    for (var j = 0; j < b; j++) {
      boxes.add((w: 72, h: 30, x: at, y: at));
      edges.add((p, boxes.length - 1));
    }
  }
  return (boxes, edges);
}

void main() {
  test('모두 한 점에서 시작해도 상자(점+이름)가 겹치지 않고 영역 안', () {
    final (boxes, edges) = _star(5, 4);
    const w = 400.0, h = 700.0;
    final pos = forceLayout(boxes: boxes, edges: edges, width: w, height: h);
    expect(pos.length, boxes.length);
    for (var i = 0; i < boxes.length; i++) {
      expect(pos[i].x - boxes[i].w / 2, greaterThanOrEqualTo(-1e-6));
      expect(pos[i].x + boxes[i].w / 2, lessThanOrEqualTo(w + 1e-6));
      expect(pos[i].y - boxes[i].h / 2, greaterThanOrEqualTo(-1e-6));
      expect(pos[i].y + boxes[i].h / 2, lessThanOrEqualTo(h + 1e-6));
      for (var j = i + 1; j < boxes.length; j++) {
        expect(
          boxesOverlap(
            (w: boxes[i].w, h: boxes[i].h),
            pos[i],
            (w: boxes[j].w, h: boxes[j].h),
            pos[j],
          ),
          isFalse,
          reason: '$i·$j 겹침',
        );
      }
    }
  });

  test('선으로 이은 것끼리 가깝다(부모와 자식 거리 < 아무 둘 평균 거리)', () {
    final (boxes, edges) = _star(4, 3);
    final pos = forceLayout(
      boxes: boxes,
      edges: edges,
      width: 500,
      height: 600,
    );
    double dist(int a, int b) {
      final dx = pos[a].x - pos[b].x, dy = pos[a].y - pos[b].y;
      return dx * dx + dy * dy;
    }

    final linked =
        edges.map((e) => dist(e.$1, e.$2)).reduce((a, b) => a + b) /
        edges.length;
    var all = 0.0, cnt = 0;
    for (var i = 0; i < boxes.length; i++) {
      for (var j = i + 1; j < boxes.length; j++) {
        all += dist(i, j);
        cnt++;
      }
    }
    expect(linked, lessThan(all / cnt));
  });

  test('같은 입력이면 같은 결과, 빈 입력은 빈 결과', () {
    final (boxes, edges) = _star(3, 2);
    final a = forceLayout(boxes: boxes, edges: edges, width: 300, height: 400);
    final b = forceLayout(boxes: boxes, edges: edges, width: 300, height: 400);
    expect(a, b);
    expect(
      forceLayout(boxes: const [], edges: const [], width: 10, height: 10),
      isEmpty,
    );
  });
}
