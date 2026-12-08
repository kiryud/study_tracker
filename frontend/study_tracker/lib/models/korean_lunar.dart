// 한국 음력(issues_1208 L-3). 연도 표 없이 천문 계산으로 음력 달의 시작을
// 구한다. 범위 제한이 없다.
//
// 근거·방법
// - 합삭(새달) 순간: J. Meeus, "Astronomical Algorithms" 2판 49장(주기항 25개 +
//   행성 보정 14개). 1980–2020년에서 실제 값과 몇십 초 안.
// - 태양 황경: 같은 책 25장 저정밀식(겉보기 황경, 약 0.01°).
// - 역표시(TT)와 세계시(UT)의 차 ΔT: Espenak·Meeus 다항식(NASA 일식 자료).
// - 날짜는 한국 표준시(UTC+9) 0시 기준. 한국 음력은 이 시간대로 합삭일과
//   중기일을 정한다(중국 음력과 가끔 하루 다른 까닭).
// - 달 번호: 동지(황경 270°)가 든 달이 11월. 앞뒤 동지 사이에 합삭이 13번이면
//   그 사이 첫 번째 '중기(황경 30°의 배수)가 없는 달'이 윤달.
import 'dart:math' as math;

import '../core/utils/study_date_utils.dart';

/// 음력 [year]년 1·4·8월 초하루의 하루 번호(StudyDateUtils 기준). 설날·부처님
/// 오신날·추석 계산에 쓴다.
class LunarYearStarts {
  const LunarYearStarts({
    required this.month1,
    required this.month4,
    required this.month8,
  });

  final int month1;
  final int month4;
  final int month8;
}

class KoreanLunar {
  const KoreanLunar._();

  static final _cache = <int, LunarYearStarts>{};

  /// 음력 [year]년(양력 [year]년 안에 설날이 드는 해)의 1·4·8월 초하루
  static LunarYearStarts startsOf(int year) => _cache[year] ??= _compute(year);

  static LunarYearStarts _compute(int year) {
    final ws1 = _kstDay(_solarTermJde(270, year - 1));
    final ws2 = _kstDay(_solarTermJde(270, year));
    // 앞 동지 무렵부터 합삭을 넉넉히(15개) 구한다
    final k0 = ((_solarTermJde(270, year - 1) - 2451550.09766) / 29.530588861)
        .floor();
    final moons = [
      for (var k = k0 - 1; k <= k0 + 15; k++) _kstDay(_newMoonJde(k)),
    ];
    final a = moons.lastIndexWhere((d) => d <= ws1);
    final b = moons.lastIndexWhere((d) => d <= ws2);
    assert(a >= 0 && b > a, '동지 앞 합삭을 찾지 못함: $year');
    // 두 동지 사이 중기(황경 270°, 300°, … , 다음 270°)가 드는 날
    final principal = [
      for (var j = 0; j <= 12; j++)
        _kstDay(
          _solarTermJde((270 + 30 * j) % 360, year - 1 + (j >= 3 ? 1 : 0)),
        ),
    ];
    final leapYear = b - a == 13;
    var leapFound = false;
    var month = 11;
    final starts = <int, int>{};
    for (var i = a; i < b; i++) {
      final s = moons[i], e = moons[i + 1];
      final noPrincipal = !principal.any((d) => d >= s && d < e);
      if (i > a) {
        if (leapYear && !leapFound && noPrincipal) {
          leapFound = true; // 윤달: 앞 달 번호를 그대로 쓴다
          continue;
        }
        month = month % 12 + 1;
      }
      starts.putIfAbsent(month, () => s);
    }
    return LunarYearStarts(
      month1: starts[1]!,
      month4: starts[4]!,
      month8: starts[8]!,
    );
  }

  // ── 날짜 변환 ──

  static double _jdOfEpochMs(int ms) => ms / 86400000 + 2440587.5;

  /// 하루 번호 0의 날 번호(율리우스일 + 0.5 내림)
  static final int _epochDayNumber =
      (_jdOfEpochMs(StudyDateUtils.epochMondayUtc.millisecondsSinceEpoch) + 0.5)
          .floor();

  /// 역표시 [jde] 순간이 한국 표준시로 든 날의 하루 번호
  static int _kstDay(double jde) {
    final jdUt = jde - _deltaTSeconds(jde) / 86400;
    return (jdUt + 0.5 + 9 / 24).floor() - _epochDayNumber;
  }

  /// ΔT(초). Espenak·Meeus(2006) 다항식.
  static double _deltaTSeconds(double jde) {
    final y = 2000 + (jde - 2451545.0) / 365.25;
    if (y >= 2005 && y < 2050) {
      final t = y - 2000;
      return 62.92 + 0.32217 * t + 0.005589 * t * t;
    }
    if (y >= 1986 && y < 2005) {
      final t = y - 2000;
      return 63.86 +
          0.3345 * t -
          0.060374 * t * t +
          0.0017275 * t * t * t +
          0.000651814 * math.pow(t, 4) +
          0.00002373599 * math.pow(t, 5);
    }
    final u = (y - 1820) / 100;
    if (y >= 2050 && y < 2150) return -20 + 32 * u * u - 0.5628 * (2150 - y);
    if (y >= 1961 && y < 1986) {
      final t = y - 1975;
      return 45.45 + 1.067 * t - t * t / 260 - t * t * t / 718;
    }
    return -20 + 32 * u * u;
  }

