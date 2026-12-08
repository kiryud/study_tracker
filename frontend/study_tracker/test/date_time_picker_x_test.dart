// issues_1208 X: 앱 전용 일시 고르기 창(주 시작 요일, 빨간 날, 다음 날 새벽 시각)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/widget/common/app_wheel_picker.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/korean_holidays.dart';

import 'helpers/app_harness.dart';

/// 월 보기 기록 추가 모드에서 그날 기록 입력을 열고 끝 날짜 버튼으로 창을 연다
Future<AppHarness> _openPicker(WidgetTester t, Size size) async {
  final h = await AppHarness.launch(t, size: size);
  final d = h.st.todayIndex;
  h.n.navigateTo(
    mainTab: .planner,
    plannerSub: .planner,
    plannerMode: .recordAdd,
  );
  h.n.setCalendarViewMode(.month);
  h.n.setCalendarCursorDay(d);
  await AppHarness.settle(t);
  await t.tapAt(
    t.getTopLeft(find.byKey(ValueKey('month_day_$d'))) + const Offset(20, 8),
  );
  await AppHarness.settle(t);
  final btn = find.byKey(const ValueKey('record_range_end_date'));
  await t.ensureVisible(btn);
  await t.tap(btn);
  await AppHarness.settle(t);
  expect(find.byKey(const ValueKey('dtp_dialog')), findsOneWidget);
  return h;
}

String _weekday(WidgetTester t, int i) =>
    t.widget<Text>(find.byKey(ValueKey('dtp_weekday_$i'))).data!;

Color? _dayColor(WidgetTester t, int day) => t
    .widget<Text>(
      find.descendant(
        of: find.byKey(ValueKey('dtp_day_$day')),
        matching: find.byType(Text),
      ),
    )
    .style
    ?.color;

void main() {
  testWidgets('달력은 설정의 주 시작 요일부터', (t) async {
    final h = await _openPicker(t, const Size(390, 844));
    expect(h.st.weekStartDay, 0);
    expect([
      for (var i = 0; i < 7; i++) _weekday(t, i),
    ], StudyDateUtils.weekdaysKo);
    await t.tap(find.byKey(const ValueKey('dtp_cancel')));
    await AppHarness.settle(t);
    h.n.updateGeneralPlannerSettings(weekStartDay: 6);
    await AppHarness.settle(t);
    final btn = find.byKey(const ValueKey('record_range_end_date'));
    await t.tap(btn);
    await AppHarness.settle(t);
    expect(_weekday(t, 0), '일');
    expect(_weekday(t, 1), '월');
    await h.dispose();
  });

  testWidgets('빨간 날: 일요일·공휴일은 빨강, 평일은 아님', (t) async {
    final h = await _openPicker(t, const Size(390, 844));
    final today = h.st.todayIndex;
    final date = StudyDateUtils.dateFromDayIndex(today);
    final first = StudyDateUtils.dayIndexFromDate(
      DateTime.utc(date.year, date.month),
    );
    final red = AppColors.light.redDay;
    // 이달 첫 일요일·첫 평일
    final sunday = first + ((6 - first % 7) + 7) % 7;
    var weekday = first;
    while (h.st.dayMarkOf(weekday) != null || weekday == today) {
      weekday++;
    }
    expect(_dayColor(t, sunday), red);
    expect(_dayColor(t, weekday), isNot(red));
    // 이달에 공휴일이 있으면 빨강
    for (var d = first; d < first + 28; d++) {
      if (KoreanHolidays.kindOf(d) != null && d != today) {
        expect(_dayColor(t, d), red, reason: '공휴일 $d');
      }
    }
    await h.dispose();
  });

  testWidgets('하루 시작(04:00) 뒤 자정을 넘긴 01시는 다음 날짜로', (t) async {
    final h = await _openPicker(t, const Size(390, 844));
    final today = h.st.todayIndex;
    expect(h.st.dayStartTime, '04:00');
    // 시각 휠(issues_1208b AE): 오전 1시 30분. 가운데를 눌러 숫자로 고쳐 쓴다.
    for (final (k, v) in [('dtp_hour', '1'), ('dtp_minute', '30')]) {
      await t.tap(find.byKey(ValueKey(k)));
      await AppHarness.settle(t);
      await t.enterText(find.byKey(AppWheelPicker.editKey), v);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await AppHarness.settle(t);
    }
    // 하루 시작(04:00)보다 이른 시각이라 요약 줄은 다음 날짜
    expect(
      t.widget<Text>(find.byKey(const ValueKey('dtp_summary'))).data,
      contains('01:30'),
    );
    await t.tap(find.byKey(const ValueKey('dtp_ok')));
    await AppHarness.settle(t);
    final end = t.widget<TextField>(
      find.byKey(const ValueKey('record_range_end_time')),
    );
    expect(end.controller!.text, '01:30');
    final dateBtn = find.descendant(
      of: find.byKey(const ValueKey('record_range_end_date')),
      matching: find.byType(Text),
    );
    expect(
      t.widget<Text>(dateBtn).data,
      startsWith(StudyDateUtils.isoFromDayIndex(today + 1)),
    );
    await h.dispose();
  });

  for (final size in const [Size(320, 700), Size(844, 390), Size(1280, 800)]) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets(
        '${size.width.toInt()}×${size.height.toInt()} 배율 $scale: 잘리지 않고 버튼이 화면 안',
        (t) async {
          t.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
          final h = await _openPicker(t, size);
          expect(t.takeException(), isNull);
          for (final k in [
            'dtp_ok',
            'dtp_cancel',
            'dtp_ampm',
            'dtp_hour',
            'dtp_minute',
          ]) {
            final r = t.getRect(find.byKey(ValueKey(k)));
            expect(r.bottom, lessThanOrEqualTo(size.height + 0.5), reason: k);
            expect(r.right, lessThanOrEqualTo(size.width + 0.5), reason: k);
          }
          if (size.width > size.height) {
            // 폰 가로: 달력 왼쪽, 시각 오른쪽
            expect(
              t.getRect(find.byKey(const ValueKey('dtp_ampm'))).left,
              greaterThan(
                t.getRect(find.byKey(const ValueKey('dtp_month'))).right,
              ),
            );
          }
          await h.dispose();
        },
      );
    }
  }
}
