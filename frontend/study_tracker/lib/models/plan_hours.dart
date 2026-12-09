/// 시간식 계획의 '시간 양' 칸에 적은 값 → 계획의 분량과 단위. 정수 시간은
/// (n, '시간'), 소수 시간은 분으로 바꿔 (n, '분'). 숫자가 없으면 분량 없음.
({int total, String unit}) planHoursAmount(String text) {
  final m = RegExp(r'\d+(\.\d+)?').firstMatch(text);
  final h = m == null ? null : double.tryParse(m.group(0)!);
  if (h == null || h <= 0) return (total: 0, unit: '');
  return h == h.roundToDouble()
      ? (total: h.round(), unit: '시간')
      : (total: (h * 60).round(), unit: '분');
}
