// 기능: 설정 > 리마인더의 복습 알림 시각 휠 셋(간격·일일·주간)
// 근거: 뼈대 (최신):66 "간격 복습 알림 시각, 일일 복습 알림 시각, 주간 복습
//       알림 시각(시각은 시각 휠)", spec/notify_widget_1216.md B "시각 휠,
//       일일·주간과 같은 모양", CLAUDE.md "320/600/840/1280 폭에서 overflow가
//       없는지", "글자 배율 1.3에서도 overflow가 없어야 한다"
//
// 그리기 테스트: 폭 320·600·840·1280 × 글자 배율 1.0·1.3 여덟 가지마다
// - 세 줄(간격·일일·주간)이 이 순서로 위에서 아래로 놓인다
// - 세 휠의 크기와 왼쪽·오른쪽 자리가 같다(일일·주간과 같은 모양)
// - 라벨은 한 줄이다
// - 그리기 오류(overflow)가 없다
// 글꼴은 앱 글꼴(Noto Sans KR)을 불러와 잰다.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/app/theme/app_theme.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

const _widths = [320.0, 600.0, 840.0, 1280.0];
const _scales = [1.0, 1.3];
const _rows = [
  ('settings_interval_review_time', '간격 복습 알림 시각'),
  ('settings_daily_review_time', '일일 복습 알림 시각'),
  ('settings_weekly_review_time', '주간 복습 알림 시각'),
];

/// 앱 글꼴로 잰다(테스트 기본 글꼴 Ahem은 글자 폭이 달라 실제와 다르게 넘친다)
Future<void> _loadFonts() async {
  final loader = FontLoader(AppTheme.fontFamily);
  for (final w in ['Regular', 'Medium', 'Bold']) {
    final bytes = File('assets/fonts/NotoSansKR-$w.otf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  tearDown(resetTestClock);
  setUpAll(_loadFonts);

  for (final w in _widths) {
    for (final s in _scales) {
      testWidgets('복습 알림 시각 휠 셋: 같은 모양, overflow 없음 w=${w.toInt()} s=$s', (
        t,
      ) async {
        t.platformDispatcher.textScaleFactorTestValue = s;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await AppHarness.launch(t, size: Size(w, 900));
        appRouter.go(AppPage.settings.path);
        await AppHarness.settle(t);

        final rects = <Rect>[];
        for (final (key, label) in _rows) {
          final wheel = find.byKey(ValueKey(key));
          await t.scrollUntilVisible(
            wheel,
            120,
            scrollable: find.byType(Scrollable).last,
          );
          await AppHarness.settle(t);
          expect(wheel, findsOneWidget);
          final text = find.text(label);
          expect(text, findsOneWidget);
          expect(t.widget<Text>(text).maxLines, 1);
          // 같은 줄: 라벨과 휠의 세로 가운데가 같은 줄 안
          expect(
            (t.getCenter(text).dy - t.getCenter(wheel).dy).abs(),
            lessThan(t.getSize(wheel).height / 2),
          );
          rects.add(t.getRect(wheel));
        }
        // 마지막 줄까지 내린 뒤 세 줄이 한 화면에 있으면 자리도 견준다
        final shown = [
          for (final (key, _) in _rows)
            if (find.byKey(ValueKey(key)).evaluate().isNotEmpty)
              t.getRect(find.byKey(ValueKey(key))),
        ];
        expect(shown.length, _rows.length, reason: '세 줄이 이어져 있음');
        for (var i = 1; i < shown.length; i++) {
          expect(shown[i].size, shown.first.size);
          expect(shown[i].left, shown.first.left);
          expect(shown[i].right, shown.first.right);
          expect(shown[i].top, greaterThan(shown[i - 1].top));
        }
        for (final r in rects) {
          expect(r.size, rects.first.size);
        }
        expect(t.takeException(), isNull);
        await h.dispose();
      });
    }
  }
}
