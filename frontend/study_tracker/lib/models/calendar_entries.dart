// 주·일·월 보기가 하루에 놓는 항목(issues_1208 F). 계획(기간 계획·일정식)과
// 기록(직접 남긴 기록·측정 기록)을 한 모양으로 모은다. 저장하지 않고
// 상태에서 계산한다.
import 'dart:math' as math;

import '../core/enum/app_enums.dart';
import '../core/utils/study_date_utils.dart';
import 'app_state.dart';
import 'app_stats.dart';
import 'day_window.dart';
import 'domain_models.dart';
import 'node_tree.dart';

/// 항목이 어디서 왔는지
enum CalSource {
  /// 기간 계획([PlanBar])
  bar,

  /// 일정식 계획([ScheduleBlock])
  schedule,

  /// 직접 남긴 기록([PlannerRecord])
  record,

  /// 측정 기록([TrackerLogEntry])
  log;

  bool get isPlan => this == bar || this == schedule;
}

typedef CalSpan = ({int s, int e});

/// 하루에 놓이는 항목 하나
class CalEntry {
  const CalEntry({
    required this.id,
    required this.source,
    required this.title,
    required this.nodeId,
    required this.span,
    this.planId,
  });

  /// 원래 항목 id(계획·기록·측정 기록)
  final String id;
  final CalSource source;
  final String title;

  /// 색을 정할 노드
  final String? nodeId;

  /// 하루 창 안 시각(하루 시작부터 지난 분). null이면 종일.
  final CalSpan? span;

  /// 기록이면 이은 계획 id(없으면 null). 계획이면 자기 id.
  final String? planId;

  bool get isPlan => source.isPlan;
  bool get isTimed => span != null;
}

/// 캘린더 카드·칩에 쓸 제목(issues_1208 Z). 계획은 계획 이름, 기록은 그
/// 기록의 노드 이름이고 노드가 없거나 지워졌으면 '노드 없음'.
String calendarCardTitle(AppState st, CalEntry e) {
  if (e.isPlan) return e.title;
  final id = e.nodeId;
  final known =
      id != null && (st.tree.nodeOf(id) != null || st.laneById(id) != null);
  return known ? st.nodeLabel(id) : '노드 없음';
}

/// [day] 하루(하루 시작 시각 기준)에 놓을 항목. [show]가 고른 것만, 시각 있는
/// 것은 시작 순, 종일은 그 뒤.
List<CalEntry> calendarEntriesOn(AppState st, int day, CalendarShow show) {
  final w = DayWindow.of(st, day);
  final out = <CalEntry>[];
  if (show.showsPlans) {
    // 시각 있는 계획·기록은 이 하루 창에 걸친 부분만(경계를 넘기면 두 날에 나뉨)
    for (final b in st.bars) {
      if (b.startDay > day || b.endDay < day) continue;
      if (!st.shownOn(b.laneId, day)) continue;
      final span = b.isTimed
          ? w.pieceOfEpoch(b.startMs!, b.endMs!, st.dayOf)
          : null;
      if (b.isTimed && span == null) continue;
      out.add(
        CalEntry(
          id: b.id,
          source: .bar,
          title: b.title,
          nodeId: b.laneId,
          span: span,
          planId: b.id,
        ),
      );
    }
    for (final sc in st.schedules) {
      final span = w.pieceOfEpoch(sc.startMs, sc.endMs, st.dayOf);
      if (span == null || !st.shownOn(sc.laneId, day)) continue;
      out.add(
        CalEntry(
          id: sc.id,
          source: .schedule,
          title: sc.title,
          nodeId: sc.laneId,
          span: span,
          planId: sc.id,
        ),
      );
    }
  }
  if (show.showsRecords) {
    for (final r in st.plannerRecords) {
      final span = r.isUntimedDid
          ? null
          : w.pieceOfEpoch(r.startMs!, r.endMs!, st.dayOf);
      if (r.isUntimedDid ? r.untimedDay != day : span == null) continue;
      if (!st.shownOn(r.laneId, day)) continue;
      out.add(
        CalEntry(
          id: r.id,
          source: .record,
          title: r.title,
          nodeId: r.laneId,
          span: span,
          planId: r.barId,
        ),
      );
    }
    // 측정 기록은 이 하루 창에 걸친 부분만(경계를 넘긴 기록은 두 날에 나뉨)
    for (final log in st.trackerLogs) {
      final end = log.endMs;
      if (end == null) continue;
      final span = w.pieceOfEpoch(log.startMs, end, st.dayOf);
      if (span == null || !st.shownOn(log.nodeId, day)) continue;
      out.add(
        CalEntry(
          id: log.id,
          source: .log,
          title: trackerLogTitle(st, log),
          nodeId: log.nodeId,
          span: span,
          planId: log.barId,
        ),
      );
    }
  }
  out.sort((a, b) {
    final sa = a.span, sb = b.span;
    if (sa == null || sb == null) {
      return (sa == null ? 1 : 0).compareTo(sb == null ? 1 : 0);
    }
    final c = sa.s.compareTo(sb.s);
    return c != 0 ? c : (sb.e - sb.s).compareTo(sa.e - sa.s);
  });
  return out;
}

