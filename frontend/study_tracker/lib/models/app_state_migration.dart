import 'dart:math' as math;

import '../core/utils/app_clock.dart';
import '../core/utils/study_date_utils.dart';
import 'app_state.dart';
import 'domain_models.dart';
import 'node_tree.dart';
import 'red_days.dart';
import 'area_color.dart';

/// 저장된 앱 상태 JSON을 지금 형식([AppState.schemaVersion])으로 옮긴다.
///
/// SQLite onUpgrade와 불러오기(웹·SharedPreferences 폴백 포함) 두 곳에서
/// 같은 함수를 쓴다. 이미 최신이면 그대로 돌려준다(여러 번 불러도 같음).
Map<String, dynamic> migrateAppStateJson(Map<String, dynamic> raw) {
  var j = Map<String, dynamic>.from(raw);
  final version = (j['schemaVersion'] as int?) ?? 1;
  if (version < 2) j = _v1ToV2(j);
  if (version < 3) j = _v2ToV3(j);
  if (version < 4) j = _v3ToV4(j);
  if (version < 5) j = _v4ToV5(j);
  if (version < 6) j = _v5ToV6(j);
  if (version < 7) j = _v6ToV7(j);
  if (version < 8) j = _v7ToV8(j);
  if (version < 9) j = _v8ToV9(j);
  if (version < 10) j = _v9ToV10(j);
  if (version < 11) j = _v10ToV11(j);
  if (version < 12) j = _v11ToV12(j);
  if (version < 13) j = _v12ToV13(j);
  if (version < 14) j = _v13ToV14(j);
  if (version < 15) j = _v14ToV15(j);
  if (version < 16) j = _v15ToV16(j);
  if (version < 17) j = _v16ToV17(j);
  if (version < 18) j = _v17ToV18(j);
  if (version < 19) j = _v18ToV19(j);
  if (version < 20) j = _v19ToV20(j);
  if (version < 21) j = _v20ToV21(j);
  if (version < 22) j = _v21ToV22(j);
  if (version < 23) j = _v22ToV23(j);
  if (version < 24) j = _v23ToV24(j);
  if (version < 25) j = _v24ToV25(j);
  if (version < 26) j = _v25ToV26(j);
  if (version < 27) j = _v26ToV27(j);
  if (version < 28) j = _v27ToV28(j);
  if (version < 29) j = _v28ToV29(j);
  if (version < 30) j = _v29ToV30(j);
  if (version < 31) j = _v30ToV31(j);
  if (version < 32) j = _v31ToV32(j);
  if (version < 33) j = _v32ToV33(j);
  if (version < 34) j = _v33ToV34(j);
  if (version < 35) j = _v34ToV35(j);
  if (version < 36) j = _v35ToV36(j);
  if (version < 37) j = _v36ToV37(j);
  if (version < 38) j = _v37ToV38(j);
  if (version < 39) j = _v38ToV39(j);
  if (version < 40) j = _v39ToV40(j);
  return j;
}

/// 39 → 40: 간격 복습 알림 시각(intervalReviewMinute)이 생겼다. 예전 자료는
/// 그때 쓰던 일일 복습 알림 시각과 같게 둔다(spec/notify_widget_1216.md B).
Map<String, dynamic> _v39ToV40(Map<String, dynamic> j) {
  j['intervalReviewMinute'] ??= j['dailyReviewMinute'];
  j['schemaVersion'] = 40;
  return j;
}

/// 38 → 39: 노드의 숨김 표시(hidden: true)를 숨긴 시각(hiddenAtMs)으로 바꾼다.
/// 예전 자료에는 숨긴 때가 없으므로 만든 시각을 쓴다(처음부터 숨긴 것으로).
Map<String, dynamic> _v38ToV39(Map<String, dynamic> j) {
  j['nodes'] = [
    for (final n in (j['nodes'] as List?) ?? const [])
      () {
        final m = Map<String, dynamic>.from(n as Map);
        final was = m.remove('hidden') == true;
        if (was && m['hiddenAtMs'] == null) m['hiddenAtMs'] = m['createdAtMs'];
        return m;
      }(),
  ];
  j['schemaVersion'] = 39;
  return j;
}

/// 37 → 38: D-day에서 표시 간격(step)을 뺀다. 간격은 D-day가 아니라 날짜
/// 항목의 'n일마다' 반복이 갖는다(2026-12-09 사용자 결정).
Map<String, dynamic> _v37ToV38(Map<String, dynamic> j) {
  j['ddays'] = [
    for (final d in (j['ddays'] as List?) ?? const [])
      Map<String, dynamic>.from(d as Map)..remove('step'),
  ];
  j['schemaVersion'] = 38;
  return j;
}

/// 36 → 37: 일일·주간 복습(issues_1208b AM2). 새 칸만 늘고 옮길 값은 없다.
/// 시작 날(periodicReviewSinceDay)은 비워 두어 처음 읽는 날로 정해진다
/// (AppState.withPeriodicReviewStart): 그 앞 날·주는 놓친 것으로 세지 않는다.
Map<String, dynamic> _v36ToV37(Map<String, dynamic> j) {
  j.remove('periodicReviewSinceDay');
  j['schemaVersion'] = 37;
  return j;
}

/// 35 → 36: 날짜 항목의 시각을 버린다(issues_1208b AZ-3, 시각 있는 날짜
/// 항목은 없다). 시각 있던 항목은 그 일시가 걸친 날(지금 하루 시작 시각
/// 기준, 끝 순간 바로 앞까지)만 남긴다.
Map<String, dynamic> _v35ToV36(Map<String, dynamic> j) {
  final dayStart =
      (j['dayStartTime'] as String?) ?? AppState.initial().dayStartTime;
  int dayOf(int ms) =>
      StudyDateUtils.dayIndexFromEpochMs(ms, dayStart: dayStart);
  Map<String, dynamic> dropTime(Map<String, dynamic> e) {
    final w = Map<String, dynamic>.from(e['when'] as Map);
    if (w['kind'] != 'timed') return e;
    final start = dayOf(w['startMs'] as int);
    final end = dayOf((w['endMs'] as int) - 1);
    return {
      ...e,
      'when': {
        'kind': 'days',
        'startDay': start,
        'endDay': math.max(start, end),
      },
    };
  }

  j['dateItems'] = [
    for (final raw in (j['dateItems'] as List?) ?? const [])
      dropTime(Map<String, dynamic>.from(raw as Map)),
  ];
  j['schemaVersion'] = 36;
  return j;
}

