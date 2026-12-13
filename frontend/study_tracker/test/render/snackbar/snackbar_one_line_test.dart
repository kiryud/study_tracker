import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/extensions/context_extensions.dart';

import '../../helpers/app_harness.dart';

void main() {
  testWidgets('스낵바 글자는 한 줄 말줄임', (t) async {
    final h = await AppHarness.launch(t, size: const Size(320, 640));
    final ctx = t.element(find.byType(Scaffold).first);
    ctx.showAppSnackBar('아주 긴 안내 문장이 이어집니다. ' * 6);
    await t.pump(const Duration(milliseconds: 300));
    final text = t.widget<Text>(
      find
          .descendant(of: find.byType(SnackBar), matching: find.byType(Text))
          .first,
    );
    expect((text.maxLines, text.overflow), (1, TextOverflow.ellipsis));
    await t.pump(const Duration(seconds: 5));
    await h.dispose();
  });
}
