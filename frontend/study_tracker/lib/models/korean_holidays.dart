// 한국 공휴일·대체공휴일 계산(issues_1208 L-3). 연도별 표 없이 규칙으로
// 계산한다. 공휴일 규칙은 이 파일 한 곳에만 둔다.
//
// 근거: 「관공서의 공휴일에 관한 규정」(대통령령)
// - 제2조 공휴일: 국경일 중 3·1절, 광복절, 개천절, 한글날 / 1월 1일 / 설날 전날·
//   설날·다음 날(음력 12월 말일·1월 1·2일) / 부처님오신날(음력 4월 8일) /
//   5월 5일 어린이날 / 6월 6일 현충일 / 추석 전날·추석·다음 날(음력 8월 14·15·
//   16일) / 12월 25일 기독탄신일.
// - 제3조 대체공휴일:
//   · 설날·추석 연휴가 일요일이나 다른 공휴일과 겹치면 연휴 다음의 첫 번째
//     비공휴일. 2014-01-01 시행(2013-11-05 개정).
//   · 어린이날이 토·일요일이나 다른 공휴일과 겹치면 그다음 첫 번째 비공휴일.
//     2014-01-01 시행(설·추석과 함께).
//   · 3·1절, 광복절, 개천절, 한글날: 2021-08-04 시행(2021-07-07 「공휴일에 관한
//     법률」 제정). 첫 적용 2021-08-16(광복절).
//   · 부처님오신날, 기독탄신일: 2023-05-04 시행. 첫 적용 2023-05-29.
//   · 1월 1일, 현충일은 대체공휴일이 없다.
// - 비공휴일: 공휴일(일요일 포함)이 아니고 토요일도 아닌 날.
// - 정부가 따로 정하는 임시공휴일·선거일은 계산하지 않는다(외부 자료로 미룸).
// - 공휴일이 된 해(현재 규정 기준): 한글날은 1991–2012년에 공휴일이 아니었다
//   (2013년부터 다시). 설날 3일 연휴는 1989년, 추석 3일 연휴는 1989년부터.
//   1월 1일 하루만 공휴일인 것은 1999년부터(그 전엔 1월 2일도). 그 밖의
//   역사적 변경은 다루지 않는다.
import 'korean_lunar.dart';
import 'red_days.dart';
import '../core/utils/study_date_utils.dart';

/// 공휴일 하나(대체공휴일 포함)
typedef KoreanHoliday = ({int day, String name, HolidayKind kind});

/// 대체공휴일을 주는 방식
enum _SubRule {
  /// 대체 없음(1월 1일, 현충일)
  none,

  /// 일요일이나 다른 공휴일과 겹치면(설날·추석 연휴)
  sundayOrHoliday,

  /// 토·일요일이나 다른 공휴일과 겹치면
  weekendOrHoliday,
}

/// 기본 공휴일 하나. [period]가 같은 것은 한 연휴(대체일은 연휴 다음부터 찾음).
typedef _Base = ({
  int day,
  String name,
  _SubRule rule,
  int? subSinceDay,
  int period,
});

class KoreanHolidays {
  const KoreanHolidays._();

  static final _cache = <int, Map<int, KoreanHoliday>>{};

  static int _d(int y, int m, int d) =>
      StudyDateUtils.dayIndexFromDate(DateTime.utc(y, m, d));

  /// 대체공휴일 시행일
  static final _sub2014 = _d(2014, 1, 1);
  static final _sub2021 = _d(2021, 8, 4);
  static final _sub2023 = _d(2023, 5, 4);

  /// 하루 [day]의 공휴일(없으면 null). 같은 날 겹친 공휴일은 이름이 ', '로 이어진다.
  static KoreanHoliday? of(int day) {
    final year = StudyDateUtils.dateFromDayIndex(day).year;
    return yearOf(year)[day];
  }

  /// 하루 [day]의 공휴일 종류
  static HolidayKind? kindOf(int day) => of(day)?.kind;

  /// 양력 [year]년의 공휴일(하루 번호 → 공휴일)
  static Map<int, KoreanHoliday> yearOf(int year) =>
      _cache[year] ??= _compute(year);