/// 34 → 35: 반복 일정 → 템플릿 탭의 반복 있는 날짜 항목(하루, 색 자동 배정),
/// D-day는 두 방향 그대로(issues_1208b AT-2).
Map<String, dynamic> _v34ToV35(Map<String, dynamic> j) {
  final items = <Map<String, dynamic>>[
    for (final e in (j['dateItems'] as List?) ?? const [])
      Map<String, dynamic>.from(e as Map),
  ];
  for (final raw in (j.remove('recurringEvents') as List?) ?? const []) {
    final e = Map<String, dynamic>.from(raw as Map);
    final used = [for (final x in items) x['colorHex'] as String?];
    items.add({
      'id': e['id'],
      'name': e['name'],
      'colorHex': autoAreaColorHex(colorPaletteHex, used),
      'when': {
        'kind': 'repeat',
        'rule': {
          for (final k in const [
            'repeat',
            'monthList',
            'step',
            'startMonth',
            'day',
            'fromEnd',
          ])
            if (e.containsKey(k)) k: e[k],
        },
        'spanDays': 1,
      },
    });
  }
  j['dateItems'] = items;
  j['ddays'] = [
    for (final d in (j['ddays'] as List?) ?? const [])
      {...Map<String, dynamic>.from(d as Map), 'count': 'both'},
  ];
  j['schemaVersion'] = 35;
  return j;
}

/// 33 → 34: 빨간 날 켜기/끄기를 표시 방법으로(issues_1208b AT-1). 켜짐 →
/// 기본 색, 꺼짐 → 미표기.
Map<String, dynamic> _v33ToV34(Map<String, dynamic> j) {
  final r = j['redDays'];
  if (r is Map) {
    j['redDays'] = <String, dynamic>{
      for (final s in DaySlot.values)
        s.name: switch (r[s.name]) {
          true => DayMark.basic.toJson(),
          false => DayMark.none.toJson(),
          final Map m => Map<String, dynamic>.from(m),
          _ => const RedDaySettings().of(s).toJson(),
        },
    };
  }
  j['schemaVersion'] = 34;
  return j;
}

/// 32 → 33: 줄 색을 따로 정했는지(issues_1208b AG). 영역(루트) 색과 같으면
/// 영역 색을 따라가는 줄, 다르면 따로 정한 줄. 영역 색이 없으면 줄 기본 색과
/// 비교한다.
Map<String, dynamic> _v32ToV33(Map<String, dynamic> j) {
  final parentOf = <String, String?>{};
  final colorOf = <String, String?>{};
  final nodes = j['nodes'];
  if (nodes is List) {
    for (final n in nodes) {
      if (n is! Map<String, dynamic>) continue;
      final id = n['id'] as String;
      parentOf[id] = n['parentId'] as String?;
      colorOf[id] = n['colorHex'] as String?;
    }
  }
  String? rootColor(String id) {
    var cur = id;
    final seen = <String>{};
    while (parentOf[cur] != null && seen.add(cur)) {
      cur = parentOf[cur]!;
    }
    return colorOf[cur];
  }

  final lanes = j['lanes'];
  if (lanes is List) {
    for (final l in lanes) {
      if (l is! Map<String, dynamic> || l.containsKey('ownColor')) continue;
      final area = rootColor(l['id'] as String) ?? LaneTarget.fallbackColorHex;
      l['ownColor'] =
          (l['colorHex'] as String?)?.toUpperCase() != area.toUpperCase();
    }
  }
  j['schemaVersion'] = 33;
  return j;
}

/// 31 → 32: 루틴의 요일 규칙('매일'·'평일'·'주말')을 요일 집합으로
/// (0=월 … 6=일, issues_1208 U-4). 모르는 값은 매일.
Map<String, dynamic> _v31ToV32(Map<String, dynamic> j) {
  final routines = j['routines'];
  if (routines is List) {
    for (final r in routines) {
      if (r is! Map<String, dynamic> || r.containsKey('weekdays')) continue;
      r['weekdays'] = switch (r.remove('dayRule')) {
        '평일' => [0, 1, 2, 3, 4],
        '주말' => [5, 6],
        _ => [0, 1, 2, 3, 4, 5, 6],
      };
    }
  }
  j['schemaVersion'] = 32;
  return j;
}

/// 30 → 31: 대시보드 분석 위젯의 비교 대상(issues_1208 S-4). 고른 적이
/// 없으니 모두 비교 안 함.
Map<String, dynamic> _v30ToV31(Map<String, dynamic> j) {
  j['dashboardCompare'] ??= <String, String>{};
  j['schemaVersion'] = 31;
  return j;
}

/// 29 → 30: 플래너 보기와 보기마다의 단위(issues_1208 P). ∞ 단위는 그대로,
/// 캘린더는 월, 간트는 하루 한 칸(예전 간트 축척)으로 연다. 하위 탭
/// '캘린더'의 이름이 '플래너'로 바뀌어 고정한 첫 화면 값도 옮긴다.
Map<String, dynamic> _v29ToV30(Map<String, dynamic> j) {
  j['plannerView'] ??= 'infinite';
  j['calendarUnit'] ??= 'month';
  j['ganttUnit'] ??= 'day';
  if (j['pinnedPlannerMain'] == 'calendar') j['pinnedPlannerMain'] = 'planner';
  j['schemaVersion'] = 30;
  return j;
}

/// 28 → 29: 처음 사용 안내를 본 화면(issues_1208 O-9). 아직 본 것이 없다.
Map<String, dynamic> _v28ToV29(Map<String, dynamic> j) {
  j['seenCoachmarks'] ??= <String>[];
  j['schemaVersion'] = 29;
  return j;
}