  // ── 태양 황경과 절기 ──

  static double _rad(double deg) => deg * math.pi / 180;

  static double _norm(double deg) => ((deg % 360) + 360) % 360;

  /// 역표시 [jde]의 태양 겉보기 황경(도)
  static double _sunLongitude(double jde) {
    final t = (jde - 2451545.0) / 36525;
    final l0 = 280.46646 + 36000.76983 * t + 0.0003032 * t * t;
    final m = _rad(357.52911 + 35999.05029 * t - 0.0001537 * t * t);
    final c =
        (1.914602 - 0.004817 * t - 0.000014 * t * t) * math.sin(m) +
        (0.019993 - 0.000101 * t) * math.sin(2 * m) +
        0.000289 * math.sin(3 * m);
    final omega = _rad(125.04 - 1934.136 * t);
    return _norm(l0 + c - 0.00569 - 0.00478 * math.sin(omega));
  }

  /// 양력 [year]년에 태양 황경이 [deg]가 되는 순간(역표시). 270°는 그해 12월
  /// 동지, 0°는 3월 춘분.
  static double _solarTermJde(int deg, int year) {
    // 춘분(0°)이 3월 20일 무렵, 하루에 약 0.9856°
    var jde =
        2451545.0 +
        (year - 2000) * 365.2422 +
        79 +
        _norm(deg.toDouble()) / 360 * 365.2422;
    for (var i = 0; i < 8; i++) {
      var diff = deg - _sunLongitude(jde);
      diff = ((diff + 180) % 360 + 360) % 360 - 180;
      jde += diff / 360 * 365.2422;
      if (diff.abs() < 1e-7) break;
    }
    return jde;
  }

  // ── 합삭 (Meeus 49장) ──

  static double _newMoonJde(int k) {
    final kk = k.toDouble();
    final t = kk / 1236.85;
    final t2 = t * t, t3 = t2 * t, t4 = t3 * t;
    var jde =
        2451550.09766 +
        29.530588861 * kk +
        0.00015437 * t2 -
        0.000000150 * t3 +
        0.00000000073 * t4;
    final e = 1 - 0.002516 * t - 0.0000074 * t2;
    final m = _rad(
      2.5534 + 29.10535670 * kk - 0.0000014 * t2 - 0.00000011 * t3,
    );
    final mp = _rad(
      201.5643 +
          385.81693528 * kk +
          0.0107582 * t2 +
          0.00001238 * t3 -
          0.000000058 * t4,
    );
    final f = _rad(
      160.7108 +
          390.67050284 * kk -
          0.0016118 * t2 -
          0.00000227 * t3 +
          0.000000011 * t4,
    );
    final om = _rad(
      124.7746 - 1.56375588 * kk + 0.0020672 * t2 + 0.00000215 * t3,
    );
    double s(double x) => math.sin(x);
    jde +=
        -0.40720 * s(mp) +
        0.17241 * e * s(m) +
        0.01608 * s(2 * mp) +
        0.01039 * s(2 * f) +
        0.00739 * e * s(mp - m) -
        0.00514 * e * s(mp + m) +
        0.00208 * e * e * s(2 * m) -
        0.00111 * s(mp - 2 * f) -
        0.00057 * s(mp + 2 * f) +
        0.00056 * e * s(2 * mp + m) -
        0.00042 * s(3 * mp) +
        0.00042 * e * s(m + 2 * f) +
        0.00038 * e * s(m - 2 * f) -
        0.00024 * e * s(2 * mp - m) -
        0.00017 * s(om) -
        0.00007 * s(mp + 2 * m) +
        0.00004 * s(2 * mp - 2 * f) +
        0.00004 * s(3 * m) +
        0.00003 * s(mp + m - 2 * f) +
        0.00003 * s(2 * mp + 2 * f) -
        0.00003 * s(mp + m + 2 * f) +
        0.00003 * s(mp - m + 2 * f) -
        0.00002 * s(mp - m - 2 * f) -
        0.00002 * s(3 * mp + m) +
        0.00002 * s(4 * mp);
    // 행성 보정
    const planet = [
      (299.77, 0.107408, 0.000325),
      (251.88, 0.016321, 0.000165),
      (251.83, 26.651886, 0.000164),
      (349.42, 36.412478, 0.000126),
      (84.66, 18.206239, 0.000110),
      (141.74, 53.303771, 0.000062),
      (207.14, 2.453732, 0.000060),
      (154.84, 7.306860, 0.000056),
      (34.52, 27.261239, 0.000047),
      (207.19, 0.121824, 0.000042),
      (291.34, 1.844379, 0.000040),
      (161.72, 24.198154, 0.000037),
      (239.56, 25.513099, 0.000035),
      (331.55, 3.592518, 0.000023),
    ];
    for (final (i, (a0, a1, coef)) in planet.indexed) {
      final arg = a0 + a1 * kk - (i == 0 ? 0.009173 * t2 : 0);
      jde += coef * math.sin(_rad(arg));
    }
    return jde;
  }
}
