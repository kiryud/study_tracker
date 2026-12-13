// 기능: 잘린 글자 전체 보기
// 근거: CLAUDE.md:50, CLAUDE.md:51, spec/decisions.md:39, CLAUDE.md:46
// 옮기기 전: test/nav_and_wrap_test.dart
//
// 옮기기 전 머리말:
// 프라임 컬러·내비 선택 표시 통일·잘린 글자 전체 보기 검사 (2026-12-06 지시)
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/widget/common/truncated_text_reveal.dart';

void main() {
  group('잘린 글자 전체 보기', () {
    const long = '아주 길어서 이 좁은 칸에는 다 들어가지 않는 과목 이름';
    var taps = 0;

    Future<void> pumpHost(WidgetTester t) async {
      taps = 0;
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => TruncatedTextReveal(child: child!),
          home: Scaffold(
            body: Column(
              children: [
                const SizedBox(height: 200),
                SizedBox(
                  width: 80,
                  child: TextButton(
                    onPressed: () => taps++,
                    child: const Text(
                      long,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                const Text('짧음', maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ),
      );
    }

    final bubble = find.byKey(const ValueKey('truncated-text-reveal'));

    testWidgets('길게 누르면 전체 글자, 떼면 잠시 뒤 닫힘', (t) async {
      await pumpHost(t);
      final g = await t.startGesture(t.getCenter(find.text(long)));
      await t.pump(const Duration(milliseconds: 600));
      // 다시 그릴 차례가 남아 있으면 그 프레임 뒤에 찾는다(한 프레임 늦음)
      await t.pump();
      expect(bubble, findsOneWidget);
      expect(t.widget<Text>(bubble).data, long);
      await g.up();
      await t.pump(const Duration(milliseconds: 100));
      expect(bubble, findsOneWidget, reason: '떼고 바로는 남아 있음');
      await t.pump(const Duration(seconds: 2));
      expect(bubble, findsNothing);
    });

    // 2026-12-10 사용자 화면(기기 미리보기 틀): 말풍선이 누른 자리에 안 뜸
    testWidgets('앱이 창 안의 틀에서 옮겨지고 줄어도 말풍선은 누른 자리 바로 위', (t) async {
      t.view.physicalSize = const Size(1000, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: 300, top: 400),
            child: Transform.scale(
              scale: 0.8,
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 390,
                height: 844,
                child: MaterialApp(
                  builder: (context, child) =>
                      TruncatedTextReveal(child: child!),
                  home: const Scaffold(
                    body: Padding(
                      padding: EdgeInsets.only(left: 150, top: 300),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: SizedBox(
                          width: 80,
                          child: Text(
                            long,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final at = t.getCenter(find.text(long));
      final g = await t.startGesture(at);
      await t.pump(const Duration(milliseconds: 600));
      await t.pump();
      expect(bubble, findsOneWidget);
      final r = t.getRect(bubble);
      expect(r.bottom, lessThanOrEqualTo(at.dy), reason: '손가락 위');
      expect(at.dy - r.bottom, lessThan(60));
      expect(r.left, lessThanOrEqualTo(at.dx));
      expect(r.right, greaterThanOrEqualTo(at.dx));
      await g.up();
      await t.pump(const Duration(seconds: 2));
    });

    testWidgets('잘리지 않은 글자는 말풍선 없음', (t) async {
      await pumpHost(t);
      final g = await t.startGesture(t.getCenter(find.text('짧음')));
      await t.pump(const Duration(milliseconds: 600));
      expect(bubble, findsNothing);
      await g.up();
      await t.pump(const Duration(seconds: 2));
    });

    testWidgets('짧게 누르면 버튼은 그대로 동작하고 말풍선 없음', (t) async {
      await pumpHost(t);
      await t.tap(find.text(long));
      await t.pump(const Duration(milliseconds: 600));
      expect(taps, 1);
      expect(bubble, findsNothing);
    });

    testWidgets('마우스를 올려 두면 전체 글자, 벗어나면 닫힘', (t) async {
      await pumpHost(t);
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(t.getCenter(find.text(long)));
      await t.pump(const Duration(milliseconds: 600));
      // 다시 그릴 차례가 남아 있으면 그 프레임 뒤에 찾는다(한 프레임 늦음)
      await t.pump();
      expect(bubble, findsOneWidget);
      await mouse.moveTo(t.getCenter(find.text('짧음')));
      await t.pump(const Duration(milliseconds: 100));
      expect(bubble, findsNothing);
      await t.pump(const Duration(milliseconds: 600));
      expect(bubble, findsNothing, reason: '잘리지 않은 글자 위');
    });
  });
}