/// 27 → 28: 목표 그래프에 보일 영역(issues_1208 O-4). 정한 적이 없으니
/// 비워 두고, 그리면서 첫 영역을 고른다.
Map<String, dynamic> _v27ToV28(Map<String, dynamic> j) {
  j['goalGraphAreaId'] = null;
  j['schemaVersion'] = 28;
  return j;
}

/// 26 → 27: 시간 범위를 시작·끝 일시(epoch ms)로(issues_1208 T).
/// 예전 '날 + 시계 분'은 그날의 하루 창(그때 쓰던 하루 시작 시각)에서 일시로
/// 옮긴다. 하루 시작보다 이른 시각은 자정을 넘긴 뒤, 끝이 시작보다 이르면
/// 자정을 넘긴 구간이다(예전 DayWindow 규칙 그대로).
/// - 일정식 계획: 일시로. 시작·끝이 같던 것은 30분(예전 저장 규칙).
/// - 플래너 기록: 시간 기록은 일시로, "한 일"은 날만. 시작·끝이 같던 시간
///   기록은 "한 일"(예전 저장 규칙).
/// - 기간 계획의 하루 중 시각(F-0): 하루짜리는 일시로. 여러 날에 걸친 것은
///   '날마다 같은 시각'을 한 일시 범위로 옮길 수 없어 시각을 버리고 종일
///   기간 계획으로 둔다(날은 그대로).
Map<String, dynamic> _v26ToV27(Map<String, dynamic> j) {
  final now = (j['dayStartTime'] as String?) ?? '04:00';
  final past = [
    for (final p in (j['pastDayStarts'] as List?) ?? const [])
      (untilMs: (p as Map)['untilMs'] as int, value: p['value'] as String),
  ];
  int dayStartMin(int day) {
    final mid = StudyDateUtils.epochMsAt(
      day,
      StudyDateUtils.minutesPerDay ~/ 2,
    );
    for (final p in past) {
      if (mid < p.untilMs) return StudyDateUtils.parseMinutesOfDay(p.value);
    }
    return StudyDateUtils.parseMinutesOfDay(now);
  }

  /// [day]의 하루 창에서 시계 분 [clock]~[endClock] → 일시. 길이 0이면 null.
  ({int s, int e})? range(int day, int clock, int endClock) {
    final ds = dayStartMin(day);
    final off =
        ((clock - ds) % StudyDateUtils.minutesPerDay +
            StudyDateUtils.minutesPerDay) %
        StudyDateUtils.minutesPerDay;
    final len = StudyDateUtils.clockSpanMinutes(clock, endClock);
    if (len == 0) return null;
    final s = StudyDateUtils.epochMsAt(day, ds + off);
    return (s: s, e: s + len * 60000);
  }

  Map<String, dynamic> m(Object e) => Map<String, dynamic>.from(e as Map);

  j['schedules'] = [
    for (final e in (j['schedules'] as List?) ?? const [])
      () {
        final x = m(e);
        final day = x.remove('day') as int;
        final a = x.remove('startMin') as int;
        final b = x.remove('endMin') as int;
        final r = range(
          day,
          a,
          b == a ? (a + 30) % StudyDateUtils.minutesPerDay : b,
        )!;
        return {...x, 'startMs': r.s, 'endMs': r.e};
      }(),
  ];
  j['plannerRecords'] = [
    for (final e in (j['plannerRecords'] as List?) ?? const [])
      () {
        final x = m(e);
        final untimed = (x.remove('isUntimedDid') as bool?) ?? false;
        final a = (x.remove('startMin') as int?) ?? 0;
        final b = (x.remove('endMin') as int?) ?? 0;
        final day = x['day'] as int;
        final r = untimed ? null : range(day, a, b);
        if (r == null) return x;
        x.remove('day');
        return {...x, 'startMs': r.s, 'endMs': r.e};
      }(),
  ];
  j['bars'] = [
    for (final e in (j['bars'] as List?) ?? const [])
      () {
        final x = m(e);
        final a = x.remove('startMin'), b = x.remove('endMin');
        if (a is! int || b is! int || x['startDay'] != x['endDay']) return x;
        final r = range(x['startDay'] as int, a, b);
        if (r == null) return x;
        x
          ..remove('startDay')
          ..remove('endDay');
        return {...x, 'startMs': r.s, 'endMs': r.e};
      }(),
  ];
  j['schemaVersion'] = 27;
  return j;
}

/// 25 → 26: 반복 일정·D-day(issues_1208 L-4). 사용자가 넣는 것이라 빈 목록으로
/// 시작한다.
Map<String, dynamic> _v25ToV26(Map<String, dynamic> j) {
  j['recurringEvents'] ??= <Object>[];
  j['ddays'] ??= <Object>[];
  j['schemaVersion'] = 26;
  return j;
}

/// 24 → 25: 빨간 날 표시 설정(issues_1208 L-2). 기본값으로 시작한다(일요일·
/// 공휴일·대체공휴일 켬, 토요일 끔). 그때 형식(켜기/끄기) 그대로 쓰고 33 → 34가
/// 지금 형식으로 옮긴다.
Map<String, dynamic> _v24ToV25(Map<String, dynamic> j) {
  j['redDays'] ??= <String, dynamic>{
    'saturday': false,
    'sunday': true,
    'holiday': true,
    'substitute': true,
  };
  j['schemaVersion'] = 25;
  return j;
}

/// v24 전 저장본에는 노드 생성 시각이 없다. 그 전 단계에서 노드를 읽고 만들 때
/// 넣는 자리값이고, [_v23ToV24]가 모든 노드에 추정값을 다시 채운다.
const _legacyCreatedAtMs = 0;

TreeNode _legacyNode(Map e) => TreeNode.fromJson({
  'createdAtMs': _legacyCreatedAtMs,
  ...Map<String, dynamic>.from(e),
});

