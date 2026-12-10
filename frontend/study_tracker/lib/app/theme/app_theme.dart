import 'package:flutter/material.dart';

import 'selection_style.dart';
import '../../models/area_color.dart' show colorPaletteHex;

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.surf,
    required this.surf2,
    required this.ink,
    required this.mute,
    required this.faint,
    required this.line,
    required this.pri,
    required this.priC,
    required this.priText,
    required this.sel,
    required this.onPri,
    required this.amber,
    required this.amberC,
    required this.need,
    required this.reason,
    required this.reasonC,
    required this.ok,
    required this.rec,
    required this.rest,
    required this.redDay,
    required this.satDay,
    required this.measuring,
    required this.anchorDot,
  });

  final Color bg;
  final Color surf;
  final Color surf2;
  final Color ink;
  final Color mute;
  final Color faint;
  final Color line;
  final Color pri;
  final Color priC;

  /// 프라임을 글자·아이콘 색으로 쓸 때(흰 바탕 위에서 조금 더 진하게).
  /// 배경 칠하기·내비 선택 표시는 [pri] 그대로.
  final Color priText;
  final Color sel;
  final Color onPri;
  final Color amber;
  final Color amberC;
  final Color need;
  final Color reason;

  /// 사유 기간을 덮는 칸 바탕(∞ 특이사항 열과 같은 농도)
  Color get reasonCover => reason.withValues(alpha: 0.24);
  final Color reasonC;
  final Color ok;
  final Color rec;

  /// 쉬는 시간(시험 타이머 쉬는 시간 진행 막대 등)
  final Color rest;

  /// 빨간 날(일요일·공휴일 등) 날짜 글자. 플래너 디자인 설정에서 고른 날만.
  final Color redDay;

  /// 토요일 날짜 글자 기본 색(파랑, issues_1208b AT-1)
  final Color satDay;

  /// 측정 중 표시 점(대시보드 '오늘 공부 시간' 등, issues_1208b AV)
  final Color measuring;

  /// ∞ 보기 오늘 기준 줄 점(노란 점, issues_1208b AV)
  final Color anchorDot;

  /// 앱 프라임 컬러(라이트·다크 공통). 여기 한 곳만 바꾸면 된다.
  /// 청록 #50BCDF. 내비 선택 표시(배경 + 흰 글자)도 이 색 그대로 쓴다.
  static const primaryColor = Color(0xFF50BCDF);

  /// 프라임의 연한 배경(같은 청록 계열). 라이트·다크 각각.
  static const primaryContainerLight = Color(0xFFDDF2F9);
  static const primaryContainerDark = Color(0xFF163A48);

  /// 라이트 테마에서 프라임을 글자·아이콘으로 쓸 때의 조금 진한 청록
  /// (흰 바탕 대비 2.19 → 3.07). 다크는 프라임 그대로(8.3:1).
  static const primaryTextLight = Color(0xFF249FC6);

  /// 프라임 위 글자·아이콘 색(선택된 내비 등)
  static const onPrimaryColor = Color(0xFFFFFFFF);

  static const light = AppColors(
    bg: Color(0xFFFFFFFF),
    surf: Color(0xFFF4F5F8),
    surf2: Color(0xFFEAECF1),
    ink: Color(0xFF16181D),
    mute: Color(0xFF5B616E),
    faint: Color(0xFF8A909C),
    line: Color(0xFFDDE0E6),
    pri: primaryColor,
    priC: primaryContainerLight,
    priText: primaryTextLight,
    sel: Color(0xFF7CC8F2),
    onPri: onPrimaryColor,
    amber: Color(0xFFA86200),
    amberC: Color(0xFFFFF2DC),
    need: Color(0xFFC62828),
    reason: Color(0xFFA4A9B3),
    reasonC: Color(0xFFEEF0F3),
    ok: Color(0xFF18804F),
    rec: Color(0xFF1D6F52),
    rest: Color(0xFF26A69A),
    redDay: Color(0xFFD32F2F),
    satDay: Color(0xFF2F63D8),
    measuring: Color(0xFFE53935),
    anchorDot: Color(0xFFF7C600),
  );

  static const dark = AppColors(
    bg: Color(0xFF14161B),
    surf: Color(0xFF1B1E25),
    surf2: Color(0xFF252932),
    ink: Color(0xFFE9EBF1),
    mute: Color(0xFF9BA2B0),
    faint: Color(0xFF6F7684),
    line: Color(0xFF2C313B),
    pri: primaryColor,
    priC: primaryContainerDark,
    priText: primaryColor,
    sel: Color(0xFF7CC8F2),
    onPri: onPrimaryColor,
    amber: Color(0xFFF2B24C),
    amberC: Color(0xFF3A2B10),
    need: Color(0xFFFF8A80),
    reason: Color(0xFF59606E),
    reasonC: Color(0xFF22252C),
    ok: Color(0xFF5FD39A),
    rec: Color(0xFF6FD0A6),
    rest: Color(0xFF4DB6AC),
    redDay: Color(0xFFFF7A7A),
    satDay: Color(0xFF7FA7FF),
    measuring: Color(0xFFFF6E6A),
    anchorDot: Color(0xFFFFD54F),
  );

  /// 영역 루트에 색이 없을 때 쓰는 기본 영역 색
  static const areaFallback = Color(0xFF556070);

  /// 영역·노드 색 팔레트(#RRGGBB, issues_1208b AG). 색 고르기 줄은 이 순서로
  /// 보이고, 고르지 않은 새 영역은 이 중 다른 영역과 겹치지 않는 색을 받는다.
  static const areaPaletteHex = colorPaletteHex;

  static Color parseHex(String hex) {
    final cleaned = hex.replaceFirst('#', '');
    if (cleaned.length == 6) {
      return Color(int.parse('FF$cleaned', radix: 16));
    }
    if (cleaned.length == 8) {
      return Color(int.parse(cleaned, radix: 16));
    }
    return primaryColor;
  }

  @override
  AppColors copyWith({
    Color? bg,
    Color? surf,
    Color? surf2,
    Color? ink,
    Color? mute,
    Color? faint,
    Color? line,
    Color? pri,
    Color? priC,
    Color? priText,
    Color? sel,
    Color? onPri,
    Color? amber,
    Color? amberC,
    Color? need,
    Color? reason,
    Color? reasonC,
    Color? ok,
    Color? rec,
    Color? rest,
    Color? redDay,
    Color? satDay,
    Color? measuring,
    Color? anchorDot,
  }) {
    return AppColors(
      bg: bg ?? this.bg,
      surf: surf ?? this.surf,
      surf2: surf2 ?? this.surf2,
      ink: ink ?? this.ink,
      mute: mute ?? this.mute,
      faint: faint ?? this.faint,
      line: line ?? this.line,
      pri: pri ?? this.pri,
      priC: priC ?? this.priC,
      priText: priText ?? this.priText,
      sel: sel ?? this.sel,
      onPri: onPri ?? this.onPri,
      amber: amber ?? this.amber,
      amberC: amberC ?? this.amberC,
      need: need ?? this.need,
      reason: reason ?? this.reason,
      reasonC: reasonC ?? this.reasonC,
      ok: ok ?? this.ok,
      rec: rec ?? this.rec,
      rest: rest ?? this.rest,
      redDay: redDay ?? this.redDay,
      satDay: satDay ?? this.satDay,
      measuring: measuring ?? this.measuring,
      anchorDot: anchorDot ?? this.anchorDot,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      bg: Color.lerp(bg, other.bg, t)!,
      surf: Color.lerp(surf, other.surf, t)!,
      surf2: Color.lerp(surf2, other.surf2, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      mute: Color.lerp(mute, other.mute, t)!,
      faint: Color.lerp(faint, other.faint, t)!,
      line: Color.lerp(line, other.line, t)!,
      pri: Color.lerp(pri, other.pri, t)!,
      priC: Color.lerp(priC, other.priC, t)!,
      priText: Color.lerp(priText, other.priText, t)!,
      sel: Color.lerp(sel, other.sel, t)!,
      onPri: Color.lerp(onPri, other.onPri, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      amberC: Color.lerp(amberC, other.amberC, t)!,
      need: Color.lerp(need, other.need, t)!,
      reason: Color.lerp(reason, other.reason, t)!,
      reasonC: Color.lerp(reasonC, other.reasonC, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      rec: Color.lerp(rec, other.rec, t)!,
      rest: Color.lerp(rest, other.rest, t)!,
      redDay: Color.lerp(redDay, other.redDay, t)!,
      satDay: Color.lerp(satDay, other.satDay, t)!,
      measuring: Color.lerp(measuring, other.measuring, t)!,
      anchorDot: Color.lerp(anchorDot, other.anchorDot, t)!,
    );
  }
}

class AppTheme {
  const AppTheme._();

  /// 모든 스위치(SwitchListTile 포함): 켜짐은 체크, 꺼짐은 X 아이콘.
  static final _switchTheme = SwitchThemeData(
    thumbIcon: WidgetStateProperty.resolveWith(
      (states) => Icon(
        states.contains(WidgetState.selected) ? Icons.check : Icons.close,
      ),
    ),
  );

  // 그림자 없음(issues_1208b BH): Flutter가 기본으로 붙이는 그림자(떠 있는 버튼,
  // 대화상자, 드롭다운·팝업 메뉴, 아래 시트, 스낵바, 카드)를 앱 테마 한 곳에서 끈다.
  // 사용자 말(2026-12-09): "카드 구역의 선 밖에다가 왜 회색 처리를 하냐고. 그림자 처리하지 말라고 제발."
  static const _noShadow = WidgetStatePropertyAll<Color>(Colors.transparent);
  static const _noElevation = WidgetStatePropertyAll<double>(0);
  static const _flatMenu = MenuStyle(
    elevation: _noElevation,
    shadowColor: _noShadow,
    surfaceTintColor: _noShadow,
  );
  static const _fabTheme = FloatingActionButtonThemeData(
    elevation: 0,
    focusElevation: 0,
    hoverElevation: 0,
    highlightElevation: 0,
    disabledElevation: 0,
  );
  static const _dialogTheme = DialogThemeData(
    elevation: 0,
    shadowColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
  );
  static const _popupMenuTheme = PopupMenuThemeData(
    elevation: 0,
    shadowColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
  );
  static const _menuTheme = MenuThemeData(style: _flatMenu);
  static const _dropdownMenuTheme = DropdownMenuThemeData(menuStyle: _flatMenu);
  static const _bottomSheetTheme = BottomSheetThemeData(
    elevation: 0,
    modalElevation: 0,
    shadowColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
  );
  static const _snackBarTheme = SnackBarThemeData(elevation: 0);

  /// 목업과 같은 글꼴. assets/fonts에 400/500/700 번들.
  static const fontFamily = 'NotoSansKR';

  static ThemeData get light {
    const c = AppColors.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: c.pri,
      brightness: Brightness.light,
      primary: c.pri,
      onPrimary: c.onPri,
      primaryContainer: c.priC,
      onPrimaryContainer: const Color(0xFF0E4A5E),
      surface: c.bg,
      onSurface: c.ink,
      outline: c.line,
      error: c.need,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bg,
      dividerColor: c.line,
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFFFFFFF),
        foregroundColor: Color(0xFF16181D),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: c.surf,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: c.line),
        ),
      ),
      switchTheme: _switchTheme,
      floatingActionButtonTheme: _fabTheme,
      dialogTheme: _dialogTheme,
      popupMenuTheme: _popupMenuTheme,
      menuTheme: _menuTheme,
      dropdownMenuTheme: _dropdownMenuTheme,
      bottomSheetTheme: _bottomSheetTheme,
      snackBarTheme: _snackBarTheme,
      chipTheme: SelectionStyle.chipTheme(c, fontFamily: fontFamily),
      segmentedButtonTheme: SelectionStyle.segmentedTheme(c),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: c.priText),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(foregroundColor: c.priText),
      ),
      extensions: const [c],
    );
  }

  static ThemeData get dark {
    const c = AppColors.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: c.pri,
      brightness: Brightness.dark,
      primary: c.pri,
      onPrimary: c.onPri,
      primaryContainer: c.priC,
      onPrimaryContainer: const Color(0xFFBDE7F5),
      surface: c.bg,
      onSurface: c.ink,
      outline: c.line,
      error: c.need,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bg,
      dividerColor: c.line,
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF14161B),
        foregroundColor: Color(0xFFE9EBF1),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: c.surf,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: c.line),
        ),
      ),
      switchTheme: _switchTheme,
      floatingActionButtonTheme: _fabTheme,
      dialogTheme: _dialogTheme,
      popupMenuTheme: _popupMenuTheme,
      menuTheme: _menuTheme,
      dropdownMenuTheme: _dropdownMenuTheme,
      bottomSheetTheme: _bottomSheetTheme,
      snackBarTheme: _snackBarTheme,
      chipTheme: SelectionStyle.chipTheme(c, fontFamily: fontFamily),
      segmentedButtonTheme: SelectionStyle.segmentedTheme(c),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: c.priText),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(foregroundColor: c.priText),
      ),
      extensions: const [c],
    );
  }
}
