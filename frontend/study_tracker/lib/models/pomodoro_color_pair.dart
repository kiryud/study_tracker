import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';

/// 포모도로 색 쌍: 메인 = 집중, 서브 = 휴식.
/// 저장하는 것은 이름·메인·서브뿐이고 나머지 색은 계산한다.
@immutable
class PomodoroColorPair {
  const PomodoroColorPair({
    required this.id,
    required this.name,
    required this.main,
    required this.sub,
    this.builtIn = false,
  });

  final String id;
  final String name;
  final Color main;
  final Color sub;

  /// 기본 프리셋(지울 수 없음)
  final bool builtIn;

  /// 휴식 끔 2바퀴째부터 칠하는 색: 메인에 흰색을 섞는다.
  static const double secondLapWhite = 0.45;

  /// 아우라: 그 순간 원판 색에 흰색을 섞는다.
  static const double auraWhite = 0.35;

  static const _white = Color(0xFFFFFFFF);

  Color get secondLap => Color.lerp(main, _white, secondLapWhite)!;

  /// 지금 원판에 칠하는 색.
  Color activeColor({required bool isBreak, required int lap}) =>
      isBreak ? sub : (lap >= 2 ? secondLap : main);

  static Color auraOf(Color active) => Color.lerp(active, _white, auraWhite)!;

  PomodoroColorPair copyWith({String? name, Color? main, Color? sub}) =>
      PomodoroColorPair(
        id: id,
        name: name ?? this.name,
        main: main ?? this.main,
        sub: sub ?? this.sub,
        builtIn: builtIn,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'main': colorToHex(main),
    'sub': colorToHex(sub),
  };

  static PomodoroColorPair? fromJson(Map<String, dynamic> j) {
    final main = hexToColor(j['main'] as String? ?? '');
    final sub = hexToColor(j['sub'] as String? ?? '');
    final id = j['id'] as String?;
    if (main == null || sub == null || id == null) return null;
    return PomodoroColorPair(
      id: id,
      name: (j['name'] as String?) ?? '',
      main: main,
      sub: sub,
    );
  }

  /// 기본 프리셋 4개. id는 예전 저장값(tomato 등)과 같다.
  static const builtIns = <PomodoroColorPair>[
    PomodoroColorPair(
      id: 'tomato',
      name: '토마토',
      main: Color(0xFFE53935),
      sub: Color(0xFF43A047),
      builtIn: true,
    ),
    PomodoroColorPair(
      id: 'ocean',
      name: '바다',
      main: Color(0xFF1E88E5),
      sub: Color(0xFFF6BF26),
      builtIn: true,
    ),
    PomodoroColorPair(
      id: 'forest',
      name: '숲',
      main: Color(0xFF2E7D32),
      sub: Color(0xFF4FC3F7),
      builtIn: true,
    ),
    PomodoroColorPair(
      id: 'grape',
      name: '포도',
      main: Color(0xFF8E24AA),
      sub: Color(0xFF7CB342),
      builtIn: true,
    ),
  ];
}

/// '#RRGGBB'
String colorToHex(Color c) {
  final v = c.toARGB32() & 0xFFFFFF;
  return '#${v.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// '#RRGGBB' 또는 'RRGGBB'. 형식이 틀리면 null.
Color? hexToColor(String hex) {
  final s = hex.trim().replaceFirst('#', '');
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(s)) return null;
  return Color(0xFF000000 | int.parse(s, radix: 16));
}