/// 23 → 24: 노드 생성·만료 시각(issues_1208 N-1).
/// - 생성 시각은 그 전에 저장한 적이 없으므로 모든 노드에 추정값을 넣고
///   createdAtEstimated를 켠다. 추정값 = 그 노드(자손 포함)의 가장 이른 기록
///   시각(타이머 기록 시작, 플래너 기록 시작), 노드 자기 기간 시작일의 하루
///   시작 시각, 마이그레이션 시각 중 가장 이른 값.
/// - 만료 시각은 비워 둔다(숨긴 노드도 그대로: 숨김과 만료는 다른 뜻). 기간이
///   지난 노드의 자동 만료는 앱이 켜질 때 계산해 기록한다.
Map<String, dynamic> _v23ToV24(Map<String, dynamic> j) {
  final now = AppClock.nowMs();
  final rawNodes = [
    for (final e in (j['nodes'] as List?) ?? const [])
      Map<String, dynamic>.from(e as Map),
  ];
  final parentOf = {
    for (final n in rawNodes) n['id'] as String: n['parentId'] as String?,
  };
  // 기록 하나를 그 노드와 모든 조상에 반영
  final earliest = <String, int>{};
  void touch(String? id, int ms) {
    final seen = <String>{};
    for (var x = id; x != null && seen.add(x); x = parentOf[x]) {
      final cur = earliest[x];
      if (cur == null || ms < cur) earliest[x] = ms;
    }
  }

  for (final e in (j['trackerLogs'] as List?) ?? const []) {
    final m = e as Map;
    if (m['startMs'] case final int ms) touch(m['nodeId'] as String?, ms);
  }
  for (final e in (j['plannerRecords'] as List?) ?? const []) {
    final m = e as Map;
    if (m['day'] case final int day) {
      final min = (m['startMin'] as int?) ?? 0;
      touch(m['laneId'] as String?, StudyDateUtils.epochMsAt(day, min));
    }
  }
  final dayStartMin = StudyDateUtils.parseMinutesOfDay(
    (j['dayStartTime'] as String?) ?? '00:00',
  );
  j['nodes'] = [
    for (final n in rawNodes)
      {
        ...n,
        'createdAtMs': [
          now,
          ?earliest[n['id']],
          if (n['startDay'] case final int d)
            StudyDateUtils.epochMsAt(d, dayStartMin),
        ].reduce((a, b) => a < b ? a : b),
        'createdAtEstimated': true,
      }..remove('expiredAtMs'),
  ];
  j['schemaVersion'] = 24;
  return j;
}

/// 22 → 23: ∞ 보기 머리줄을 트리에서 계산한다(issues_1208 L-1).
/// - 줄의 parts(영역/중간/짧은 이름)를 지우고 트리 노드에 옮긴다: 줄 노드와
///   parts[1](중간)에 해당하는 조상 노드는 '머리줄에 보이기'(inHeader)를 켜고,
///   이름이 다르면 줄인 이름(shortName)으로 남긴다. 그래서 화면이 예전과 같다.
/// - 중간 분류 접힘 키 'M:<영역>/<중간>'은 그 노드의 'N:<노드 id>'로.
/// - 머리줄 2행↔3행 값(infiniteHeaderLines)은 없앤다(행 수는 트리에서 계산).
Map<String, dynamic> _v22ToV23(Map<String, dynamic> j) {
  final rawNodes = j['nodes'];
  final nodes = <String, Map<String, dynamic>>{
    if (rawNodes is List)
      for (final e in rawNodes)
        if (e is Map) '${e['id']}': Map<String, dynamic>.from(e),
  };
  final midKeys = <String, String>{};

  void show(Map<String, dynamic> n, String shortName) {
    n['inHeader'] = true;
    if (shortName.isNotEmpty && shortName != n['name']) {
      n['shortName'] = shortName;
    }
  }

  final rawLanes = j['lanes'];
  if (rawLanes is List) {
    j['lanes'] = [
      for (final e in rawLanes)
        if (e is Map)
          () {
            final lane = Map<String, dynamic>.from(e);
            final parts = (lane.remove('parts') as List?)?.cast<String>() ?? [];
            final node = nodes['${lane['id']}'];
            if (node == null) return lane;
            if (parts.isNotEmpty) show(node, parts.last);
            if (parts.length >= 3) {
              // 루트를 뺀 조상 중 이름이 같거나 그 이름으로 시작하는 노드
              final mid = parts[1];
              Map<String, dynamic>? found;
              var up = nodes['${node['parentId']}'];
              while (up != null && up['parentId'] != null) {
                final name = '${up['name']}';
                if (name == mid || (found == null && name.startsWith(mid))) {
                  found = up;
                  if (name == mid) break;
                }
                up = nodes['${up['parentId']}'];
              }
              if (found != null) {
                show(found, mid);
                midKeys['M:${parts.first}/$mid'] = 'N:${found['id']}';
              }
            }
            return lane;
          }()
        else
          e,
    ];
  }
  if (rawNodes is List) j['nodes'] = nodes.values.toList();

  final cols = j['collapsedColumns'];
  if (cols is Map) {
    j['collapsedColumns'] = {
      for (final e in cols.entries)
        if (!'${e.key}'.startsWith('M:'))
          '${e.key}': e.value
        else
          ?midKeys['${e.key}']: e.value,
    };
  }
  j.remove('infiniteHeaderLines');
  j['schemaVersion'] = 23;
  return j;
}

/// 21 → 22: 계획에 하루 중 시각(startMin·endMin, 선택)이 생김. 기존 계획은
/// 시각 없음(null). 주·일·월·간트 보기 설정(calendarShow·calendarOverlay·
/// ganttOpen)은 없으면 기본값(둘 다 · 나란히 · 모두 접힘).
Map<String, dynamic> _v21ToV22(Map<String, dynamic> j) {
  final bars = j['bars'];
  if (bars is List) {
    j['bars'] = [
      for (final b in bars)
        if (b is Map)
          {...Map<String, dynamic>.from(b), 'startMin': null, 'endMin': null}
        else
          b,
    ];
  }
  j['schemaVersion'] = 22;
  return j;
}

