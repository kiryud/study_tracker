// 점유 시간: 기간 템플릿의 한 주 칸("이름 시작–끝")이 주·일 보기에 고정
// 일정으로 깔린다. 저장하지 않고 템플릿에서 계산한다.
import 'app_state.dart';
import 'domain_models.dart';

/// 고정 일정 한 칸. [template]은 그 칸이 온 기간 템플릿 이름.
typedef OccupiedSlot = ({
  String title,
  String template,
  int s,
  int e,
  String colorHex,
});

final _cell = RegExp(
  r'^(.*?)\s*(\d{1,2})(?::(\d{2}))?\s*[–~-]\s*(\d{1,2})(?::(\d{2}))?$',
);

/// 템플릿 칸 "수업 9–13", "근무 14:30-20"을 이름·시작·끝(분)으로. 시각이 없거나
/// 끝이 시작보다 이르지 않으면 null(예: '공강', '휴식', 빈칸).
({String title, int s, int e})? parseTemplateCell(String cell) {
  final m = _cell.firstMatch(cell.trim());
  if (m == null) return null;
  int at(int h, int mm) =>
      int.parse(m.group(h)!) * 60 + int.parse(m.group(mm) ?? '0');
  final s = at(2, 3), e = at(4, 5);
  if (e <= s || e > 24 * 60) return null;
  return (title: m.group(1)!.trim(), s: s, e: e);
}

extension Occupancy on AppState {
  /// [day]에 깔리는 고정 일정(기간 안 템플릿의 그 요일 칸)
  List<OccupiedSlot> occupiedOn(int day) {
    final wd = ((day % 7) + 7) % 7; // 날짜 0이 월요일
    return [
      for (final t in templates)
        if (t.startDay <= day && day <= t.endDay)
          if (parseTemplateCell(t.days[wd]) case final c?)
            (
              title: c.title,
              template: t.name,
              s: c.s,
              e: c.e,
              colorHex: t.colorHex,
            ),
    ];
  }

  /// [from]~[to] 날 사이에 걸친 기간 템플릿(목록 순서 그대로). 캘린더의 띠·
  /// 이름표·세로 선이 이 순서로 자리를 잡는다.
  List<PeriodTemplate> templatesIn(int from, int to) => [
    for (final t in templates)
      if (t.startDay <= to && t.endDay >= from) t,
  ];
}