/// 월 보기 칩 하나: 계획(이은 기록이 있으면 [recorded]) 또는 계획 없는 기록
typedef MonthChip = ({CalEntry entry, bool recorded});

/// 월 보기 칩: 계획에 이은 기록은 그 계획 칩에 합친다(그날 그 계획이 보일
/// 때). 계획 없는(또는 그날 계획이 안 보이는) 기록은 따로 칩.
List<MonthChip> monthChipsOf(List<CalEntry> entries) {
  final planIds = {
    for (final e in entries)
      if (e.isPlan) e.id,
  };
  final recordedPlans = {
    for (final e in entries)
      if (!e.isPlan && e.planId != null && planIds.contains(e.planId)) e.planId,
  };
  return [
    for (final e in entries)
      if (e.isPlan)
        (entry: e, recorded: recordedPlans.contains(e.id))
      else if (e.planId == null || !planIds.contains(e.planId))
        (entry: e, recorded: false),
  ];
}

/// 겹치는 시각 항목을 나란히 놓을 자리: 항목마다 (몇 번째 칸, 그 묶음의 칸 수).
/// 서로 이어 겹치는 항목끼리 한 묶음이고, 앞 칸부터 빈 칸에 넣는다.
List<({int col, int cols})> packColumns(List<CalSpan> spans) {
  final order = List.generate(spans.length, (i) => i)
    ..sort((a, b) {
      final c = spans[a].s.compareTo(spans[b].s);
      return c != 0 ? c : spans[b].e.compareTo(spans[a].e);
    });
  final col = List.filled(spans.length, 0);
  final cols = List.filled(spans.length, 1);
  var group = <int>[];
  var colEnds = <int>[];
  var groupEnd = -1;

  void closeGroup() {
    for (final i in group) {
      cols[i] = math.max(1, colEnds.length);
    }
    group = [];
    colEnds = [];
  }

  for (final i in order) {
    final sp = spans[i];
    if (group.isNotEmpty && sp.s >= groupEnd) closeGroup();
    var c = colEnds.indexWhere((end) => end <= sp.s);
    if (c < 0) {
      c = colEnds.length;
      colEnds.add(sp.e);
    } else {
      colEnds[c] = sp.e;
    }
    col[i] = c;
    group.add(i);
    groupEnd = group.length == 1 ? sp.e : math.max(groupEnd, sp.e);
  }
  closeGroup();
  return [for (var i = 0; i < spans.length; i++) (col: col[i], cols: cols[i])];
}

/// 간트 보기 줄 하나: 노드, 깊이(영역 0), 하위가 있는지, 펼쳤는지
typedef GanttRow = ({TreeNode node, int depth, bool hasKids, bool open});

/// 간트 보기 줄: 영역(루트)부터 펼친 노드의 하위를 차례로. 숨긴 노드는 뺀다.
List<GanttRow> ganttRows(AppState st) {
  final t = st.tree;
  final out = <GanttRow>[];
  void walk(TreeNode n, int depth) {
    final kids = t.kidsOf(n.id);
    final open = kids.isNotEmpty && st.ganttOpen.contains(n.id);
    out.add((node: n, depth: depth, hasKids: kids.isNotEmpty, open: open));
    if (open) {
      for (final k in kids) {
        walk(k, depth + 1);
      }
    }
  }

  for (final r in t.roots) {
    walk(r, 0);
  }
  return out;
}

/// 간트 막대 하나(계획): 날짜 [s]‥[e](끝 포함)
typedef GanttBar = ({
  String id,
  CalSource source,
  String title,
  String nodeId,
  int s,
  int e,
});

/// 간트 한 줄에 그릴 것: 계획 막대와 기록이 있는 날. 접힌 줄은 하위 노드의
/// 것까지 모은다(펼친 줄은 자기 것만, 하위는 아래 줄에).
({List<GanttBar> bars, Set<int> recordDays}) ganttItemsOf(
  AppState st,
  GanttRow row,
  CalendarShow show,
) {
  final ids = {
    row.node.id,
    if (!row.open)
      for (final d in st.tree.descendants(row.node.id)) d.id,
  };
  // 만료된 노드의 것은 만료 뒤 날을 잘라 낸다(issues_1208 N-2)
  int lastOf(String id) => st.lastShownDayOf(id) ?? 1 << 30;
  final bars = <GanttBar>[
    if (show.showsPlans) ...[
      for (final b in st.bars)
        if (ids.contains(b.laneId) && b.startDay <= lastOf(b.laneId))
          (
            id: b.id,
            source: CalSource.bar,
            title: b.title,
            nodeId: b.laneId,
            s: b.startDay,
            e: math.min(b.endDay, lastOf(b.laneId)),
          ),
      for (final sc in st.schedules)
        if (ids.contains(sc.laneId) &&
            st.scheduleDayOf(sc) <= lastOf(sc.laneId))
          (
            id: sc.id,
            source: CalSource.schedule,
            title: sc.title,
            nodeId: sc.laneId,
            s: st.scheduleDayOf(sc),
            e: math.min(st.dayOf(sc.endMs - 1), lastOf(sc.laneId)),
          ),
    ],
  ]..sort((a, b) => a.s != b.s ? a.s.compareTo(b.s) : b.e.compareTo(a.e));
  final days = <int>{
    if (show.showsRecords) ...[
      for (final r in st.plannerRecords)
        if (ids.contains(r.laneId) && st.shownOn(r.laneId, st.recordDayOf(r)))
          st.recordDayOf(r),
      for (final l in st.trackerLogs)
        if (l.endMs != null &&
            ids.contains(l.nodeId) &&
            st.shownOn(l.nodeId, st.dayOf(l.startMs)))
          st.dayOf(l.startMs),
    ],
  };
  return (bars: bars, recordDays: days);
}

