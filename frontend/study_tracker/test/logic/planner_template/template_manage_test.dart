// 기능: 기간 템플릿 관리: 캘린더에서 보기·편집·끝내기
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:523, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:524, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:525, spec/decisions.md:132
// 옮기기 전: test/period_template_manage_test.dart
//
// 옮기기 전 머리말:
// 뼈대 설계 '기간 템플릿 관리': 템플릿마다 캘린더에서 보기, 편집, 끝내기
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/occupancy.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(WidgetTester t, Size size) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.templates);
  await AppHarness.settle(t);
  return h;
}

void main() {
  for (final size in const [
    Size(320, 640),
    Size(600, 900),
    Size(840, 1000),
    Size(1280, 800),
  ]) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets(
        '${size.width.toInt()} 배율 $scale: 버튼 셋이 넘치지 않고 편집이 채워진 입력 화면을 연다',
        (t) async {
          t.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
          final h = await _open(t, size);
          final tpl = h.st.templates.first;
          expect(find.byKey(ValueKey('tpl_view_${tpl.id}')), findsOneWidget);
          expect(t.takeException(), isNull);
          await t.ensureVisible(find.byKey(ValueKey('tpl_edit_${tpl.id}')));
          await t.tap(find.byKey(ValueKey('tpl_edit_${tpl.id}')));
          await AppHarness.settle(t);
          expect(find.text('기간 템플릿 고치기'), findsOneWidget);
          expect(find.widgetWithText(TextField, tpl.name), findsOneWidget);
          expect(t.takeException(), isNull);
          await t.enterText(find.widgetWithText(TextField, tpl.name), '고친 이름');
          await t.tap(find.text('저장'));
          await AppHarness.settle(t);
          final after = h.st.templates.firstWhere((x) => x.id == tpl.id);
          expect(after.name, '고친 이름');
          expect((after.startDay, after.endDay), (tpl.startDay, tpl.endDay));
          expect(after.days, tpl.days);
          expect(h.st.templates.length, 3, reason: '새로 추가되지 않고 고쳐진다');
          await h.dispose();
        },
      );
    }
  }

  testWidgets('캘린더에서 보기: 그 기간 첫날이 든 월 보기로 간다', (t) async {
    final h = await _open(t, const Size(390, 844));
    final tpl = h.st.templates.first;
    await t.tap(find.byKey(ValueKey('tpl_view_${tpl.id}')));
    await AppHarness.settle(t);
    expect(h.st.plannerSubTab, PlannerSubTab.planner);
    expect(h.st.calendarViewMode, CalendarViewMode.month);
    expect(h.st.calendarCursorDay, tpl.startDay);
    await h.dispose();
  });

  testWidgets('끝내기: 끝날만 당겨지고 목록에 남는다. 범위 밖 날은 바꾸지 않는다', (t) async {
    final h = await _open(t, const Size(390, 844));
    final tpl = h.st.templates.firstWhere(
      (x) => x.endDay > h.st.todayIndex && x.startDay <= h.st.todayIndex,
    );
    h.n.endPeriodTemplate(tpl.id, tpl.endDay + 5);
    expect(h.st.templates.firstWhere((x) => x.id == tpl.id).endDay, tpl.endDay);
    h.n.endPeriodTemplate(tpl.id, tpl.startDay - 1);
    expect(h.st.templates.firstWhere((x) => x.id == tpl.id).endDay, tpl.endDay);
    h.n.endPeriodTemplate(tpl.id, h.st.todayIndex);
    final after = h.st.templates.firstWhere((x) => x.id == tpl.id);
    expect((after.startDay, after.endDay), (tpl.startDay, h.st.todayIndex));
    expect(h.st.templates.length, 3);
    await AppHarness.settle(t);
    expect(
      find.byKey(ValueKey('tpl_end_${tpl.id}')),
      findsOneWidget,
      reason: '오늘 끝나는 템플릿은 아직 적용 중',
    );
    await h.dispose();
  });

  // 뼈대 설계: "편집: … 미래에만 적용된다."
  testWidgets('편집은 미래에만: 시작한 템플릿의 한 주 틀을 바꾸면 어제까지는 옛 틀, 오늘부터 새 템플릿', (t) async {
    final h = await _open(t, const Size(390, 844));
    final today = h.st.todayIndex;
    final tpl = h.st.templates.firstWhere(
      (x) => x.startDay < today && x.endDay > today,
    );
    final wdPast = ((today - 7) % 7 + 7) % 7;
    final before = h.st
        .occupiedOn(today - 7)
        .map((o) => (o.title, o.s, o.e))
        .toList();
    final newDays = [for (var k = 0; k < 7; k++) '새 틀 6–7'];

    h.n.updatePeriodTemplate(
      tpl.id,
      name: '바뀐 이름',
      startDay: tpl.startDay,
      endDay: tpl.endDay,
      days: newDays,
      note: tpl.note,
    );
    final past = h.st.templates.firstWhere((x) => x.id == tpl.id);
    expect(
      (past.name, past.startDay, past.endDay),
      (tpl.name, tpl.startDay, today - 1),
    );
    expect(past.days, tpl.days);
    final fresh = h.st.templates.firstWhere((x) => x.name == '바뀐 이름');
    expect((fresh.startDay, fresh.endDay), (today, tpl.endDay));
    expect(fresh.days, newDays);
    expect(fresh.colorHex, tpl.colorHex);
    // 지난 날의 고정 일정은 그대로, 오늘은 새 틀
    expect(
      h.st.occupiedOn(today - 7).map((o) => (o.title, o.s, o.e)).toList(),
      before,
    );
    expect(tpl.days[wdPast], past.days[wdPast]);
    expect(h.st.occupiedOn(today).any((o) => o.title == '새 틀'), isTrue);
    await AppHarness.settle(t);
    expect(t.takeException(), isNull);
    await h.dispose();
  });

  testWidgets(
    '편집은 미래에만: 틀이 그대로면 나누지 않고, 끝날은 어제보다 앞으로 당겨지지 않는다. 시작 전 템플릿은 통째로',
    (t) async {
      final h = await _open(t, const Size(390, 844));
      final today = h.st.todayIndex;
      final count = h.st.templates.length;
      final tpl = h.st.templates.firstWhere(
        (x) => x.startDay < today && x.endDay > today,
      );
      h.n.updatePeriodTemplate(
        tpl.id,
        name: '이름만',
        startDay: tpl.startDay,
        endDay: tpl.startDay + 1,
        days: tpl.days,
        note: '메모',
      );
      final same = h.st.templates.firstWhere((x) => x.id == tpl.id);
      expect(h.st.templates.length, count);
      expect(
        (same.name, same.note, same.startDay, same.endDay),
        ('이름만', '메모', tpl.startDay, today - 1),
      );

      final later = h.st.templates.firstWhere((x) => x.startDay > today);
      final days = [for (var k = 0; k < 7; k++) k == 0 ? '특강 9–11' : ''];
      h.n.updatePeriodTemplate(
        later.id,
        name: later.name,
        startDay: later.startDay + 2,
        endDay: later.endDay,
        days: days,
        note: later.note,
      );
      final moved = h.st.templates.firstWhere((x) => x.id == later.id);
      expect(h.st.templates.length, count);
      expect(
        (moved.startDay, moved.endDay),
        (later.startDay + 2, later.endDay),
      );
      expect(moved.days, days);
      await h.dispose();
    },
  );
}
