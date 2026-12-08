// issues_1208 P: 간트 가로 축척(연·월·주·일) — 날짜축 범위, 머리 칸·묶음
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/calendar_entries.dart';

int _d(int y, int m, int d) =>
    StudyDateUtils.dayIndexFromDate(DateTime.utc(y, m, d));

void main() {
  final from = _d(2026, 11, 18); // 수
  final to = _d(2027, 2, 3); // 수

  test('하루 폭은 일 → 연으로 갈수록 좁다', () {
    final w = [for (final u in PlannerUnit.values) ganttDayWidth(u)];
    // values 순서: 연, 월, 주, 일
    for (var i = 1; i < w.length; i++) {
      expect(w[i], greaterThan(w[i - 1]));
    }
  });

  test('날짜축 범위는 단위 경계로 넓힌다', () {
    // 일·주: 주 시작(월요일 0, 일요일 6)
    for (final u in [PlannerUnit.day, PlannerUnit.week]) {
      expect(ganttAxisRange(u, from, to, 0), (
        from: _d(2026, 11, 16),
        to: _d(2027, 2, 7),
      ));
      expect(ganttAxisRange(u, from, to, 6).from, _d(2026, 11, 15));
    }
    expect(ganttAxisRange(PlannerUnit.month, from, to, 0), (
      from: _d(2026, 11, 1),
      to: _d(2027, 2, 28),
    ));
    expect(ganttAxisRange(PlannerUnit.year, from, to, 0), (
      from: _d(2026, 1, 1),
      to: _d(2027, 12, 31),
    ));
  });

  test('머리 칸: 빈틈·겹침 없이 범위를 덮고 단위 한 칸씩', () {
    for (final u in PlannerUnit.values) {
      final r = ganttAxisRange(u, from, to, 0);
      final cells = ganttCells(u, r.from, r.to, 0);
      final groups = ganttGroups(u, r.from, r.to);
      for (final list in [cells, groups]) {
        expect(list.first.s, r.from, reason: u.name);
        expect(list.last.e, r.to, reason: u.name);
        for (var i = 1; i < list.length; i++) {
          expect(list[i].s, list[i - 1].e + 1, reason: '${u.name} $i');
        }
      }
      switch (u) {
        case PlannerUnit.day:
          expect(cells.every((x) => x.s == x.e), isTrue);
          expect(cells.first.label, '16');
          expect(groups.first.label, '2026년 11월');
        case PlannerUnit.week:
          expect(cells.every((x) => x.e - x.s == 6), isTrue);
          expect(cells.first.label, '11월 16일');
          expect(groups.map((g) => g.label), contains('2027년 1월'));
        case PlannerUnit.month:
          expect(cells.length, 4);
          expect(cells.map((x) => x.label), ['11월', '12월', '1월', '2월']);
          expect(groups.map((g) => g.label), ['2026년', '2027년']);
        case PlannerUnit.year:
          expect(cells.length, 24);
          expect(groups.map((g) => g.label), ['2026년', '2027년']);
      }
    }
  });
}
