// 기능: 스낵바 자리
// 근거: 페이지와 연결 (최신):129 "폰에서는 좌우 여백을 두고 가로로 꽉 차게, 태블릿에서는
// 왼쪽 아래에 붙는다", 목업 12-03 `.tablet .snack{left:24px;bottom:24px}`
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';

import '../../helpers/app_harness.dart';

void main() {
  for (final size in const [
    Size(320, 640),
    Size(600, 900),
    Size(840, 1000),
    Size(1280, 800),
  ]) {
    final tablet = size.width >= 600;
    testWidgets(
      '${size.width.toInt()}: 스낵바 자리(600 미만은 좌우 여백 12로 꽉 차게, 600 이상은 왼쪽·아래 24에 폭 400)',
      (t) async {
        final h = await AppHarness.launch(t, size: size);
        final ctx = t.element(find.byType(Scaffold).first);
        expect(find.byType(SnackBar), findsNothing);

        ctx.showAppSnackBar('계획을 플래너에 놓았어요.');
        await t.pump(const Duration(milliseconds: 400));

        final box = t.getRect(
          find
              .descendant(
                of: find.byType(SnackBar),
                matching: find.byType(Material),
              )
              .first,
        );
        if (tablet) {
          expect(box.left, 24);
          expect(box.width, 400);
          expect(box.bottom, size.height - 24);
        } else {
          expect(box.left, 12);
          expect(box.right, size.width - 12);
        }
        await t.pump(const Duration(seconds: 5));
        await h.dispose();
      },
    );
  }
}