/// 20 → 21: ∞ 보기 열 칸 수가 3↔7(주 단위만, wideSevenLanes: 열 → true)에서
/// 모든 단위의 1·3·7로. 7칸이던 열은 laneCells에 7, 나머지는 기본 3칸.
/// 목차 기준점(infiniteAnchorLine)은 예전처럼 본문 맨 위(0).
Map<String, dynamic> _v20ToV21(Map<String, dynamic> j) {
  final wide = j.remove('wideSevenLanes');
  if (wide is Map) {
    j['laneCells'] = {
      for (final e in wide.entries)
        if (e.value == true) '${e.key}': 7,
    };
  }
  j['schemaVersion'] = 21;
  return j;
}

/// 19 → 20: 포모도로 모드(pomoMode: 'cycle' 사이클 | 'inf' 무중단)를 휴식
/// 토글(pomoBreak)로. 무중단이면 휴식 끔, 그 밖(사이클·없음)은 켬.
/// 시험 보기(examView)는 없으면 막대.
Map<String, dynamic> _v19ToV20(Map<String, dynamic> j) {
  final mode = j.remove('pomoMode');
  j['pomoBreak'] ??= mode != 'inf';
  j['schemaVersion'] = 20;
  return j;
}

/// 18 → 19: 계정에 서버 판 번호(syncRevision)와 맞춘 때의 데이터 지문
/// (syncedFingerprint)이 생겼다. 예전 저장본은 서버 판과 맞춘 기록이 없으므로
/// 둘 다 비워 둔다(다음 내려받기에서 이 기기에 데이터가 있으면 어느 쪽을 쓸지
/// 묻는다). 예전 lastSyncMs(올린 때)는 '마지막 동기화'로 그대로 쓴다.
Map<String, dynamic> _v18ToV19(Map<String, dynamic> j) {
  final user = j['user'];
  if (user is Map) {
    j['user'] = Map<String, dynamic>.from(user)
      ..remove('syncRevision')
      ..remove('syncedFingerprint');
  }
  j['schemaVersion'] = 19;
  return j;
}

/// 17 → 18: 기간 템플릿의 기간을 글자(periodLabel)에서 날짜(startDay·endDay)와
/// 메모(note)로. 'YYYY-MM-DD ~ YYYY-MM-DD'나 'M월 D일 ~ M월 D일'(연도가 없으면
/// 옮기는 해, 끝이 앞서면 다음 해)을 읽고 ' · ' 뒤는 메모로 둔다. 기간을 못
/// 읽으면 옮기는 날 하루로 두고 원래 글자를 메모에 남긴다. 한 주가 7칸이 아니면
/// 빈칸으로 채운다.
Map<String, dynamic> _v17ToV18(Map<String, dynamic> j) {
  final tpls = j['templates'];
  if (tpls is List) {
    j['templates'] = [
      for (final t in tpls)
        if (t is Map) _templateWithDays(t) else t,
    ];
  }
  j['schemaVersion'] = 18;
  return j;
}

Map<String, dynamic> _templateWithDays(Map t) {
  final out = Map<String, dynamic>.from(t);
  if (out['startDay'] is int && out['endDay'] is int) return out;
  final label = (out.remove('periodLabel') as String?) ?? '';
  final now = DateTime.fromMillisecondsSinceEpoch(AppClock.nowMs());
  final today = StudyDateUtils.dayIndexFromDate(now);
  final iso = RegExp(r'(\d{4}-\d{2}-\d{2})\s*~\s*(\d{4}-\d{2}-\d{2})');
  final ko = RegExp(r'(\d{1,2})월\s*(\d{1,2})일\s*~\s*(\d{1,2})월\s*(\d{1,2})일');
  int? s, e;
  Match? hit;
  if (iso.firstMatch(label) case final m?) {
    hit = m;
    s = StudyDateUtils.dayIndexFromIso(m.group(1)!);
    e = StudyDateUtils.dayIndexFromIso(m.group(2)!);
  } else if (ko.firstMatch(label) case final m?) {
    hit = m;
    int at(int y, int mo, int d) =>
        StudyDateUtils.dayIndexFromDate(DateTime.utc(y, mo, d));
    final g = [for (var k = 1; k <= 4; k++) int.parse(m.group(k)!)];
    s = at(now.year, g[0], g[1]);
    e = at(now.year, g[2], g[3]);
    if (e < s) e = at(now.year + 1, g[2], g[3]);
  }
  final ok = s != null && e != null && s <= e;
  out['startDay'] = ok ? s : today;
  out['endDay'] = ok ? e : today;
  var note = label;
  if (ok) {
    note = label.substring(hit!.end).trim();
    if (note.startsWith('·')) note = note.substring(1).trim();
  }
  out['note'] = note;
  final days = out['days'];
  out['days'] = [
    for (var k = 0; k < 7; k++)
      days is List && k < days.length && days[k] is String ? days[k] : '',
  ];
  return out;
}

/// 16 → 17: 투두의 기한(dueDay)을 계획 하나에만 둔다. 예전에 'todo_bar_<투두
/// id>'로 만든 계획은 todoId로 잇고, 계획이 없는 기한은 예전 코드처럼 첫 줄에
/// 그날 하루 계획을 만든다(줄이 없으면 기한을 잃음). 진행은 투두 완료로
/// 계산하므로 계획의 done은 0.
Map<String, dynamic> _v16ToV17(Map<String, dynamic> j) {
  final bars = [
    for (final b in (j['bars'] is List ? j['bars'] as List : const []))
      if (b is Map) Map<String, dynamic>.from(b) else b,
  ];
  final lanes = j['lanes'];
  final firstLane = lanes is List && lanes.isNotEmpty && lanes.first is Map
      ? (lanes.first as Map)['id']
      : null;
  final todos = j['todos'];
  if (todos is List) {
    j['todos'] = [
      for (final t in todos)
        if (t is Map) _todoWithoutDue(t, bars, firstLane) else t,
    ];
  }
  j['bars'] = bars;
  j['schemaVersion'] = 17;
  return j;
}

