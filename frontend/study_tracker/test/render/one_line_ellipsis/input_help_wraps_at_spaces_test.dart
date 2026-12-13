// 기능: 입력 화면 공통 틀: 버튼 고정, 줄바꿈
// 근거: 근거 못 찾음
// 옮기기 전: test/reminder_input_u_test.dart
//
// 옮기기 전 머리말:
// issues_1208 U: 리마인더 추가 화면(투두·루틴·복습)과 입력 화면 공통 틀
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/widget/common/allow_wrap.dart';

import '../../flutter_test_config.dart';

void main() {
  tearDown(resetTestClock);

  group('공통 틀', () {
    testWidgets('설명 문장은 띄어쓰기에서만 줄이 바뀐다', (t) async {
      const text = '지금 등록하면 복습 간격마다 다시 알려 드려요. 내가 보고 알아볼 수 있으면 무엇이든 괜찮아요.';
      for (final w in const [120.0, 160.0, 200.0, 260.0]) {
        await t.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox(
                width: w,
                child: const AllowWrap(
                  child: Text(text, style: TextStyle(fontSize: 14)),
                ),
              ),
            ),
          ),
        );
        expect(find.text(text), findsOneWidget, reason: '찾기는 원래 글자로');
        final p = t.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byType(AllowWrap),
            matching: find.byType(RichText),
          ),
        );
        // 그려진 글자 그대로 같은 폭에 다시 배치해 줄 경계를 본다
        final tp = TextPainter(
          text: p.text,
          textDirection: TextDirection.ltr,
          textScaler: p.textScaler,
        )..layout(maxWidth: p.size.width);
        addTearDown(tp.dispose);
        final plain = p.text.toPlainText();
        final metrics = tp.computeLineMetrics();
        final lines = metrics.length - 1;
        for (final m in metrics.take(lines)) {
          final start = tp
              .getPositionForOffset(Offset(1, m.baseline - m.ascent + 1))
              .offset;
          final end = tp.getLineBoundary(TextPosition(offset: start)).end;
          // 줄 끝 앞이나 다음 줄 첫 글자가 띄어쓰기
          final before = plain[end - 1];
          final after = plain[end];
          expect(
            before == ' ' || after == ' ',
            isTrue,
            reason: 'w=$w 줄 ${m.lineNumber}: "$before|$after"',
          );
        }
        expect(lines, greaterThan(0), reason: 'w=$w에서 여러 줄');
      }
    });
  });
}
