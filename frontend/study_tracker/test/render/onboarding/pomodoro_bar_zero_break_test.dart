// 기능: 나에게 맞추기 포모도로 단계: 한 사이클 막대
// 근거: spec/decisions.md:64
// 옮기기 전: test/pomodoro_cycle_ah_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AH: 나에게 맞추기 포모도로 단계의 그림은 한 사이클 가로 막대
// 두 줄(휴식 켬: 집중·휴식 비율, 휴식 끔: 합친 길이 한 칸을 집중 색으로).
// 원판은 없고, 색은 설정의 포모도로 색 쌍.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/theme/app_theme.dart';
import 'package:study_tracker/ui/widget/common/pomodoro_cycle_bars.dart';

double _w(WidgetTester t, String key) =>
    t.getSize(find.byKey(ValueKey(key))).width;

void main() {
  testWidgets('휴식 0분: 집중 한 칸만, 깨지지 않는다', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: SizedBox(
            width: 320,
            child: PomodoroCycleBars(
              focusMin: 25,
              breakMin: 0,
              main: Color(0xFF2F63D8),
              sub: Color(0xFF43A047),
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('cycle_break')), findsNothing);
    expect(_w(t, 'cycle_focus'), closeTo(_w(t, 'cycle_whole'), 0.5));
    expect(find.text('25분'), findsNWidgets(2));
    expect(t.takeException(), isNull);
  });
}