Map<String, dynamic> _todoWithoutDue(Map t, List bars, Object? firstLane) {
  final out = Map<String, dynamic>.from(t);
  final due = out.remove('dueDay');
  final id = out['id'];
  final old = bars
      .whereType<Map<String, dynamic>>()
      .where((b) => b['id'] == 'todo_bar_$id' || b['todoId'] == id)
      .firstOrNull;
  if (old != null) {
    old['todoId'] = id;
    old['done'] = 0;
  } else if (due is int && firstLane is String) {
    bars.add({
      'id': 'todo_bar_$id',
      'laneId': firstLane,
      'title': out['title'],
      'kind': '투두',
      'startDay': due,
      'endDay': due,
      'done': 0,
      'total': 1,
      'unit': '건',
      'todoId': id,
    });
  }
  return out;
}

/// 15 → 16: 루틴을 '한 날 집합'(doneDays)으로. 예전 done·history6Days는
/// 날짜 없이 '오늘'·'지난 6일'이라 날이 바뀌어도 풀리지 않았다. 옮기는 지금을
/// 그 '오늘'로 보고 날짜를 붙인다(history6Days는 오래된 날 먼저). 수량은 오늘
/// 것으로(qtyDay).
Map<String, dynamic> _v15ToV16(Map<String, dynamic> j) {
  final dayStart = j['dayStartTime'];
  final today = StudyDateUtils.dayIndexFromEpochMs(
    AppClock.nowMs(),
    dayStart: dayStart is String ? dayStart : AppState.initial().dayStartTime,
  );
  final routines = j['routines'];
  if (routines is List) {
    j['routines'] = [
      for (final r in routines)
        if (r is Map) _routineWithDays(r, today) else r,
    ];
  }
  j['schemaVersion'] = 16;
  return j;
}

Map<String, dynamic> _routineWithDays(Map r, int today) {
  final out = Map<String, dynamic>.from(r);
  final done = out.remove('done') == true;
  final hist = out.remove('history6Days');
  final days = <int>{
    if (done) today,
    if (hist is List)
      for (final (k, h) in hist.indexed)
        if (h == 1) today - hist.length + k,
  };
  out['doneDays'] = days.toList()..sort();
  final q = out['qtyVal'];
  if (q is int && q > 0) out['qtyDay'] = today;
  return out;
}

/// 14 → 15: 타이머 시간을 노드 하나(TreeNode.timer)에 둔다. 줄의 직접 고친
/// 값(isTimerOverridden·customFocusMin·customBreakMin)과 영역 타이머
/// (areaTimers[루트 id]의 직접 고친 값)를 그 노드로 옮기고 예전 키는 지운다.
/// 중간 노드도 이제 값을 가질 수 있다.
Map<String, dynamic> _v14ToV15(Map<String, dynamic> j) {
  final timers = <String, Map<String, dynamic>>{};
  final lanes = j['lanes'];
  if (lanes is List) {
    j['lanes'] = [
      for (final l in lanes)
        if (l is Map) _laneWithoutTimer(l, timers) else l,
    ];
  }
  final area = j['areaTimers'];
  if (area is Map) {
    for (final e in area.entries) {
      final t = e.value;
      if (t is Map &&
          t['isOverridden'] == true &&
          t['focusMin'] is int &&
          t['breakMin'] is int) {
        timers[e.key as String] = {
          'focusMin': t['focusMin'],
          'breakMin': t['breakMin'],
        };
      }
    }
  }
  j.remove('areaTimers');
  final nodes = j['nodes'];
  if (nodes is List) {
    j['nodes'] = [
      for (final n in nodes)
        if (n is Map && timers[n['id']] != null)
          {...Map<String, dynamic>.from(n), 'timer': timers[n['id']]}
        else
          n,
    ];
  }
  j['schemaVersion'] = 15;
  return j;
}

Map<String, dynamic> _laneWithoutTimer(
  Map lane,
  Map<String, Map<String, dynamic>> timers,
) {
  final out = Map<String, dynamic>.from(lane);
  final on = out.remove('isTimerOverridden') == true;
  final f = out.remove('customFocusMin');
  final b = out.remove('customBreakMin');
  if (on && f is int && b is int) {
    timers[out['id'] as String] = {'focusMin': f, 'breakMin': b};
  }
  return out;
}

/// 13 → 14: 진행 중인 시험이 템플릿 id 대신 시작할 때의 템플릿 복사본을
/// 가진다. 템플릿이 남아 있으면 그것을 넣고, 지워졌으면 이어 갈 단계를 알 수
/// 없으므로 진행 중인 시험을 비운다(측정이 영구히 잠기지 않게).
Map<String, dynamic> _v13ToV14(Map<String, dynamic> j) {
  final ex = j['activeExamRun'];
  if (ex is Map && ex['template'] == null) {
    final tpl = ((j['examTemplates'] as List?) ?? const [])
        .where((t) => t is Map && t['id'] == ex['templateId'])
        .firstOrNull;
    if (tpl == null) {
      j.remove('activeExamRun');
    } else {
      j['activeExamRun'] = {
        ...Map<String, dynamic>.from(ex)..remove('templateId'),
        'template': tpl,
      };
    }
  }
  j['schemaVersion'] = 14;
  return j;
}

/// 12 → 13: 예전 하루 시작 시각 이력(pastDayStarts)이 생겼다. 예전 저장본은
/// 바꾼 이력을 모르므로 비어 있는 그대로(모든 기록이 지금 값).
Map<String, dynamic> _v12ToV13(Map<String, dynamic> j) {
  j['schemaVersion'] = 13;
  return j;
}

/// 11 → 12: 주 시작 요일을 글자('월', '월요일' 등)에서 요일 번호(0=월 …
/// 6=일)로(알 수 없는 글자는 월요일). 하루 시작 시각은 그때 고를 수 있던
/// 값 중 가장 가까운 것으로(예전 나에게 맞추기는 자유 입력이었다). 지금은
/// 1분 단위로 고르지만(issues_1208b AE) 이 옮기기는 그때 그대로 둔다.
Map<String, dynamic> _v11ToV12(Map<String, dynamic> j) {
  final w = j['weekStartDay'];
  if (w is String) {
    const days = ['월', '화', '수', '목', '금', '토', '일'];
    final i = days.indexOf(w.trim().replaceAll('요일', ''));
    j['weekStartDay'] = i < 0 ? 0 : i;
  }
  const v12Choices = ['00:00', '03:00', '04:00', '05:00', '06:00'];
  final d = j['dayStartTime'];
  if (d is String && !v12Choices.contains(d)) {
    final m = StudyDateUtils.parseMinutesOfDay(d);
    j['dayStartTime'] = v12Choices.reduce(
      (a, b) =>
          (StudyDateUtils.parseMinutesOfDay(a) - m).abs() <=
              (StudyDateUtils.parseMinutesOfDay(b) - m).abs()
          ? a
          : b,
    );
  }
  j['schemaVersion'] = 12;
  return j;
}

