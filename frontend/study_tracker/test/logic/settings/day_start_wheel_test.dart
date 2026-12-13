// 기능: 하루 시작 시각 휠
// 근거: spec/decisions.md:43, spec/decisions.md:57
// 옮기기 전: test/wheel_ae_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AE: 시각 입력을 휠로. 하루 시작 시각은 나에게 맞추기·설정·
// 플래너 설정 세 곳이 같은 휠로 같은 값을 읽고 쓰고, 분은 1분 단위.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/ui/widget/common/app_wheel_picker.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(WidgetTester t, AppPage page) async {
  final h = await AppHarness.launch(t, size: const Size(390, 844));
  appRouter.go(page.path);
  await AppHarness.settle(t);
  return h;
}

AppWheelPicker _wheel(WidgetTester t, String key) =>
    t.widget<AppWheelPicker>(find.byKey(ValueKey(key)));

/// 휠 가운데를 눌러 숫자로 고쳐 쓴다
Future<void> _type(WidgetTester t, String key, String text) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await AppHarness.settle(t);
  await t.tap(f);
  await AppHarness.settle(t);
  final edit = find.byKey(AppWheelPicker.editKey);
  expect(edit, findsOneWidget);
  // 지금 값이 들어 있다
  expect(t.widget<TextField>(edit).controller!.text, '${_wheel(t, key).value}');
  await t.enterText(edit, text);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await AppHarness.settle(t);
}

/// 휠을 [items]칸 끈다(위로 끌면 다음 값). 천천히 끌어 관성 없이.
Future<void> _drag(WidgetTester t, String key, int items) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await AppHarness.settle(t);
  await t.timedDrag(
    f,
    // 끌기 시작 전 문턱(kDragSlopDefault)만큼 더
    Offset(
      0,
      -(AppWheelPicker.itemExtentDefault * items +
          kDragSlopDefault * items.sign),
    ),
    Duration(milliseconds: 300 * items.abs() + 300),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('플래너 설정: 휠을 끌어 04:00 → 04:37, 저장(이력 한 번)', (t) async {
    final h = await _open(t, AppPage.plannerDesign);
    expect(h.st.dayStartTime, '04:00');
    final pastBefore = h.st.pastDayStarts.length;
    await _drag(t, 'design_day_start_minute', 37);
    expect(h.st.dayStartTime, '04:37');
    // 도는 동안 지나간 값마다 바꾸지 않고 멈춘 값 한 번만
    expect(h.st.pastDayStarts.length, pastBefore + 1);
    final h2 = await h.relaunch();
    expect(h2.st.dayStartTime, '04:37');
    await h2.dispose();
  });

  testWidgets('끝에서 처음으로 이어서 돈다(59분 다음 00분)', (t) async {
    final h = await _open(t, AppPage.plannerDesign);
    await _type(t, 'design_day_start_minute', '59');
    expect(h.st.dayStartTime, '04:59');
    await _drag(t, 'design_day_start_minute', 1);
    expect(h.st.dayStartTime, '04:00');
    await _drag(t, 'design_day_start_minute', -1);
    expect(h.st.dayStartTime, '04:59');
    await h.dispose();
  });

  testWidgets('키보드 입력: 오후·시·분, 범위 밖 분은 59로', (t) async {
    final h = await _open(t, AppPage.plannerDesign);
    await _type(t, 'design_day_start_hour', '11');
    expect(h.st.dayStartTime, '11:00');
    await _drag(t, 'design_day_start_ampm', 1);
    expect(h.st.dayStartTime, '23:00');
    await _type(t, 'design_day_start_minute', '75');
    expect(h.st.dayStartTime, '23:59');
    // 오전/오후 칸은 글자라 숫자 입력이 없다
    await t.tap(find.byKey(const ValueKey('design_day_start_ampm')));
    await AppHarness.settle(t);
    expect(find.byKey(AppWheelPicker.editKey), findsNothing);
    await h.dispose();
  });

  testWidgets('세 곳이 같은 하루 시작 시각을 보인다', (t) async {
    final h = await _open(t, AppPage.plannerDesign);
    await _type(t, 'design_day_start_minute', '37');
    expect(h.st.dayStartTime, '04:37');
    appRouter.go(AppPage.settings.path);
    await AppHarness.settle(t);
    await t.ensureVisible(find.byKey(const ValueKey('settings_day_start')));
    await AppHarness.settle(t);
    expect(_wheel(t, 'settings_day_start_hour').value, 4);
    expect(_wheel(t, 'settings_day_start_minute').value, 37);
    expect(_wheel(t, 'settings_day_start_ampm').value, 0);
    // 설정에서 바꾸면 상태에 들어간다
    await _type(t, 'settings_day_start_minute', '5');
    expect(h.st.dayStartTime, '04:05');
    appRouter.go(AppPage.onboarding.path);
    await AppHarness.settle(t);
    String now() =>
        t.widget<Text>(find.byKey(const ValueKey('onb_title'))).data!;
    for (
      var i = 0;
      i < 10 && find.byKey(const ValueKey('onb_day_start')).evaluate().isEmpty;
      i++
    ) {
      await t.tap(find.byKey(const ValueKey('onb_next')));
      await AppHarness.settle(t);
    }
    expect(now(), isNotEmpty);
    expect(_wheel(t, 'onb_day_start_hour').value, 4);
    expect(_wheel(t, 'onb_day_start_minute').value, 5);
    await h.dispose();
  });
}
