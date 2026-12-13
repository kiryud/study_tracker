// 기능: 입력칸: 한글 조합 중 밑줄 없음, 모든 입력칸은 AppTextEditingController
// 근거: CLAUDE.md:49, spec/decisions.md:42
// 옮기기 전: test/app_text_controller_af_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AF: 한글 조합 중 밑줄 없음. 모든 입력칸은 AppTextEditingController.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/ui/widget/common/app_text_controller.dart';

/// [span]과 그 아래 모든 글자 조각의 꾸밈
Iterable<TextDecoration?> _decorations(InlineSpan span) sync* {
  yield span.style?.decoration;
  if (span is TextSpan) {
    for (final c in span.children ?? const <InlineSpan>[]) {
      yield* _decorations(c);
    }
  }
}

bool _underlined(InlineSpan span) => _decorations(
  span,
).any((d) => d != null && d.contains(TextDecoration.underline));

const _composing = TextEditingValue(
  text: '한글 입력',
  selection: TextSelection.collapsed(offset: 5),
  composing: TextRange(start: 3, end: 5),
);

void main() {
  testWidgets('조합 중인 구간이 있어도 밑줄 없이 그린다(글자는 그대로)', (t) async {
    late BuildContext ctx;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox();
          },
        ),
      ),
    );
    final base = TextEditingController.fromValue(_composing);
    final app = AppTextEditingController.fromValue(_composing);
    addTearDown(base.dispose);
    addTearDown(app.dispose);
    // 기본 컨트롤러는 조합 구간에 밑줄(비교용)
    expect(
      _underlined(base.buildTextSpan(context: ctx, withComposing: true)),
      isTrue,
    );
    final span = app.buildTextSpan(context: ctx, withComposing: true);
    expect(_underlined(span), isFalse);
    expect(span.toPlainText(), '한글 입력');
    // 조합 범위 값 자체는 그대로(IME 조합은 건드리지 않음)
    expect(app.value.composing, const TextRange(start: 3, end: 5));
  });

  testWidgets('입력칸에 그려진 글자에도 밑줄 없음', (t) async {
    final app = AppTextEditingController.fromValue(_composing);
    addTearDown(app.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TextField(controller: app, autofocus: true)),
      ),
    );
    await t.pump();
    final editable = t.widget<EditableText>(find.byType(EditableText));
    final state = t.state<EditableTextState>(find.byType(EditableText));
    expect(
      _underlined(
        editable.controller.buildTextSpan(
          context: state.context,
          withComposing: true,
        ),
      ),
      isFalse,
    );
  });

  test('lib의 입력칸은 모두 AppTextEditingController를 쓴다', () {
    final own = 'lib/ui/widget/common/app_text_controller.dart';
    final plain = RegExp(r'(?<![A-Za-z_])TextEditingController(\.\w+)?\(');
    final field = RegExp(r'\b(TextField|TextFormField)\(');
    final bad = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final path = f.path.replaceAll('\\', '/');
      final s = f.readAsStringSync();
      if (path != own && plain.hasMatch(s)) bad.add('$path: 기본 컨트롤러 생성');
      for (final m in field.allMatches(s)) {
        // 짝 괄호까지가 그 입력칸의 인자
        var i = m.end, depth = 1;
        while (depth > 0 && i < s.length) {
          if (s[i] == '(') depth++;
          if (s[i] == ')') depth--;
          i++;
        }
        if (!s.substring(m.end, i).contains('controller:')) {
          final line = '\n'.allMatches(s.substring(0, m.start)).length + 1;
          bad.add('$path:$line: controller 없는 ${m.group(1)}');
        }
      }
    }
    expect(bad, isEmpty);
  });
}