/// 10 → 11: 측정 시계(measureClock: 시작·마지막 생존 시계)와 앱이 죽은 기록
/// 고치기(crashFixLogId, 기록의 lastAliveMs)가 생겼다. 예전 저장본에는 없으므로
/// 비어 있는 그대로 둔다. 진행 중이던 측정은 시계 없이 벽시계로 이어진다.
Map<String, dynamic> _v10ToV11(Map<String, dynamic> j) {
  j['schemaVersion'] = 11;
  return j;
}

/// 9 → 10: 영역을 이름 글자 대신 루트 노드 id로 가리킨다. 기간 우선순위의
/// 영역 순서(areaOrder)·안쪽 순서 키(innerLaneOrder), 영역 타이머(areaTimers)의
/// 키와 areaName → rootId. 이름이 같은 루트가 없으면 그 항목을 버린다.
Map<String, dynamic> _v9ToV10(Map<String, dynamic> j) {
  final rootIdByName = <String, String>{};
  for (final n in (j['nodes'] as List?) ?? const []) {
    final m = n as Map;
    if (m['parentId'] == null) {
      rootIdByName.putIfAbsent(m['name'] as String, () => m['id'] as String);
    }
  }
  final rules = j['periodPriorities'];
  if (rules is List) {
    j['periodPriorities'] = [
      for (final r in rules)
        {
          ...Map<String, dynamic>.from(r as Map),
          'areaOrder': [
            for (final name in (r['areaOrder'] as List?) ?? const [])
              ?rootIdByName[name],
          ],
          'innerLaneOrder': {
            for (final e in ((r['innerLaneOrder'] as Map?) ?? const {}).entries)
              ?rootIdByName[e.key]: e.value,
          },
        },
    ];
  }
  final timers = j['areaTimers'];
  if (timers is Map) {
    j['areaTimers'] = {
      for (final e in timers.entries)
        ?rootIdByName[e.key]: {
          ...Map<String, dynamic>.from(e.value as Map)..remove('areaName'),
          'rootId': rootIdByName[e.key],
        },
    };
  }
  j['schemaVersion'] = 10;
  return j;
}

/// 8 → 9: 처리하지 않은 결과 창(pendingStopResult)을 저장한다. 예전 저장본에는
/// 결과 창이 없으므로(저장하지 않았음) 버전만 올린다.
Map<String, dynamic> _v8ToV9(Map<String, dynamic> j) {
  j['schemaVersion'] = 9;
  return j;
}

/// 7 → 8: 시험 과목 결과(ExamOutcomeRow)에 그 과목을 시작한 시각(startMs)이
/// 생겼다. 진행 중이던 시험의 이미 끝난 과목은 시작 시각을 알 수 없어(일찍
/// 끝냈을 수 있음) 비워 두고, 기록할 때 시험 시작 시각을 쓴다.
Map<String, dynamic> _v7ToV8(Map<String, dynamic> j) {
  j['schemaVersion'] = 8;
  return j;
}

/// 6 → 7: 진행 중인 시험(activeExamRun)을 저장한다. 예전 저장본에는 진행 중인
/// 시험이 없으므로(저장하지 않았음) 버전만 올린다.
Map<String, dynamic> _v6ToV7(Map<String, dynamic> j) {
  j['schemaVersion'] = 7;
  return j;
}

/// 5 → 6: 트래커 '오늘 측정' 패널을 없애 접힘 상태(trackerPanelCollapsed)를 버린다.
/// 시험 칸에서 고른 템플릿(examTemplateId)이 생겼다. 없으면 첫 템플릿이라 넣지 않는다.
Map<String, dynamic> _v5ToV6(Map<String, dynamic> j) {
  j.remove('trackerPanelCollapsed');
  j['schemaVersion'] = 6;
  return j;
}

/// 4 → 5: 목표 그래프 관문·간선과 분석 그래프 연결이 코드 상수에서 상태로.
/// 예전 저장본에는 그 데이터가 없으므로 빈 값으로 둔다(코드 상수를 옮겨 넣지 않음).
Map<String, dynamic> _v4ToV5(Map<String, dynamic> j) {
  j.putIfAbsent('goalGates', () => <String, dynamic>{});
  j.putIfAbsent('goalEdges', () => <dynamic>[]);
  j.putIfAbsent('nodeLinks', () => <dynamic>[]);
  j['schemaVersion'] = 5;
  return j;
}

