import 'package:flutter/widgets.dart';

/// 줄바꿈 허용 구역 표시.
///
/// 앱의 글자는 한 줄 + 말줄임이 원칙이다. 이 위젯 안의 글자만 여러 줄을
/// 허용한다(CLAUDE.md 규칙):
/// - 도움말·확인 창의 본문 문장
/// - 사용자가 쓴 긴 글(explain, 메모, 사유)을 보여 주는 칸
/// - 높이가 고정되지 않은 구역의 안내 문장(입력 화면 위 설명, 시트 설명,
///   나에게 맞추기 설명 상자)
/// 여러 줄 입력칸은 글자 위젯이 아니라서 따로 감쌀 필요가 없다.
///
/// 줄은 어절(띄어쓰기) 사이에서만 바꾼다(issues_1208 U-3). 한글은 글자마다
/// 줄을 바꿀 수 있어 '돼/요'처럼 끊기므로, 바로 아래 글자([Text]·
/// [Text.rich])는 어절 안 글자 사이에 줄바꿈 금지 문자를 넣어 그린다.
/// 한 줄보다 긴 어절만 어쩔 수 없이 글자 사이에서 끊긴다.
///
/// overflow 테스트는 이 위젯 밖에서 두 줄 이상 그려진 글자를 실패로 잡는다.
class AllowWrap extends StatelessWidget {
  const AllowWrap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => switch (child) {
    final Text t => _KeepWordsText(t),
    _ => child,
  };
}

/// 어절 안 글자 사이에 줄바꿈 금지 문자(U+2060)를 넣는다. 띄어쓰기·줄바꿈은
/// 그대로 두어 거기서만 줄이 바뀐다.
String keepWords(String s) {
  final out = StringBuffer();
  var prevInWord = false;
  for (final ch in s.characters) {
    final space = ch.trim().isEmpty;
    if (!space && prevInWord) out.write('⁠');
    out.write(ch);
    prevInWord = !space;
  }
  return out.toString();
}

InlineSpan _keepSpan(InlineSpan span) => switch (span) {
  TextSpan() => TextSpan(
    text: span.text == null ? null : keepWords(span.text!),
    children: span.children?.map(_keepSpan).toList(),
    style: span.style,
    recognizer: span.recognizer,
    mouseCursor: span.mouseCursor,
    onEnter: span.onEnter,
    onExit: span.onExit,
    semanticsLabel: span.semanticsLabel,
    locale: span.locale,
    spellOut: span.spellOut,
  ),
  _ => span,
};

/// 원래 글자 위젯([Text])과 같은 글자·설정을 가진 글자(찾기·의미는 원래
/// 글자). 그릴 때만 어절 단위로 줄을 바꾸는 글자로 그린다.
class _KeepWordsText extends Text {
  _KeepWordsText._plain(Text t)
    : super(
        t.data!,
        key: t.key,
        style: t.style,
        strutStyle: t.strutStyle,
        textAlign: t.textAlign,
        textDirection: t.textDirection,
        locale: t.locale,
        softWrap: t.softWrap,
        overflow: t.overflow,
        textScaler: t.textScaler,
        maxLines: t.maxLines,
        semanticsLabel: t.semanticsLabel,
        textWidthBasis: t.textWidthBasis,
        textHeightBehavior: t.textHeightBehavior,
        selectionColor: t.selectionColor,
      );

  _KeepWordsText._rich(Text t)
    : super.rich(
        t.textSpan!,
        key: t.key,
        style: t.style,
        strutStyle: t.strutStyle,
        textAlign: t.textAlign,
        textDirection: t.textDirection,
        locale: t.locale,
        softWrap: t.softWrap,
        overflow: t.overflow,
        textScaler: t.textScaler,
        maxLines: t.maxLines,
        semanticsLabel: t.semanticsLabel,
        textWidthBasis: t.textWidthBasis,
        textHeightBehavior: t.textHeightBehavior,
        selectionColor: t.selectionColor,
      );

  factory _KeepWordsText(Text t) =>
      t.data != null ? _KeepWordsText._plain(t) : _KeepWordsText._rich(t);

  // 안쪽 글자는 바꾼 글자라 찾기(원래 글자)에 걸리지 않고, 읽기(의미)는
  // 원래 글자로
  @override
  Widget build(BuildContext context) => Text.rich(
    data != null ? TextSpan(text: keepWords(data!)) : _keepSpan(textSpan!),
    style: style,
    strutStyle: strutStyle,
    textAlign: textAlign,
    textDirection: textDirection,
    locale: locale,
    softWrap: softWrap,
    overflow: overflow,
    textScaler: textScaler,
    maxLines: maxLines,
    semanticsLabel: semanticsLabel ?? data ?? textSpan!.toPlainText(),
    textWidthBasis: textWidthBasis,
    textHeightBehavior: textHeightBehavior,
    selectionColor: selectionColor,
  );
}
