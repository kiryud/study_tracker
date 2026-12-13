// 기능: ∞ 보기: 고른 날 표시
// 근거: spec/decisions.md:90
// 옮기기 전: test/az_decisions_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AZ: 12/9 결정 모음.
// AZ-1 ∞ 보기 고른 날은 프라임 바탕 + 흰 글자(테두리·굵은 글씨 없음), 오늘 원은 그대로.
// AZ-2 연·월 보기에서 날짜를 누르면 그날 작은 창(계획·기록·날짜 항목 + [일 보기]).
// AZ-3 날짜 항목 시각 없음(calendar_marks 테스트·마이그레이션 테스트).
// AZ-6 설정 타이머 '기본 모드': 앱을 켤 때 트래커가 그 방식으로 열림.
// AZ-7 ∞ 보기 반 칸 모양 이름: 3칸 / 세로 / 대각.
// AZ-8 나에게 맞추기 측정 방식에는 '지금 정하는 것' 상자가 없다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';

import '../../helpers/app_harness.dart';

const _sizes = [
  Size(320, 640),
  Size(600, 900),
  Size(840, 900),
  Size(1280, 900),
];

Future<AppHarness> _launch(WidgetTester t, Size size, double s) async {
  t.platformDispatcher.textScaleFactorTestValue = s;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  return AppHarness.launch(t, size: size);
}

Future<void> _planner(AppHarness h, WidgetTester t, CalendarViewMode m) async {
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(m);
  await AppHarness.settle(t);
}

AppColors _c(WidgetTester t) => t.element(find.byType(Scaffold).first).colors;

void main() {
  for (final size in _sizes) {
    for (final s in [1.0, 1.3]) {
      final tag = '${size.width.toInt()} s=$s';

      testWidgets('AZ-1 ∞ 고른 날: 프라임 바탕 + 흰 글자, 굵게 안 함 ($tag)', (t) async {
        final h = await _launch(t, size, s);
        await _planner(h, t, .infinite);
        final day = h.st.todayIndex + 1;
        final cell = find.byKey(ValueKey('inf_day_$day'));
        await t.ensureVisible(cell);
        await t.tap(cell, warnIfMissed: false);
        await AppHarness.settle(t);
        expect(h.st.selectedDayIndex, day);
        final c = _c(t);
        final box = t.widget<Container>(
          find.descendant(of: cell, matching: find.byType(Container)).first,
        );
        expect((box.decoration! as BoxDecoration).color, c.pri);
        final text = t.widget<Text>(
          find.descendant(of: cell, matching: find.byType(Text)).first,
        );
        expect(text.style!.color, c.onPri);
        expect(text.style!.fontWeight, FontWeight.w400);
        // 오늘 원은 그대로 있다
        expect(
          find.byKey(ValueKey('inf_today_ring_${h.st.todayIndex}')),
          findsOneWidget,
        );
        expect(t.takeException(), isNull);
        await h.dispose();
      });
    }
  }
}
