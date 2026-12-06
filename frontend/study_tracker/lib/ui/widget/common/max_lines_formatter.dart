import 'package:flutter/services.dart';

/// 동기부여 문구 최대 줄 수.
const int kMotivationMaxLines = 3;

/// 줄 수가 [maxLines]를 넘으면 앞에서부터 [maxLines]줄만 남긴다.
class MaxLinesInputFormatter extends TextInputFormatter {
  const MaxLinesInputFormatter({this.maxLines = kMotivationMaxLines});

  final int maxLines;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final lines = '\n'.allMatches(newValue.text).length + 1;
    if (lines <= maxLines) return newValue;
    final text = limitLines(newValue.text, maxLines: maxLines);
    final offset = newValue.selection.baseOffset.clamp(0, text.length);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}

/// 저장 전에 앞에서부터 [maxLines]줄만 남긴다.
String limitLines(String text, {int maxLines = kMotivationMaxLines}) =>
    text.split('\n').take(maxLines).join('\n');