/// 날짜 구간들을 겹치지 않는 트랙에 나눈다: 항목마다 트랙 번호
List<int> packDayTracks(List<({int s, int e})> spans) {
  final ends = <int>[];
  return [
    for (final sp in spans)
      () {
        var t = ends.indexWhere((end) => end < sp.s);
        if (t < 0) {
          t = ends.length;
          ends.add(sp.e);
        } else {
          ends[t] = sp.e;
        }
        return t;
      }(),
  ];
}

// ──────────────────── 간트 가로 축척(issues_1208 P) ────────────────────

/// 간트 날짜축의 한 칸·한 묶음: 날 [s]‥[e](끝 포함)와 머리 글자
typedef GanttCell = ({int s, int e, String label});

/// 단위마다 하루의 가로 폭. 하루 한 칸(일)에서 연으로 갈수록 좁다.
double ganttDayWidth(PlannerUnit unit) => switch (unit) {
  .day => 28,
  .week => 12,
  .month => 4,
  .year => 1.4,
};

/// 날짜축 범위 [from]‥[to]를 단위의 칸 경계(주·달·해)로 넓힌다.
/// 일은 주 단위로 맞춘다(예전처럼 주 시작 요일부터).
({int from, int to}) ganttAxisRange(
  PlannerUnit unit,
  int from,
  int to,
  int weekStartDay,
) {
  assert(from <= to);
  final a = StudyDateUtils.dateFromDayIndex(from);
  final b = StudyDateUtils.dateFromDayIndex(to);
  return switch (unit) {
    .day || .week => (
      from: StudyDateUtils.weekStartOf(from, weekStartDay),
      to: StudyDateUtils.weekStartOf(to, weekStartDay) + 6,
    ),
    .month => (
      from: StudyDateUtils.dayIndexFromDate(DateTime.utc(a.year, a.month)),
      to:
          StudyDateUtils.dayIndexFromDate(DateTime.utc(b.year, b.month + 1)) -
          1,
    ),
    .year => (
      from: StudyDateUtils.dayIndexFromDate(DateTime.utc(a.year)),
      to: StudyDateUtils.dayIndexFromDate(DateTime.utc(b.year + 1)) - 1,
    ),
  };
}

/// [from]‥[to]를 [startsAt]이 참인 날마다 끊은 칸들. 첫 칸은 [from]에서 시작.
List<GanttCell> _cellsBy(
  int from,
  int to,
  bool Function(int day) startsAt,
  String Function(int start) label,
) {
  final out = <GanttCell>[];
  var s = from;
  for (var d = from + 1; d <= to + 1; d++) {
    if (d == to + 1 || startsAt(d)) {
      out.add((s: s, e: d - 1, label: label(s)));
      s = d;
    }
  }
  return out;
}

bool _isMonthStart(int d) => StudyDateUtils.dateFromDayIndex(d).day == 1;

bool _isYearStart(int d) {
  final t = StudyDateUtils.dateFromDayIndex(d);
  return t.month == 1 && t.day == 1;
}

String _yearMonth(int d) {
  final t = StudyDateUtils.dateFromDayIndex(d);
  return '${t.year}년 ${t.month}월';
}

String _year(int d) => '${StudyDateUtils.dateFromDayIndex(d).year}년';

String _month(int d) => '${StudyDateUtils.dateFromDayIndex(d).month}월';

/// 머리 윗줄 묶음: 일·주는 달, 월·연은 해
List<GanttCell> ganttGroups(PlannerUnit unit, int from, int to) =>
    switch (unit) {
      .day || .week => _cellsBy(from, to, _isMonthStart, _yearMonth),
      .month || .year => _cellsBy(from, to, _isYearStart, _year),
    };

/// 머리 아랫줄 칸(단위 한 칸): 일은 날짜, 주는 주 첫날(월/일), 월·연은 달
List<GanttCell> ganttCells(
  PlannerUnit unit,
  int from,
  int to,
  int weekStartDay,
) => switch (unit) {
  .day => [
    for (var d = from; d <= to; d++)
      (s: d, e: d, label: '${StudyDateUtils.dateFromDayIndex(d).day}'),
  ],
  .week => _cellsBy(
    from,
    to,
    (d) => StudyDateUtils.weekStartOf(d, weekStartDay) == d,
    StudyDateUtils.formatMonthDay,
  ),
  .month || .year => _cellsBy(from, to, _isMonthStart, _month),
};
