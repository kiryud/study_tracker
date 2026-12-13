// 기능: 플래너: 보기 전환, 단위 전환
// 근거: 근거 못 찾음
// 옮기기 전: test/planner_view_p_test.dart
//
// 옮기기 전 머리말:
// issues_1208 P: 플래너 보기 구조 — 하위 탭 이름 '플래너', [보기] 버튼(∞ /
// 캘린더 / 간트)과 따로인 [연 월 주 일] 단위 전환, 보기마다 단위 기억(저장),
// ∞ 좌측 상단은 1·3·7만, 간트 가로 축척
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import '../../helpers/app_harness.dart';

Future<AppHarness> _open(
  WidgetTester t, {
  Size size = const Size(390, 844),
}) async {
  final h = await AppHarness.launch(t, size: size);
  h.n.navigateTo(mainTab: .planner, plannerSub: .planner);
  await AppHarness.settle(t);
  return h;
}

Future<void> _tap(WidgetTester t, String key) async {
  await t.tap(find.byKey(ValueKey(key)));
  await AppHarness.settle(t);
}

Future<void> _pickView(WidgetTester t, PlannerView v) async {
  await _tap(t, 'planner_view_button');
  await _tap(t, 'planner_view_${v.key}');
}

void main() {
  for (final size in const [
    Size(320, 640),
    Size(600, 900),
    Size(840, 1000),
    Size(1280, 800),
    Size(844, 390),
  ]) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets('${size.width.toInt()}×${size.height.toInt()} 배율 $scale: '
          '툴바 요소가 겹치지 않고 툴바 안', (t) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await _open(t, size: size);
        for (final v in PlannerView.values) {
          await _pickView(t, v);
          expect(t.takeException(), isNull, reason: v.name);
          final bar = t.getRect(find.byKey(const ValueKey('planner_toolbar')));
          final rects = [
            for (final k in [
              'planner_view_button',
              'planner_units',
              'planner_design',
              'planner_today',
              'planner_mode',
            ])
              (k, t.getRect(find.byKey(ValueKey(k)))),
          ];
          for (final (i, (k, r)) in rects.indexed) {
            expect(
              r.left >= bar.left - 0.01 && r.right <= bar.right + 0.01,
              isTrue,
              reason: '$k $r',
            );
            if (i > 0) {
              expect(
                r.left,
                greaterThanOrEqualTo(rects[i - 1].$2.right - 0.01),
                reason: '$k가 ${rects[i - 1].$1}와 겹침',
              );
            }
          }
        }
        await h.dispose();
      });
    }
  }
}
