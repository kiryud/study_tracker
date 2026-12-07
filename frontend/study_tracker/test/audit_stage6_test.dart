// 감사(spec/audit_gemini_1207.md) 6단계: CLAUDE.md 규칙 위반(하드코딩 등) 재현 테스트
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/occupancy.dart';

import 'helpers/app_harness.dart';

void main() {
  group('점유 시간은 기간 템플릿에서', () {
    test('칸 글자 "이름 시작–끝"을 읽음', () {
      expect(parseTemplateCell('수업 9–13'), (title: '수업', s: 540, e: 780));
      expect(parseTemplateCell('근무 14:30-20'), (title: '근무', s: 870, e: 1200));
      expect(parseTemplateCell('공강'), isNull);
      expect(parseTemplateCell(''), isNull);
    });

    testWidgets('템플릿이 없으면 점유 블록 없음, 기간 안 그 요일에만 블록', (t) async {
      final h = await AppHarness.launch(t, size: const Size(1280, 900));
      // 예시 템플릿 기간 밖의 날
      final today = h.st.todayIndex + 7 * 60;
      expect(h.st.occupiedOn(today), isEmpty);

      final wd = ((today % 7) + 7) % 7;
      h.n.addPeriodTemplate(
        name: '계절학기',
        startDay: today - 1,
        endDay: today + 1,
        days: [for (var k = 0; k < 7; k++) k == wd ? '수업 9–13' : ''],
        note: '',
      );
      expect(
        [for (final o in h.st.occupiedOn(today)) (o.title, o.s, o.e)],
        [('수업', 540, 780)],
      );
      expect(h.st.occupiedOn(today + 7), isEmpty, reason: '기간 밖');
      expect(h.st.occupiedOn(today + 1), isEmpty, reason: '다른 요일');

      h.n.selectMainTab(.planner);
      h.n.setPlannerSubTab(.calendar);
      h.n.setCalendarViewMode(.day);
      h.n.setCalendarCursorDay(today);
      await AppHarness.settle(t);
      expect(find.text('잠'), findsNothing);
      expect(find.text('통학'), findsNothing);
      expect(find.text('수업'), findsWidgets);
      await h.dispose();
    });

    test('템플릿 기간 표시는 날짜에서', () {
      final tp = PeriodTemplate(
        id: 'x',
        name: 'n',
        startDay: StudyDateUtils.dayIndexFromIso('2026-09-01'),
        endDay: StudyDateUtils.dayIndexFromIso('2026-12-19'),
        note: '메모',
        colorHex: '#000000',
        days: const ['', '', '', '', '', '', ''],
      );
      expect(tp.periodText, '9월 1일 ~ 12월 19일 · 메모');
    });
  });

  testWidgets('주·일 보기의 지금 시각 선은 실제 시계를 따름', (t) async {
    final h = await AppHarness.launch(t, size: const Size(1280, 900));
    h.n.selectMainTab(.planner);
    h.n.setPlannerSubTab(.calendar);
    h.n.setCalendarViewMode(.day);
    h.n.setCalendarCursorDay(h.st.todayIndex);
    await AppHarness.settle(t);
    final line = find.byKey(const ValueKey('now_line'));
    final y1 = t.getTopLeft(line).dy;
    await h.advance(3600 * 1000, stepMs: 60 * 1000);
    await AppHarness.settle(t);
    expect(t.getTopLeft(line).dy, greaterThan(y1));
    await h.dispose();
  });
}
