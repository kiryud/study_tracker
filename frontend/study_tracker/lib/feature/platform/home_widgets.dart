// 홈 화면 위젯(오늘의 복습, 오늘의 루틴)에 보일 내용. 앱 상태에서만 계산한다
// (뼈대 (최신):183~186, 연결 (최신):54, 202~203).
import '../../models/app_state.dart';
import '../../models/day_window.dart';

/// 위젯에 보내 두는 날 수(오늘부터).
///
/// 위젯은 앱이 꺼져 있어도 하루 시작 시각이 지나면 다음 날 것을 보여야 해서
/// 며칠 치를 미리 보낸다. 이 날 수가 지나도록 앱을 열지 않으면 위젯은 비어
/// 보인다(앱을 열면 다시 채운다).
const homeWidgetDays = 7;

/// 위젯 내용: 오늘부터 [homeWidgetDays]일, 하루마다 그날의 순간 범위와 그날
/// 복습·루틴. 복습은 대시보드 '오늘의 복습'과 같은 규칙(그날이 예정일인 진행
/// 중 간격 복습), 루틴은 그날 하는 루틴.
Map<String, Object?> homeWidgetPayloadOf(AppState st) => {
  'days': [
    for (var d = st.todayIndex; d < st.todayIndex + homeWidgetDays; d++)
      _dayOf(st, d),
  ],
};

Map<String, Object?> _dayOf(AppState st, int day) {
  final w = DayWindow.of(st, day);
  return {
    'fromMs': w.fromMs,
    'toMs': w.toMs,
    'reviews': [
      for (final v in st.reviews)
        if (v.status == .inProgress && v.dueDay == day)
          {
            'title': v.title,
            'color': st.laneById(v.laneId)?.colorHex,
            'stage': v.stage + 1,
          },
    ],
    'routines': [
      for (final r in st.routines)
        if (r.isActiveOnDay(day))
          {'id': r.id, 'title': r.title, 'done': r.doneOn(day)},
    ],
  };
}
