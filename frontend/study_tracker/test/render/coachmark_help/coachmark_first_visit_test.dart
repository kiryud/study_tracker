// 기능: 처음 사용 안내와 ? 도움말
// 근거: spec/decisions.md:110, CLAUDE.md:13
// 옮기기 전: test/coachmark_o_test.dart
//
// 옮기기 전 머리말:
// issues_1208 O-9: ∞ 보기 처음 사용 안내(코치마크)와 ? 도움말
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';
import 'package:study_tracker/ui/widget/common/coachmark.dart';

import '../../helpers/app_harness.dart';

final _overlay = find.byKey(const ValueKey('coach_overlay'));
final _next = find.byKey(const ValueKey('coach_next'));

Future<AppHarness> _launch(
  WidgetTester t, {
  Size size = const Size(390, 844),
  bool empty = false,
}) async {
  CoachmarkAutoStart.enabled = true;
  addTearDown(() => CoachmarkAutoStart.enabled = false);
  return AppHarness.launch(
    t,
    size: size,
    overrides: [
      ...AppHarness.offlineServer,
      if (empty)
        appSeedLoaderProvider.overrideWithValue(
          () async => <String, dynamic>{},
        ),
    ],
  );
}

Future<void> _openInfinite(AppHarness h) async {
  h.n.navigateTo(mainTab: .planner, plannerSub: .planner);
  h.n.setCalendarViewMode(.infinite);
  await AppHarness.settle(h.t);
}

String _title(WidgetTester t) =>
    t.widget<Text>(find.byKey(const ValueKey('coach_title'))).data!;

/// 안내를 끝까지 넘기며 보인 단계 제목과 설명 상자 자리를 모은다
Future<List<(String, Rect)>> _walk(WidgetTester t) async {
  final seen = <(String, Rect)>[];
  for (var i = 0; i < 20 && _overlay.evaluate().isNotEmpty; i++) {
    final tip = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('coach_tip_'),
    );
    seen.add((_title(t), t.getRect(tip)));
    await t.tap(_next);
    await AppHarness.settle(t);
  }
  return seen;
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
          '설명 상자는 늘 화면 안', (t) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await _launch(t, size: size);
        await _openInfinite(h);
        final shown = await _walk(t);
        expect(shown, isNotEmpty);
        final screen = Offset.zero & size;
        for (final (title, r) in shown) {
          expect(
            screen.contains(r.topLeft) &&
                screen.contains(r.bottomRight - const Offset(0.01, 0.01)),
            isTrue,
            reason: '$title $r',
          );
        }
        expect(t.takeException(), isNull);
        await h.dispose();
      });
    }
  }
}
