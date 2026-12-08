// 영역 색 자동 배정(issues_1208b AG). 팔레트는 테마 상수
// (AppColors.areaPaletteHex)에서 받는다.

/// [palette] 중 [used](다른 영역 색)와 겹치지 않는 첫 색. 모두 쓰였으면 가장
/// 적게 쓰인 색(같으면 팔레트 앞쪽).
String autoAreaColorHex(List<String> palette, Iterable<String?> used) {
  assert(palette.isNotEmpty, '팔레트가 비어 있음');
  final count = <String, int>{};
  for (final h in used.nonNulls) {
    final k = h.toUpperCase();
    count[k] = (count[k] ?? 0) + 1;
  }
  var best = palette.first;
  var bestN = count[best.toUpperCase()] ?? 0;
  for (final h in palette) {
    final n = count[h.toUpperCase()] ?? 0;
    if (n < bestN) {
      best = h;
      bestN = n;
    }
  }
  return best;
}
