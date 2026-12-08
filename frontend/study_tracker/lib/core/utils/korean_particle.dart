/// 낱말 뒤 조사 고르기(받침 있음/없음). 문구 속 이름은 데이터라 받침을 미리
/// 알 수 없어 여기서 고른다.
library;

/// 숫자를 읽을 때 받침: 0 영·1 일·3 삼·6 육·7 칠·8 팔(나머지는 없음)
const _digitFinal = {
  '0': _ng,
  '1': _rieul,
  '3': _m,
  '6': _g,
  '7': _rieul,
  '8': _rieul,
};
const _g = 1, _rieul = 8, _m = 16, _ng = 21;

/// 마지막 글자 받침 번호(0 = 없음). 한글·숫자가 아니면 0.
int _finalOf(String word) {
  final w = word.trimRight();
  if (w.isEmpty) return 0;
  final last = w.substring(w.length - 1);
  final code = last.codeUnitAt(0);
  if (code >= 0xAC00 && code <= 0xD7A3) return (code - 0xAC00) % 28;
  return _digitFinal[last] ?? 0;
}

/// 목적격: 받침 있으면 '을', 없으면 '를'
String objectParticle(String word) => _finalOf(word) == 0 ? '를' : '을';

/// 방향(으)로: 받침이 없거나 ㄹ이면 '로', 그 밖은 '으로'
String directionParticle(String word) {
  final f = _finalOf(word);
  return f == 0 || f == _rieul ? '로' : '으로';
}
