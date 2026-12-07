import 'dart:convert';

/// 글자의 지문: 같은 글자면 늘 같은 값(기기·실행·웹과 상관없이). 내용이
/// 바뀌었는지 알아보는 데만 쓴다(보안용 아님). 길이와 32비트 FNV-1a.
String fingerprintOf(String text) {
  final bytes = utf8.encode(text);
  var h = 0x811c9dc5;
  for (final b in bytes) {
    h ^= b;
    // h * 16777619 (= 2^24 + 403) mod 2^32. 웹의 53비트 정수에서도 넘치지 않게 나눠 곱한다.
    h = (((h << 24) & 0xffffffff) + h * 403) & 0xffffffff;
  }
  return '${bytes.length}:${h.toRadixString(16).padLeft(8, '0')}';
}
