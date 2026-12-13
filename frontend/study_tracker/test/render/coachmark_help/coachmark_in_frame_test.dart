// 기능: 처음 사용 안내: 틀 안에서도 강조 자리
// 근거: spec/decisions.md:110, CLAUDE.md:13
// 옮기기 전: test/coachmark_frame_test.dart
//
// 옮기기 전 머리말:
// 처음 사용 안내: 앱이 창 안의 틀(기기 미리보기)에 들어가 옮겨지고 줄어도
// 비운 자리(강조)가 대상 위에 온다(2026-12-10 사용자 화면: 강조가 엉뚱한
// 자리에 가거나 화면 밖으로 나가 보이지 않음).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/widget/common/coachmark.dart';

void main() {
  testWidgets('틀 안에서도 강조와 설명 상자가 대상 자리에 온다', (t) async {
    t.view.physicalSize = const Size(900, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final scopeKey = GlobalKey<CoachScopeState>();
    // 창 왼쪽 위에서 떨어진 자리에 0.8배로 줄여 놓은 앱
    await t.pumpWidget(
      Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 150, top: 90),
          child: Transform.scale(
            scale: 0.8,
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 390,
              height: 844,
              child: MaterialApp(
                home: Scaffold(
                  body: CoachScope(
                    key: scopeKey,
                    child: const Align(
                      alignment: Alignment.topLeft,
                      child: Padding(
                        padding: EdgeInsets.only(left: 40, top: 120),
                        child: CoachTarget(
                          id: 'a',
                          child: SizedBox(
                            key: ValueKey('target'),
                            width: 60,
                            height: 30,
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
      ),
    );
    scopeKey.currentState!.run([(target: 'a', title: '제목', text: '설명')]);
    await t.pumpAndSettle();
    final overlay = find.byKey(const ValueKey('coach_overlay'));
    expect(overlay, findsOneWidget);
    // 막 기준 좌표의 비운 자리
    final paint = t
        .widgetList<CustomPaint>(
          find.descendant(of: overlay, matching: find.byType(CustomPaint)),
        )
        .firstWhere((w) => '${w.painter.runtimeType}' == '_HolePainter');
    final hole = (paint.painter! as dynamic).hole as Rect;
    // 대상은 앱 안에서 (40, 120)에 60×30. 강조는 둘레 4씩 넓다.
    expect(hole.left, closeTo(36, 0.5));
    expect(hole.top, closeTo(116, 0.5));
    expect(hole.width, closeTo(68, 0.5));
    expect(hole.height, closeTo(38, 0.5));
    // 창에서 보면 강조가 대상을 감싼다
    final target = t.getRect(find.byKey(const ValueKey('target')));
    final stage = t.getRect(overlay);
    final holeInWindow = Rect.fromLTWH(
      stage.left + hole.left * 0.8,
      stage.top + hole.top * 0.8,
      hole.width * 0.8,
      hole.height * 0.8,
    );
    expect(holeInWindow.contains(target.topLeft), isTrue);
    expect(holeInWindow.contains(target.bottomRight), isTrue);
    // 설명 상자는 대상 바로 아래
    final tip = t.getRect(find.byKey(const ValueKey('coach_tip_a')));
    expect(tip.top, greaterThanOrEqualTo(target.bottom));
    expect(tip.top - target.bottom, lessThan(20));
    expect(t.takeException(), isNull);
  });
}
