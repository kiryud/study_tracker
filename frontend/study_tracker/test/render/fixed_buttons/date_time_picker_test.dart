// 기능: 일시 고르기 창
// 근거: spec/decisions.md:51, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:684, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:540
// 옮기기 전: test/date_time_picker_x_test.dart
//
// 옮기기 전 머리말:
// issues_1208 X: 앱 전용 일시 고르기 창(주 시작 요일, 빨간 날, 다음 날 새벽 시각)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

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

void main() {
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