  static List<_Base> _bases(int year) {
    _Base fixed(int m, int d, String name, _SubRule rule, int? since) => (
      day: _d(year, m, d),
      name: name,
      rule: rule,
      subSinceDay: since,
      period: m * 100 + d,
    );
    final lunar = KoreanLunar.startsOf(year);
    final seol = lunar.month1;
    final chuseok = lunar.month8 + 14;
    return [
      fixed(1, 1, '신정', .none, null),
      if (year < 1999) fixed(1, 2, '신정', .none, null),
      fixed(3, 1, '3·1절', .weekendOrHoliday, _sub2021),
      fixed(5, 5, '어린이날', .weekendOrHoliday, _sub2014),
      fixed(6, 6, '현충일', .none, null),
      fixed(8, 15, '광복절', .weekendOrHoliday, _sub2021),
      fixed(10, 3, '개천절', .weekendOrHoliday, _sub2021),
      if (year < 1991 || year >= 2013)
        fixed(10, 9, '한글날', .weekendOrHoliday, _sub2021),
      fixed(12, 25, '성탄절', .weekendOrHoliday, _sub2023),
      for (final (k, name) in const [(-1, '설날 연휴'), (0, '설날'), (1, '설날 연휴')])
        if (k == 0 || year >= 1989)
          (
            day: seol + k,
            name: name,
            rule: _SubRule.sundayOrHoliday,
            subSinceDay: _sub2014,
            period: 1,
          ),
      (
        day: lunar.month4 + 7,
        name: '부처님오신날',
        rule: _SubRule.weekendOrHoliday,
        subSinceDay: _sub2023,
        period: 2,
      ),
      for (final (k, name) in const [(-1, '추석 연휴'), (0, '추석'), (1, '추석 연휴')])
        if (k == 0 || year >= 1989)
          (
            day: chuseok + k,
            name: name,
            rule: _SubRule.sundayOrHoliday,
            subSinceDay: _sub2014,
            period: 3,
          ),
    ];
  }

  /// 요일 번호(0=월 … 6=일)
  static int _wd(int day) => day % 7;

  /// [rule]에서 그 요일이 겹침인가
  static bool _weekdayBlocks(_SubRule rule, int day) => switch (rule) {
    .none => false,
    .sundayOrHoliday => _wd(day) == 6,
    .weekendOrHoliday => _wd(day) >= 5,
  };

  static Map<int, KoreanHoliday> _compute(int year) {
    final bases = _bases(year)..sort((a, b) => a.day.compareTo(b.day));
    final out = <int, KoreanHoliday>{};
    // 같은 날 겹친 공휴일은 이름을 ', '로 잇는다
    for (final b in bases) {
      final prev = out[b.day];
      out[b.day] = (
        day: b.day,
        name: prev == null ? b.name : '${prev.name}, ${b.name}',
        kind: HolidayKind.holiday,
      );
    }
    bool taken(int d) => out.containsKey(d) || _wd(d) >= 5;
    // 같은 날 겹친 공휴일마다: 그날을 차지할 하나를 고르고(대체가 없는 것
    // 먼저), 나머지 중 대체 대상은 대체일을 받는다. 요일이 겹치면 그 날을
    // 차지해도 대체 대상.
    final byDay = <int, List<_Base>>{};
    for (final b in bases) {
      byDay.putIfAbsent(b.day, () => []).add(b);
    }
    bool eligible(_Base b) =>
        b.rule != .none && b.subSinceDay != null && b.day >= b.subSinceDay!;
    final needSub = <_Base>[];
    for (final MapEntry(key: day, value: hs) in byDay.entries) {
      final host =
          hs.where((h) => !eligible(h)).firstOrNull ??
          hs.where((h) => !_weekdayBlocks(h.rule, day)).firstOrNull;
      for (final h in hs) {
        if (!eligible(h)) continue;
        if (identical(h, host) && !_weekdayBlocks(h.rule, day)) continue;
        needSub.add(h);
      }
    }
    needSub.sort((a, b) => a.day.compareTo(b.day));
    for (final h in needSub) {
      // 연휴면 연휴 마지막 날 다음부터
      final last = bases
          .where((x) => x.period == h.period)
          .fold(h.day, (m, x) => x.day > m ? x.day : m);
      var d = last + 1;
      while (taken(d)) {
        d++;
      }
      out[d] = (day: d, name: '대체공휴일(${h.name})', kind: HolidayKind.substitute);
    }
    return out;
  }
}
