// 기능: 나에게 맞추기 측정 방식: '지금 정하는 것' 상자
// 근거: spec/decisions.md:111
// 옮기기 전: test/az_decisions_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AZ: 12/9 결정 모음.
// AZ-1 ∞ 보기 고른 날은 프라임 바탕 + 흰 글자(테두리·굵은 글씨 없음), 오늘 원은 그대로.
// AZ-2 연·월 보기에서 날짜를 누르면 그날 작은 창(계획·기록·날짜 항목 + [일 보기]).
// AZ-3 날짜 항목 시각 없음(calendar_marks 테스트·마이그레이션 테스트).
// AZ-6 설정 타이머 '기본 모드': 앱을 켤 때 트래커가 그 방식으로 열림.
// AZ-7 ∞ 보기 반 칸 모양 이름: 3칸 / 세로 / 대각.
// AZ-8 나에게 맞추기 측정 방식에는 '지금 정하는 것' 상자가 없다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';

import '../../helpers/app_harness.dart';

const _sizes = [
  Size(320, 640),
  Size(600, 900),
  Size(840, 900),
  Size(1280, 900),
];

Future<AppHarness> _launch(WidgetTester t, Size size, double s) async {
  t.platformDispatcher.textScaleFactorTestValue = s;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  return AppHarness.launch(t, size: size);
}

void main() {
  for (final size in _sizes) {
    for (final s in [1.0, 1.3]) {
      final tag = '${size.width.toInt()} s=$s';

      testWidgets('AZ-8 측정 방식: 지금 정하는 것 상자 없음, 설명 문장은 있음 ($tag)', (t) async {
        final h = await _launch(t, size, s);
        appRouter.go(AppPage.onboarding.path);
        await AppHarness.settle(t);
        final next = find.byKey(const ValueKey('onb_next'));
        String now() =>
            t.widget<Text>(find.byKey(const ValueKey('onb_title'))).data!;
        for (var i = 0; i < 20 && now() != '측정 방식'; i++) {
          await t.ensureVisible(next);
          await t.tap(next);
          await AppHarness.settle(t);
        }
        expect(now(), '측정 방식');
        expect(find.byKey(const ValueKey('onb_purpose')), findsNothing);
        expect(find.text('지금 정하는 것'), findsNothing);
        expect(find.byKey(const ValueKey('onb_measure_help')), findsOneWidget);
        expect(t.takeException(), isNull);
        await h.dispose();
      });
    }
  }
}
