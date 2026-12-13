// 기능: 나에게 맞추기: 모든 단계에서 버튼은 화면 안에 고정
// 근거: 근거 못 찾음
// 옮기기 전: test/onboarding_o_test.dart
//
// 옮기기 전 머리말:
// issues_1208 O: 나에게 맞추기(예시 노드 자동 주입 없음, 기본값 미리 채움,
// 단계별 미리보기, 첫 영역 하위 노드, 앱 둘러보기 페이지)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';

import '../../helpers/app_harness.dart';

final _next = find.byKey(const ValueKey('onb_next'));

Future<AppHarness> _open(WidgetTester t, {Size? size}) async {
  final h = await AppHarness.launch(t, size: size ?? const Size(390, 844));
  appRouter.go(AppPage.onboarding.path);
  await AppHarness.settle(t);
  return h;
}

void main() {
  for (final size in const [
    Size(320, 640),
    Size(600, 900),
    Size(840, 1000),
    Size(1280, 800),
    Size(844, 390),
  ]) {
    testWidgets('O-7: ${size.width.toInt()}×${size.height.toInt()} 모든 단계에서 '
        '버튼은 화면 안에 고정', (t) async {
      final h = await _open(t, size: size);
      for (var i = 0; i < 12; i++) {
        final r = t.getRect(_next);
        expect(r.bottom, lessThanOrEqualTo(size.height), reason: 'step $i');
        expect(t.takeException(), isNull, reason: 'step $i');
        if (find.text('대시보드로').evaluate().isNotEmpty) break;
        await t.tap(_next);
        await AppHarness.settle(t);
      }
      expect(find.text('대시보드로'), findsOneWidget);
      await h.dispose();
    });
  }
}
