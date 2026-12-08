// ∞ 보기 왼쪽 달력의 연·월 라벨 묶음(issues_1208b AI, 뼈대 설계 (최신) 456행).
// 묶음 경계는 저장하지 않고 줄의 날짜(주 단위면 줄 첫날 = 주 첫 요일)로
// 계산한다. 같은 열쇠가 이어지는 줄들이 한 묶음이다.
import '../core/utils/study_date_utils.dart';

/// 연·월 라벨 묶음 하나: 열쇠, 첫 줄, 줄 수
typedef LabelGroup = ({int key, int start, int count});

/// [day]가 속한 연(열쇠 = 연도)
int yearKeyOfDay(int day) => StudyDateUtils.dateFromDayIndex(day).year;

/// [day]가 속한 달(열쇠 = 연 × 12 + 달 − 1)
int monthKeyOfDay(int day) {
  final d = StudyDateUtils.dateFromDayIndex(day);
  return d.year * 12 + d.month - 1;
}

/// 월 열쇠의 달(1~12)
int monthOfKey(int key) => key % 12 + 1;

/// [from]~[to] 줄에 걸친 묶음들. 양 끝 묶음은 [lo]~[hi] 줄 안에서 묶음 끝까지
/// (최대 [reach]줄) 늘려, 화면 밖으로 이어지는 묶음도 제 길이를 갖게 한다.
List<LabelGroup> labelGroups(
  int Function(int row) keyOf, {
  required int from,
  required int to,
  required int lo,
  required int hi,
  int reach = 400,
}) {
  assert(lo <= from && from <= to && to <= hi, '줄 범위');
  var s = from;
  final first = keyOf(from);
  while (s > lo && from - s < reach && keyOf(s - 1) == first) {
    s--;
  }
  var e = to;
  final last = keyOf(to);
  while (e < hi && e - to < reach && keyOf(e + 1) == last) {
    e++;
  }
  final out = <LabelGroup>[];
  var start = s;
  var key = keyOf(s);
  for (var r = s + 1; r <= e + 1; r++) {
    final k = r <= e ? keyOf(r) : null;
    if (k != key) {
      out.add((key: key, start: start, count: r - start));
      if (k != null) {
        start = r;
        key = k;
      }
    }
  }
  return out;
}

/// 묶음 안 라벨의 위 자리(묶음 위 끝에서부터). 라벨은 묶음 안에서 화면 위
/// ([viewTop], 묶음과 같은 좌표)에 붙어 따라 내려가다가 묶음 끝에 닿으면
/// 함께 밀려 올라간다. 묶음이 라벨(위아래 여백 [pad] 포함)보다 짧으면 아래에
/// 붙고 위쪽이 잘린다(음수).
double stickyLabelTop({
  required double groupTop,
  required double groupHeight,
  required double viewTop,
  required double labelHeight,
  required double pad,
}) {
  final bottomAligned = groupHeight - pad - labelHeight;
  if (groupHeight < labelHeight + 2 * pad) return bottomAligned;
  return (viewTop - groupTop + pad).clamp(pad, bottomAligned);
}
