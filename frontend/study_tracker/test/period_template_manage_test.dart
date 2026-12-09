// 뼈대 설계 '기간 템플릿 관리': 템플릿마다 캘린더에서 보기, 편집, 끝내기
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import 'helpers/app_harness.dart';

Future<AppHarness> _open(WidgetTester t, Size size) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.templates);
  await AppHarness.settle(t);
  return h;
}

void main() {
  for (final size in const [Size(320, 640), Size(600, 900), Size(840, 1000), Size(1280, 800)]) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets('${size.width.toInt()} 배율 $scale: 버튼 셋이 넘치지 않고 편집이 채워진 입력 화면을 연다', (t) async {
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
      });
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
    final tpl = h.st.templates.firstWhere((x) => x.endDay > h.st.todayIndex && x.startDay <= h.st.todayIndex);
    h.n.endPeriodTemplate(tpl.id, tpl.endDay + 5);
    expect(h.st.templates.firstWhere((x) => x.id == tpl.id).endDay, tpl.endDay);
    h.n.endPeriodTemplate(tpl.id, tpl.startDay - 1);
    expect(h.st.templates.firstWhere((x) => x.id == tpl.id).endDay, tpl.endDay);
    h.n.endPeriodTemplate(tpl.id, h.st.todayIndex);
    final after = h.st.templates.firstWhere((x) => x.id == tpl.id);
    expect((after.startDay, after.endDay), (tpl.startDay, h.st.todayIndex));
    expect(h.st.templates.length, 3);
    await AppHarness.settle(t);
    expect(find.byKey(ValueKey('tpl_end_${tpl.id}')), findsOneWidget, reason: '오늘 끝나는 템플릿은 아직 적용 중');
    await h.dispose();
  });
}
