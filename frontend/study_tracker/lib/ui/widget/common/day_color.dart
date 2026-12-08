// 날짜 글자 색(issues_1208b AT-1). 모든 달력이 이 함수로 날짜·요일 글자
// 색을 정한다(화면마다 따로 정하지 않음). null이면 표시 없음(보통 글자 색).
import 'dart:ui' show Color;

import '../../../app/theme/app_theme.dart';
import '../../../models/app_state.dart';
import '../../../models/red_days.dart';

/// [slot]의 기본 색: 토요일 파랑, 일요일·공휴일·대체공휴일 빨강
Color dayMarkBasicColor(AppColors c, DaySlot slot) =>
    slot == DaySlot.saturday ? c.satDay : c.redDay;

/// [slot]을 [mark]로 표시할 때 글자 색(미표기면 null)
Color? dayMarkColor(AppColors c, DaySlot slot, DayMark mark) => switch (mark) {
  DayMark(mode: DayMarkMode.none) => null,
  DayMark(mode: DayMarkMode.custom, :final hex?) => AppColors.parseHex(hex),
  _ => dayMarkBasicColor(c, slot),
};

Color? _colorOf(AppColors c, DayMarkOf? m) =>
    m == null ? null : dayMarkColor(c, m.slot, m.mark);

/// 하루 [day] 날짜 글자 색(공휴일·대체공휴일 > 토·일)
Color? dayTextColor(AppColors c, AppState st, int day) =>
    _colorOf(c, st.dayMarkOf(day));

/// 요일 머리 글자 색(요일 표시만, 0=월 … 6=일)
Color? weekdayTextColor(AppColors c, AppState st, int weekdayIndex) =>
    _colorOf(c, st.redDays.weekdayMarkOf(weekdayIndex));
