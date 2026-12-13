import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:study_tracker/ui/pages/auth/auth_pages.dart';
import 'package:study_tracker/ui/pages/planner/planner_page.dart';

import '../../helpers/app_harness.dart';

void main() {
  group('안전 영역: 본문은 끝까지, 누르는 요소만 인셋을 피함', () {
    Future<void> withNotch(WidgetTester t, Widget page) async {
      t.view.physicalSize = const Size(844, 390);
      t.view.devicePixelRatio = 1;
      t.view.padding = const FakeViewPadding(left: 44, right: 44, bottom: 21);
      t.view.viewPadding = const FakeViewPadding(
        left: 44,
        right: 44,
        bottom: 21,
      );
      addTearDown(t.view.reset);
      await t.pumpWidget(
        ProviderScope(
          overrides: AppHarness.offlineServer,
          child: MaterialApp(home: page),
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
    }

    /// [bottom]: 스크롤 본문 아래 끝(아래에 고정한 버튼 줄이 있으면 그 위)
    void expectEdgeToEdge(WidgetTester t, {double bottom = 390}) {
      final scroll = find.byType(Scrollable).first;
      final r = t.getRect(scroll);
      expect(
        (r.left, r.right, r.bottom),
        (0.0, 844.0, bottom),
        reason: '스크롤 본문은 좌우·아래 화면 끝까지(인셋은 안쪽 여백으로)',
      );
      for (final f in find.byType(TextField).evaluate()) {
        final fr = t.getRect(find.byWidget(f.widget));
        expect(fr.left, greaterThanOrEqualTo(44), reason: '입력칸은 왼쪽 인셋 밖');
        expect(fr.right, lessThanOrEqualTo(800), reason: '입력칸은 오른쪽 인셋 밖');
      }
    }

    testWidgets('입력 화면(계획 입력)', (t) async {
      await withNotch(t, Scaffold(body: debugPlannerInputScreen('plan')));
      // 버튼 줄은 아래에 고정(issues_1208 U-1): 화면 끝까지 그리고, 버튼은
      // 아래·오른쪽 인셋 밖
      final bar = t.getRect(find.byKey(const ValueKey('input_buttons')));
      expect((bar.left, bar.right, bar.bottom), (0.0, 844.0, 390.0));
      expectEdgeToEdge(t, bottom: bar.top);
      final save = t.getRect(find.text('저장'));
      expect(save.right, lessThanOrEqualTo(800), reason: '저장 버튼은 오른쪽 인셋 밖');
      expect(
        save.bottom,
        lessThanOrEqualTo(390 - 21),
        reason: '저장 버튼은 아래 인셋 밖',
      );
    });

    testWidgets('로그인 화면', (t) async {
      await withNotch(t, const LoginPage());
      expectEdgeToEdge(t);
    });
  });
}