/// v3 → v4: 트래커 측정을 노드 트리의 노드 하나로, 기록을 구간 단위로.
/// - 대상(area·mid·laneId) → nodeId 하나. laneId는 같은 id의 트리 노드, area만
///   있으면 그 영역 루트, mid까지 있으면 영역 아래 그 이름의 노드.
/// - 기록(laneId·area) → nodeId. 예전 기록은 세션마다 구간 하나라 sessionId는
///   기록 id 그대로(일시정지 시간이 들어 있는 채로 남는다).
/// - 측정 중이던 것: 동시에 재던 하위 대상(children)은 버리고, 지금까지를 재던
///   노드의 구간 하나로 둔다(일시정지 중이면 닫힌 구간, 아니면 열린 구간).
///   언제 쉬었는지는 모르므로 쉰 시간(pauseAccMs)만큼 구간 시작을 늦춰 구간
///   길이가 잰 시간과 같게 한다.
Map<String, dynamic> _v3ToV4(Map<String, dynamic> j) {
  final raw = j['nodes'];
  final tree = NodeTree([
    if (raw is List)
      for (final e in raw) _legacyNode(e as Map),
  ]);

  String? nodeFor(Map m) {
    final lane = m['laneId'] as String?;
    if (lane != null && lane.isNotEmpty) return lane;
    final area = m['area'] as String?;
    if (area == null || area.isEmpty) return null;
    final root = tree.rootNamed(area);
    final rootId = root?.id ?? TreeNode.rootIdOf(area);
    final mid = m['mid'] as String?;
    if (mid != null && mid.isNotEmpty) {
      for (final k in tree.allKidsOf(rootId)) {
        if (k.name == mid) return k.id;
      }
    }
    return rootId;
  }

  final rawTarget = j['trackerTarget'];
  String? targetNode;
  String? targetBar;
  if (rawTarget is Map) {
    if (rawTarget.containsKey('nodeId')) {
      targetNode = rawTarget['nodeId'] as String?;
    } else {
      targetNode = nodeFor(rawTarget);
    }
    targetBar = rawTarget['barId'] as String?;
    j['trackerTarget'] = {'nodeId': targetNode, 'barId': targetBar};
  }

  final logs = j['trackerLogs'];
  if (logs is List) {
    j['trackerLogs'] = [
      for (final e in logs)
        if (e is Map)
          if (e.containsKey('sessionId'))
            Map<String, dynamic>.from(e)
          else
            {
              for (final kv in e.entries)
                if (kv.key != 'laneId' && kv.key != 'area')
                  kv.key as String: kv.value,
              'sessionId': e['id'],
              'nodeId': nodeFor(e),
            },
    ];
  }

  final run = j['activeRun'];
  if (run is Map && !run.containsKey('segments')) {
    final r = Map<String, dynamic>.from(run)..remove('children');
    final startMs = r['startMs'] as int;
    final pausedAt = r['pausedAtMs'] as int?;
    r['sessionId'] ??= 's_$startMs';
    final measuredFrom = startMs + ((r['pauseAccMs'] as int?) ?? 0);
    if (r['paused'] == true && pausedAt != null) {
      r['segments'] = [
        if (pausedAt > measuredFrom)
          {
            'nodeId': targetNode,
            'barId': targetBar,
            'startMs': measuredFrom,
            'endMs': pausedAt,
          },
      ];
    } else {
      r['segments'] = <Map<String, dynamic>>[];
      r['segStartMs'] = measuredFrom;
    }
    j['activeRun'] = r;
  }

  j['schemaVersion'] = 4;
  return j;
}

/// v2 → v3: 트래커 칸을 포모도로 | 스톱워치 | 시험 | 기록으로.
/// - timerMethod 'down'(카운트다운)은 포모도로 칸의 카운트다운 보기, 그 밖은 원판.
///   카운트다운만 쓰던 countdownMinutes는 버린다(포모도로 시간 규격을 같이 씀).
/// - 저장된 측정에는 종류를 붙인다: 'up'(카운트업)이면 스톱워치, 아니면 포모도로.
Map<String, dynamic> _v2ToV3(Map<String, dynamic> j) {
  final method = j.remove('timerMethod') as String?;
  j.remove('countdownMinutes');
  j['pomoView'] ??= method == 'down' ? 'countdown' : 'dial';
  final run = j['activeRun'];
  if (run is Map) {
    final r = Map<String, dynamic>.from(run);
    r['kind'] ??= method == 'up' ? 'stopwatch' : 'pomo';
    j['activeRun'] = r;
  }
  j['schemaVersion'] = 3;
  return j;
}

/// 중간 노드 id: 같은 부모·같은 이름이면 늘 같은 id (다시 돌려도 같게)
String migratedNodeId(String? parentId, String name) => 'n:$parentId/$name';

/// v1 → v2: 줄마다 저장돼 있던 area·path로 1층 노드 트리를 만들고, 줄에서는
/// area·path를 지운다(이제 트리에서 계산).
/// - path를 ' › '로 나눠 첫 칸은 영역 루트('A:영역'), 가운데는 중간 노드
///   (같은 부모·같은 이름은 하나), 마지막은 줄 id 그대로의 노드.
/// - 줄 순서가 노드 순서, 숨긴 줄은 숨긴 노드. 기간은 없음(무기한).
Map<String, dynamic> _v1ToV2(Map<String, dynamic> j) {
  final rawLanes = j['lanes'];
  if (rawLanes is List) {
    final existing = j['nodes'];
    var tree = NodeTree([
      if (existing is List)
        for (final e in existing) _legacyNode(e as Map),
    ]);
    final lanes = <Map<String, dynamic>>[];
    for (final e in rawLanes) {
      final lane = Map<String, dynamic>.from(e as Map);
      final id = lane['id'] as String;
      final area = (lane['area'] as String?)?.trim();
      final path = (lane['path'] as String?)?.trim();
      final parts = (lane['parts'] as List?)?.cast<String>() ?? const [];
      var names = (path != null && path.isNotEmpty)
          ? path
                .split('›')
                .map((x) => x.trim())
                .where((x) => x.isNotEmpty)
                .toList()
          : [...parts];
      final areaName = (area != null && area.isNotEmpty)
          ? area
          : (names.isNotEmpty ? names.first : '영역 없음');
      if (names.isEmpty || names.first != areaName) {
        names = [areaName, ...names];
      }
      if (names.length == 1) {
        names = [areaName, (lane['shortLabel'] as String?) ?? id];
      }
      if (!tree.contains(id)) {
        final (nodes, _) = tree.ensurePath(
          names,
          nowMs: _legacyCreatedAtMs,
          leafId: id,
          newId: migratedNodeId,
        );
        tree = NodeTree(nodes);
        if (lane['isHidden'] == true) {
          tree = NodeTree([
            for (final n in tree.nodes)
              n.id == id ? n.withHidden(_legacyCreatedAtMs) : n,
          ]);
        }
      }
      lane
        ..remove('area')
        ..remove('path');
      lanes.add(lane);
    }
    j['lanes'] = lanes;
    j['nodes'] = [for (final n in tree.nodes) n.toJson()];
  }
  j['schemaVersion'] = 2;
  return j;
}
