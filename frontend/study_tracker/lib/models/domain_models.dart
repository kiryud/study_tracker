import 'dart:math' as math;
import '../core/enum/app_enums.dart';
import '../core/utils/app_clock.dart';
import '../core/utils/study_date_utils.dart';
import 'node_tree.dart';

/// 1층 학습 대상(줄): 플래너에 계획을 그리는 끝 노드. 타이머 시간은 노드
/// (TreeNode.timer)에 둔다.
class LaneTarget {
  const LaneTarget({
    required this.id,
    required this.shortLabel,
    required this.colorHex,
    this.ownColor = false,
    this.isHidden = false,
    this.tree,
  });

  /// 색을 정할 데가 없을 때(위 줄·영역 색이 없음)의 줄 색
  static const fallbackColorHex = '#3150D0';

  /// 같은 id의 1층 트리 노드를 가리킨다.
  final String id;
  final String shortLabel;

  final String colorHex;

  /// 색을 따로 정했는지(issues_1208b AG). false면 영역 색을 따라간다: 영역
  /// 색이 바뀌면 이 줄 색도 같이 바뀐다.
  final bool ownColor;
  final bool isHidden;

  /// 영역·경로를 계산할 트리. 저장하지 않고 AppState가 붙여 준다.
  final NodeTree? tree;

  /// 영역 이름: 트리 루트의 이름
  String get area => tree?.rootOf(id)?.name ?? '';

  /// 경로: "수능 › 28학년도 수능 › 국어 › 독서·문학"
  String get path => tree?.pathOf(id) ?? '';

  LaneTarget withTree(NodeTree t) => identical(tree, t)
      ? this
      : LaneTarget(
          id: id,
          shortLabel: shortLabel,
          colorHex: colorHex,
          ownColor: ownColor,
          isHidden: isHidden,
          tree: t,
        );

  LaneTarget copyWith({
    String? shortLabel,
    String? colorHex,
    bool? ownColor,
    bool? isHidden,
  }) {
    return LaneTarget(
      id: id,
      shortLabel: shortLabel ?? this.shortLabel,
      colorHex: colorHex ?? this.colorHex,
      ownColor: ownColor ?? this.ownColor,
      isHidden: isHidden ?? this.isHidden,
      tree: tree,
    );
  }

  /// area·path·머리줄 이름은 트리에서 계산하므로 저장하지 않는다.
  Map<String, dynamic> toJson() => {
    'id': id,
    'shortLabel': shortLabel,
    'colorHex': colorHex,
    'ownColor': ownColor,
    'isHidden': isHidden,
  };

  factory LaneTarget.fromJson(Map<String, dynamic> j) => LaneTarget(
    id: j['id'] as String,
    shortLabel: j['shortLabel'] as String,
    colorHex: j['colorHex'] as String,
    ownColor: (j['ownColor'] as bool?) ?? false,
    isHidden: (j['isHidden'] as bool?) ?? false,
  );
}

/// 영역 관리 > 목표 그래프 및 노드 상세용 노드 (1층 / 2층)
class GoalNode {
  const GoalNode({
    required this.id,
    required this.layer,
    required this.path,
    required this.title,
    required this.x,
    required this.y,
    required this.done,
    required this.total,
    required this.unit,
    this.completed = false,
    this.zoom = false,
    this.isExternal = false,
    this.goals = const [],
    this.notes = const [],
    this.links = const [],
    this.treeNodeId,
  });

  final String id;
  final int layer;
  final String path;
  final String title;
  final double x;
  final double y;
  final int done;
  final int total;
  final String unit;
  final bool completed;
  final bool zoom;
  final bool isExternal;
  final List<String> goals;
  final List<String> notes; // explain (제2의 뇌 메모)
  final List<List<String>> links; // [종류, 대상 설명]

  /// 1층 칸이 가리키는 트리 노드 id. 칸 id와 같으면 비워 둔다
  /// (목업 NODEMAP: 'mathc' → 'math').
  final String? treeNodeId;

  /// 이 칸에 대응하는 트리 노드 id (1층만)
  String? get nodeIdInTree => layer == 1 ? (treeNodeId ?? id) : null;

  bool get isProgressFull => total > 0 ? done >= total : true;

  GoalNode copyWith({
    String? path,
    String? title,
    double? x,
    double? y,
    int? done,
    int? total,
    String? unit,
    bool? completed,
    bool? zoom,
    bool? isExternal,
    List<String>? goals,
    List<String>? notes,
    List<List<String>>? links,
  }) {
    return GoalNode(
      id: id,
      layer: layer,
      path: path ?? this.path,
      title: title ?? this.title,
      x: x ?? this.x,
      y: y ?? this.y,
      done: done ?? this.done,
      total: total ?? this.total,
      unit: unit ?? this.unit,
      completed: completed ?? this.completed,
      zoom: zoom ?? this.zoom,
      isExternal: isExternal ?? this.isExternal,
      goals: goals ?? this.goals,
      notes: notes ?? this.notes,
      links: links ?? this.links,
      treeNodeId: treeNodeId,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'layer': layer,
    'path': path,
    'title': title,
    'x': x,
    'y': y,
    'done': done,
    'total': total,
    'unit': unit,
    'completed': completed,
    'zoom': zoom,
    'isExternal': isExternal,
    'goals': goals,
    'notes': notes,
    'links': links,
    if (treeNodeId != null) 'treeNodeId': treeNodeId,
  };

  factory GoalNode.fromJson(Map<String, dynamic> j) => GoalNode(
    id: j['id'] as String,
    layer: j['layer'] as int,
    path: j['path'] as String,
    title: j['title'] as String,
    x: (j['x'] as num).toDouble(),
    y: (j['y'] as num).toDouble(),
    done: j['done'] as int,
    total: j['total'] as int,
    unit: j['unit'] as String,
    completed: (j['completed'] as bool?) ?? false,
    zoom: (j['zoom'] as bool?) ?? false,
    isExternal: (j['isExternal'] as bool?) ?? false,
    goals: (j['goals'] as List<dynamic>? ?? const []).cast<String>(),
    notes: (j['notes'] as List<dynamic>? ?? const []).cast<String>(),
    links: (j['links'] as List<dynamic>? ?? const [])
        .map((e) => (e as List<dynamic>).cast<String>())
        .toList(),
    treeNodeId: j['treeNodeId'] as String?,
  );
}

/// 시퀀스 선행 조건 문 ("n개 중 k개")
class SequenceGate {
  const SequenceGate({
    required this.id,
    required this.layer,
    required this.label,
    required this.sources,
    required this.requiredCount,
    required this.x,
    required this.y,
  });

  final String id;
  final int layer;
  final String label;
  final List<String> sources;
  final int requiredCount;
  final double x;
  final double y;

  Map<String, dynamic> toJson() => {
    'id': id,
    'layer': layer,
    'label': label,
    'sources': sources,
    'requiredCount': requiredCount,
    'x': x,
    'y': y,
  };

  factory SequenceGate.fromJson(Map<String, dynamic> j) => SequenceGate(
    id: j['id'] as String,
    layer: (j['layer'] as num?)?.toInt() ?? 1,
    label: (j['label'] as String?) ?? '',
    sources: (j['sources'] as List<dynamic>?)?.cast<String>() ?? const [],
    requiredCount: (j['requiredCount'] as num?)?.toInt() ?? 0,
    x: (j['x'] as num?)?.toDouble() ?? 0,
    y: (j['y'] as num?)?.toDouble() ?? 0,
  );
}

/// 목표 그래프 간선. [kind] 'seq'는 선행(from을 끝내야 to가 열림),
/// 'rel'은 같은 층의 연관 표시(잠금에 안 씀).
class GoalEdge {
  const GoalEdge({
    required this.layer,
    required this.from,
    required this.to,
    this.kind = 'seq',
  });

  final int layer;
  final String from;
  final String to;
  final String kind;

  bool get isSequence => kind == 'seq';

  Map<String, dynamic> toJson() => {
    'layer': layer,
    'from': from,
    'to': to,
    'kind': kind,
  };

  factory GoalEdge.fromJson(Map<String, dynamic> j) => GoalEdge(
    layer: (j['layer'] as num?)?.toInt() ?? 1,
    from: j['from'] as String,
    to: j['to'] as String,
    kind: (j['kind'] as String?) ?? 'seq',
  );
}

/// 분석 그래프의 노드 연결(두 줄 사이). [kind] 'same' 동일, 'rel' 연관.
class NodeLink {
  const NodeLink({required this.a, required this.b, required this.kind});

  final String a;
  final String b;
  final String kind;

  Map<String, dynamic> toJson() => {'a': a, 'b': b, 'kind': kind};

  factory NodeLink.fromJson(Map<String, dynamic> j) => NodeLink(
    a: j['a'] as String,
    b: j['b'] as String,
    kind: (j['kind'] as String?) ?? 'rel',
  );
}

/// ver.1.0.1 기간별 우선순위 (영역 순서 및 영역 안 대상 순서)
class PeriodPriorityRule {
  const PeriodPriorityRule({
    required this.id,
    required this.name,
    required this.startDay,
    required this.endDay,
    required this.areaOrder,
    this.innerLaneOrder = const {},
  });

  final String id;
  final String name;
  final int startDay;
  final int endDay;

  /// 영역(루트 노드 id) 순서. 없는 루트는 트리 순서대로 뒤에.
  final List<String> areaOrder;

  /// 영역(루트 노드 id)마다 그 안 대상(줄 id) 순서
  final Map<String, List<String>> innerLaneOrder;

  PeriodPriorityRule copyWith({
    String? name,
    int? startDay,
    int? endDay,
    List<String>? areaOrder,
    Map<String, List<String>>? innerLaneOrder,
  }) {
    return PeriodPriorityRule(
      id: id,
      name: name ?? this.name,
      startDay: startDay ?? this.startDay,
      endDay: endDay ?? this.endDay,
      areaOrder: areaOrder ?? this.areaOrder,
      innerLaneOrder: innerLaneOrder ?? this.innerLaneOrder,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'startDay': startDay,
    'endDay': endDay,
    'areaOrder': areaOrder,
    'innerLaneOrder': innerLaneOrder,
  };

  factory PeriodPriorityRule.fromJson(Map<String, dynamic> j) =>
      PeriodPriorityRule(
        id: j['id'] as String,
        name: j['name'] as String,
        startDay: j['startDay'] as int,
        endDay: j['endDay'] as int,
        areaOrder: (j['areaOrder'] as List<dynamic>).cast<String>(),
        innerLaneOrder:
            (j['innerLaneOrder'] as Map<String, dynamic>? ?? const {}).map(
              (k, v) => MapEntry(k, (v as List<dynamic>).cast<String>()),
            ),
      );
}

/// 날 번호 계산(그 순간에 쓰던 하루 시작 시각 기준, AppState.dayOf)
typedef DayOfMs = int Function(int epochMs);

/// 시작·끝 일시(epoch ms, 끝은 포함하지 않음)
typedef EpochRange = ({int startMs, int endMs});

/// 3층 기간 막대 계획. 종일 계획은 날(startDay~endDay)로, 시각 있는 계획은
/// 시작·끝 일시(startMs~endMs)로 저장한다(issues_1208 T).
class PlanBar {
  /// 종일 계획
  const PlanBar({
    required this.id,
    required this.laneId,
    required this.title,
    required this.kind,
    required this.startDay,
    required this.endDay,
    this.done = 0,
    this.total = 0,
    this.unit = '',
    this.isNew = false,
    this.connectReviewCycle = false,
    this.todoId,
  }) : startMs = null,
       endMs = null;

  /// 시각 있는 계획: 날은 일시에서 계산해 채운다(저장 안 함)
  PlanBar.timed({
    required this.id,
    required this.laneId,
    required this.title,
    required this.kind,
    required int this.startMs,
    required int this.endMs,
    required DayOfMs dayOf,
    this.done = 0,
    this.total = 0,
    this.unit = '',
    this.isNew = false,
    this.connectReviewCycle = false,
    this.todoId,
  }) : assert(endMs > startMs, '끝 일시가 시작보다 뒤여야 한다'),
       startDay = dayOf(startMs),
       endDay = dayOf(endMs - 1);

  const PlanBar._raw({
    required this.id,
    required this.laneId,
    required this.title,
    required this.kind,
    required this.startDay,
    required this.endDay,
    required this.done,
    required this.total,
    required this.unit,
    required this.isNew,
    required this.connectReviewCycle,
    required this.todoId,
    required this.startMs,
    required this.endMs,
  });

  final String id;
  final String laneId;
  final String title;
  final String kind;

  /// 첫날·끝날. 시각 있는 계획은 [startMs]·[endMs]에서 계산한 값.
  final int startDay;
  final int endDay;

  /// 시작·끝 일시(epoch ms, 시각 있는 계획만). 자정·하루 시작 시각을 넘어도
  /// 된다. 없으면 주·일 보기의 종일 줄에 놓인다.
  final int? startMs;
  final int? endMs;

  bool get isTimed => startMs != null;

  /// 하루 시작 시각이 바뀐 뒤 시각 있는 계획의 날을 다시 계산
  PlanBar withDaysFrom(DayOfMs dayOf) => !isTimed
      ? this
      : _with(startDay: dayOf(startMs!), endDay: dayOf(endMs! - 1));

  /// [days]일 옮기기(이월). 시각 있는 계획은 일시를 옮기고 날을 다시 계산.
  PlanBar shifted(int days, DayOfMs dayOf) {
    if (!isTimed) {
      return _with(startDay: startDay + days, endDay: endDay + days);
    }
    final d = days * Duration.millisecondsPerDay;
    return _with(startMs: startMs! + d, endMs: endMs! + d).withDaysFrom(dayOf);
  }

  PlanBar _with({int? startDay, int? endDay, int? startMs, int? endMs}) =>
      PlanBar._raw(
        id: id,
        laneId: laneId,
        title: title,
        kind: kind,
        startDay: startDay ?? this.startDay,
        endDay: endDay ?? this.endDay,
        done: done,
        total: total,
        unit: unit,
        isNew: isNew,
        connectReviewCycle: connectReviewCycle,
        todoId: todoId,
        startMs: startMs ?? this.startMs,
        endMs: endMs ?? this.endMs,
      );

  /// 직접 넣은 양. 이은 한 일 기록의 양은 더하지 않고 계산한다
  /// (PlanProgress.doneOf).
  final int done;
  final int total;
  final String unit;
  final bool isNew;
  final bool connectReviewCycle;

  /// 이 계획을 만든 투두. 있으면 진행은 그 투두의 완료로 계산한다.
  final String? todoId;

  PlanBar copyWith({
    String? laneId,
    String? title,
    String? kind,
    int? startDay,
    int? endDay,
    int? done,
    int? total,
    String? unit,
    bool? isNew,
    bool? connectReviewCycle,
  }) {
    return PlanBar._raw(
      id: id,
      laneId: laneId ?? this.laneId,
      title: title ?? this.title,
      kind: kind ?? this.kind,
      startDay: startDay ?? this.startDay,
      endDay: endDay ?? this.endDay,
      done: done ?? this.done,
      total: total ?? this.total,
      unit: unit ?? this.unit,
      isNew: isNew ?? this.isNew,
      connectReviewCycle: connectReviewCycle ?? this.connectReviewCycle,
      todoId: todoId,
      startMs: startMs,
      endMs: endMs,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'laneId': laneId,
    'title': title,
    'kind': kind,
    if (isTimed) ...{
      'startMs': startMs,
      'endMs': endMs,
    } else ...{
      'startDay': startDay,
      'endDay': endDay,
    },
    'done': done,
    'total': total,
    'unit': unit,
    'isNew': isNew,
    'connectReviewCycle': connectReviewCycle,
    if (todoId != null) 'todoId': todoId,
  };

  /// [dayOf]는 시각 있는 계획의 날 계산용
  factory PlanBar.fromJson(Map<String, dynamic> j, DayOfMs dayOf) {
    final s = j['startMs'], e = j['endMs'];
    final timed = s is int && e is int && e > s;
    return PlanBar._raw(
      id: j['id'] as String,
      laneId: j['laneId'] as String,
      title: j['title'] as String,
      kind: j['kind'] as String,
      startDay: timed ? dayOf(s) : j['startDay'] as int,
      endDay: timed ? dayOf(e - 1) : j['endDay'] as int,
      done: (j['done'] as int?) ?? 0,
      total: (j['total'] as int?) ?? 0,
      unit: (j['unit'] as String?) ?? '',
      isNew: (j['isNew'] as bool?) ?? false,
      connectReviewCycle: (j['connectReviewCycle'] as bool?) ?? false,
      todoId: j['todoId'] as String?,
      startMs: timed ? s : null,
      endMs: timed ? e : null,
    );
  }
}

/// 일정식 계획 (정확한 시간대). 시작·끝 일시로 저장한다(issues_1208 T).
class ScheduleBlock {
  const ScheduleBlock({
    required this.id,
    required this.startMs,
    required this.endMs,
    required this.laneId,
    required this.title,
  }) : assert(endMs > startMs, '끝 일시가 시작보다 뒤여야 한다');

  final String id;

  /// 시작·끝 일시(epoch ms). 날은 AppState.dayOf로 계산한다.
  final int startMs;
  final int endMs;
  final String laneId;
  final String title;

  Map<String, dynamic> toJson() => {
    'id': id,
    'startMs': startMs,
    'endMs': endMs,
    'laneId': laneId,
    'title': title,
  };

  factory ScheduleBlock.fromJson(Map<String, dynamic> j) => ScheduleBlock(
    id: j['id'] as String,
    startMs: j['startMs'] as int,
    endMs: j['endMs'] as int,
    laneId: j['laneId'] as String,
    title: j['title'] as String,
  );
}

/// 플래너 기록. "한 일"(시간 없음)은 날로, 시간 기록은 시작·끝 일시로
/// 저장한다(issues_1208 T).
class PlannerRecord {
  /// 시간 없는 "한 일"
  const PlannerRecord.untimed({
    required this.id,
    required int this.untimedDay,
    required this.laneId,
    required this.title,
    this.barId,
    this.amountText,
  }) : startMs = null,
       endMs = null,
       hasOverlapWarning = false;

  /// 시간 기록
  const PlannerRecord.timed({
    required this.id,
    required int this.startMs,
    required int this.endMs,
    required this.laneId,
    required this.title,
    this.barId,
    this.amountText,
    this.hasOverlapWarning = false,
  }) : assert(endMs > startMs, '끝 일시가 시작보다 뒤여야 한다'),
       untimedDay = null;

  final String id;

  /// "한 일"의 날. 시간 기록은 null(날은 AppState.recordDayOf).
  final int? untimedDay;

  /// 시간 기록의 시작·끝 일시(epoch ms)
  final int? startMs;
  final int? endMs;
  final String laneId;
  final String title;
  final String? barId;
  final String? amountText;
  final bool hasOverlapWarning;

  bool get isUntimedDid => untimedDay != null;

  int get durationMinutes =>
      isUntimedDid ? 0 : ((endMs! - startMs!) / 60000).round();

  Map<String, dynamic> toJson() => {
    'id': id,
    if (isUntimedDid)
      'day': untimedDay
    else ...{
      'startMs': startMs,
      'endMs': endMs,
    },
    'laneId': laneId,
    'title': title,
    'barId': barId,
    'amountText': amountText,
    'hasOverlapWarning': hasOverlapWarning,
  };

  factory PlannerRecord.fromJson(Map<String, dynamic> j) =>
      j['startMs'] is int && j['endMs'] is int
      ? PlannerRecord.timed(
          id: j['id'] as String,
          startMs: j['startMs'] as int,
          endMs: j['endMs'] as int,
          laneId: j['laneId'] as String,
          title: j['title'] as String,
          barId: j['barId'] as String?,
          amountText: j['amountText'] as String?,
          hasOverlapWarning: (j['hasOverlapWarning'] as bool?) ?? false,
        )
      : PlannerRecord.untimed(
          id: j['id'] as String,
          untimedDay: j['day'] as int,
          laneId: j['laneId'] as String,
          title: j['title'] as String,
          barId: j['barId'] as String?,
          amountText: j['amountText'] as String?,
        );
}

/// 확인 필요 / 사유를 남겨야 함 항목
class PlanCheckItem {
  const PlanCheckItem({
    required this.id,
    required this.day,
    required this.laneId,
    required this.title,
    required this.kindLabel,
    required this.status,
    this.planId,
  });

  final String id;
  final int day;
  final String laneId;
  final String title;
  final String kindLabel;
  final PlanCheckStatus status;

  /// 이 확인 필요를 만든 계획(PlanBar·ScheduleBlock의 id). 직접 만든 것은 null.
  final String? planId;

  bool get isOpen => status == .pending || status == .needReason;

  PlanCheckItem copyWith({PlanCheckStatus? status}) => PlanCheckItem(
    id: id,
    day: day,
    laneId: laneId,
    title: title,
    kindLabel: kindLabel,
    status: status ?? this.status,
    planId: planId,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'day': day,
    'laneId': laneId,
    'title': title,
    'kindLabel': kindLabel,
    'status': status.key,
    if (planId != null) 'planId': planId,
  };

  factory PlanCheckItem.fromJson(Map<String, dynamic> j) => PlanCheckItem(
    id: j['id'] as String,
    day: j['day'] as int,
    laneId: j['laneId'] as String,
    title: j['title'] as String,
    kindLabel: j['kindLabel'] as String,
    status: PlanCheckStatus.fromKey(j['status'] as String?),
    planId: j['planId'] as String?,
  );
}

/// 독립 기간 사유 기록
class ReasonPeriod {
  const ReasonPeriod({
    required this.id,
    required this.startDay,
    required this.endDay,
    required this.text,
  });

  final String id;
  final int startDay;
  final int endDay;
  final String text;

  int get spanDays => (endDay - startDay + 1).clamp(1, 3650);

  Map<String, dynamic> toJson() => {
    'id': id,
    'startDay': startDay,
    'endDay': endDay,
    'text': text,
  };

  factory ReasonPeriod.fromJson(Map<String, dynamic> j) => ReasonPeriod(
    id: j['id'] as String,
    startDay: j['startDay'] as int,
    endDay: j['endDay'] as int,
    text: j['text'] as String,
  );
}

/// 주간 기간 템플릿
class PeriodTemplate {
  const PeriodTemplate({
    required this.id,
    required this.name,
    required this.startDay,
    required this.endDay,
    this.note = '',
    required this.colorHex,
    required this.days,
    this.warning = '',
  }) : assert(startDay <= endDay, '기간이 거꾸로'),
       assert(days.length == 7, '한 주는 월~일 7칸');

  /// 새로 만든 템플릿의 색
  static const defaultColorHex = '#7A4FD0';

  final String id;
  final String name;

  /// 적용 기간(첫날·끝날 포함)
  final int startDay;
  final int endDay;

  /// 메모(예: 공휴일·개교기념일 반영)
  final String note;
  final String colorHex;

  /// 월~일 7칸. "이름 시작–끝"(예: 수업 9–13)이면 주·일 보기에 고정 일정으로
  /// 깔린다(occupancy.dart).
  final List<String> days;
  final String warning;

  /// 카드에 보일 기간 줄: "9월 1일 ~ 12월 19일 · 메모"
  String get periodText {
    final span =
        '${StudyDateUtils.formatMonthDay(startDay)} ~ ${StudyDateUtils.formatMonthDay(endDay)}';
    return note.isEmpty ? span : '$span · $note';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'startDay': startDay,
    'endDay': endDay,
    if (note.isNotEmpty) 'note': note,
    'colorHex': colorHex,
    'days': days,
    if (warning.isNotEmpty) 'warning': warning,
  };

  factory PeriodTemplate.fromJson(Map<String, dynamic> j) => PeriodTemplate(
    id: j['id'] as String,
    name: j['name'] as String,
    startDay: j['startDay'] as int,
    endDay: j['endDay'] as int,
    note: (j['note'] as String?) ?? '',
    colorHex: j['colorHex'] as String,
    days: (j['days'] as List<dynamic>).cast<String>(),
    warning: (j['warning'] as String?) ?? '',
  );
}

/// 트래커 측정 대상: 노드 트리의 노드 하나(깊이 제한 없음, 중간 노드도 됨).
/// 경로·영역은 저장하지 않고 [nodeId]로 트리에서 계산한다.
class TrackerTarget {
  const TrackerTarget({this.nodeId, this.barId});

  final String? nodeId;
  final String? barId;

  bool get hasAny => nodeId != null && nodeId!.isNotEmpty;

  Map<String, dynamic> toJson() => {'nodeId': nodeId, 'barId': barId};

  factory TrackerTarget.fromJson(Map<String, dynamic> j) => TrackerTarget(
    nodeId: j['nodeId'] as String?,
    barId: j['barId'] as String?,
  );
}

/// 측정 중 닫힌 구간: 노드 하나를 끊김 없이 잰 시간.
/// 재는 노드가 바뀌거나 일시정지하면 닫힌다.
class TimerSegment {
  const TimerSegment({
    this.nodeId,
    this.barId,
    required this.startMs,
    required this.endMs,
  });

  final String? nodeId;
  final String? barId;
  final int startMs;
  final int endMs;

  double get seconds => ((endMs - startMs) / 1000.0).clamp(0, 864000);

  TimerSegment shifted(int deltaMs) => TimerSegment(
    nodeId: nodeId,
    barId: barId,
    startMs: startMs + deltaMs,
    endMs: endMs + deltaMs,
  );

  Map<String, dynamic> toJson() => {
    'nodeId': nodeId,
    'barId': barId,
    'startMs': startMs,
    'endMs': endMs,
  };

  factory TimerSegment.fromJson(Map<String, dynamic> j) => TimerSegment(
    nodeId: j['nodeId'] as String?,
    barId: j['barId'] as String?,
    startMs: j['startMs'] as int,
    endMs: j['endMs'] as int,
  );
}

/// 실행 중인 일반 타이머 세션 (시작 즉시 저장되어 앱 강제 종료 복구 지원).
///
/// 한 번에 노드 하나만 잰다. 재는 노드는 [AppState.trackerTarget]이고, 그
/// 노드를 재기 시작한 때가 [segStartMs]다. 노드를 바꾸거나 일시정지하면 열린
/// 포모도로 사이클 한 바퀴: 집중 [focusMs] 뒤 휴식, 합 [totalMs]
class PomodoroCycle {
  const PomodoroCycle({required this.focusMs, required this.breakMs})
    : assert(focusMs > 0 && breakMs >= 0);

  final int focusMs;
  final int breakMs;
  int get totalMs => focusMs + breakMs;
}

/// 구간을 닫아 [segments]에 넣는다.
/// 예전 하루 시작 시각: [untilMs] 순간 전까지 [value]를 썼다. 하루 시작
/// 시각을 바꿔도 그 전 기록은 그때 쓰던 값으로 날짜를 센다.
class DayStartSpan {
  const DayStartSpan({required this.untilMs, required this.value});

  final int untilMs;
  final String value;

  Map<String, dynamic> toJson() => {'untilMs': untilMs, 'value': value};

  factory DayStartSpan.fromJson(Map<String, dynamic> j) =>
      DayStartSpan(untilMs: j['untilMs'] as int, value: j['value'] as String);
}

/// 측정 시계: 측정을 시작할 때 읽은 시계([anchor])와 측정 중 마지막으로 앱이
/// 살아 있던 때([alive], 30초마다). 측정 중 시각은 [timelineAt]으로 단조 시계를
/// 따라 흘러 기기 시각을 바꿔도 경과가 변하지 않는다. 멈출 때 벽시계에 맞춰
/// 거꾸로 옮긴다([shiftToWallAt]).
class MeasureClock {
  const MeasureClock({required this.anchor, required this.alive});

  factory MeasureClock.startAt(ClockStamp r) =>
      MeasureClock(anchor: r, alive: r);

  /// 이 간격마다 [alive]를 새로 저장한다(앱이 죽으면 여기까지 기록)
  static const aliveEveryMs = 30000;

  final ClockStamp anchor;
  final ClockStamp alive;

  /// [r]을 읽은 때의 측정 시각. 같은 부팅이면 시작 벽시계 + 단조 경과,
  /// 다른 부팅이면 단조 시계를 이어 쓸 수 없어 벽시계.
  int timelineAt(ClockStamp r) => r.boot.sameBootAs(anchor.boot)
      ? anchor.wallMs + (r.monoMs - anchor.monoMs)
      : r.wallMs;

  /// 측정 시각을 [r] 때의 벽시계에 맞추려면 더할 값
  int shiftToWallAt(ClockStamp r) => r.wallMs - timelineAt(r);

  /// 앱이 마지막으로 살아 있던 측정 시각
  int get aliveTimelineMs => timelineAt(alive);

  bool aliveIsStale(ClockStamp r) =>
      !r.boot.sameBootAs(alive.boot) || r.monoMs - alive.monoMs >= aliveEveryMs;

  MeasureClock withAlive(ClockStamp r) =>
      MeasureClock(anchor: anchor, alive: r);

  Map<String, dynamic> toJson() => {
    'anchor': anchor.toJson(),
    'alive': alive.toJson(),
  };

  factory MeasureClock.fromJson(Map<String, dynamic> j) => MeasureClock(
    anchor: ClockStamp.fromJson(Map<String, dynamic>.from(j['anchor'] as Map)),
    alive: ClockStamp.fromJson(Map<String, dynamic>.from(j['alive'] as Map)),
  );
}

class ActiveTimerRun {
  const ActiveTimerRun({
    required this.startMs,
    String? sessionId,
    this.kind = TimerKind.pomo,
    this.pauseAccMs = 0,
    this.paused = false,
    this.pausedAtMs,
    this.pauses = 0,
    this.laps = const [],
    this.segStartMs,
    this.segments = const [],
    this.focusMin,
    this.breakMin,
  }) : sessionId = sessionId ?? 's_$startMs';

  final int startMs;
  final String sessionId;

  /// 시작한 칸(포모도로 | 스톱워치). 측정 중에는 다른 칸으로 못 바꾼다.
  final TimerKind kind;
  final int pauseAccMs;
  final bool paused;
  final int? pausedAtMs;
  final int pauses;

  /// 스톱워치 구간
  final List<LapRecord> laps;

  /// 열린 구간 시작. 없으면 마지막 닫힌 구간 끝(없으면 측정 시작)부터.
  final int? segStartMs;

  /// 이번 세션에서 닫힌 구간
  final List<TimerSegment> segments;

  /// 세션을 시작할 때 정한 집중·휴식 시간. 측정 중 노드를 바꿔도 그대로.
  final int? focusMin;
  final int? breakMin;

  /// 지금 열린 구간의 시작. 일시정지 중이면 null.
  int? get openSegStart => paused
      ? null
      : (segStartMs ?? (segments.isEmpty ? startMs : segments.last.endMs));

  double elapsedSecondsAt(int nowMs) {
    final effectiveNow = paused ? (pausedAtMs ?? nowMs) : nowMs;
    final ms = effectiveNow - startMs - pauseAccMs;
    return ms < 0 ? 0 : ms / 1000.0;
  }

  /// 열린 구간을 [atMs]에 닫은 구간 목록(열린 구간이 없으면 그대로).
  /// [cycle]이 있으면(포모도로 사이클) 휴식에 걸친 부분은 빼고 집중 부분만
  /// 구간으로 남긴다. 휴식은 기록하지 않고 빈 구간으로 드러난다.
  List<TimerSegment> segmentsClosedAt(
    int atMs, {
    required String? nodeId,
    String? barId,
    PomodoroCycle? cycle,
  }) {
    final s = openSegStart;
    if (s == null || atMs <= s) return segments;
    TimerSegment seg(int a, int b) =>
        TimerSegment(nodeId: nodeId, barId: barId, startMs: a, endMs: b);
    if (cycle == null) return [...segments, seg(s, atMs)];
    // 열린 구간 안에는 일시정지가 없으므로 측정 경과(일시정지 뺀 시간)와
    // 벽시계가 같은 속도로 흐른다: 경과 축에서 집중 칸을 잘라 벽시계로 옮긴다.
    final e0 = s - startMs - pauseAccMs;
    final e1 = atMs - startMs - pauseAccMs;
    final out = [...segments];
    for (var k = e0 ~/ cycle.totalMs; k * cycle.totalMs < e1; k++) {
      final a = math.max(e0, k * cycle.totalMs);
      final b = math.min(e1, k * cycle.totalMs + cycle.focusMs);
      if (b > a) out.add(seg(s + (a - e0), s + (b - e0)));
    }
    return out;
  }

  ActiveTimerRun copyWith({
    int? pauseAccMs,
    bool? paused,
    int? pausedAtMs,
    int? pauses,
    List<LapRecord>? laps,
    int? segStartMs,
    bool clearSegStart = false,
    List<TimerSegment>? segments,
  }) {
    return ActiveTimerRun(
      startMs: startMs,
      sessionId: sessionId,
      kind: kind,
      pauseAccMs: pauseAccMs ?? this.pauseAccMs,
      paused: paused ?? this.paused,
      pausedAtMs: pausedAtMs ?? this.pausedAtMs,
      pauses: pauses ?? this.pauses,
      laps: laps ?? this.laps,
      segStartMs: clearSegStart ? null : (segStartMs ?? this.segStartMs),
      segments: segments ?? this.segments,
      focusMin: focusMin,
      breakMin: breakMin,
    );
  }

  Map<String, dynamic> toJson() => {
    'startMs': startMs,
    'sessionId': sessionId,
    'kind': kind.key,
    'pauseAccMs': pauseAccMs,
    'paused': paused,
    'pausedAtMs': pausedAtMs,
    'pauses': pauses,
    'laps': laps.map((e) => e.toJson()).toList(),
    'segStartMs': segStartMs,
    'segments': segments.map((e) => e.toJson()).toList(),
    'focusMin': focusMin,
    'breakMin': breakMin,
  };

  factory ActiveTimerRun.fromJson(Map<String, dynamic> j) => ActiveTimerRun(
    startMs: j['startMs'] as int,
    sessionId: j['sessionId'] as String?,
    kind: TimerKind.fromKey(j['kind'] as String?),
    laps: _lapsFromJson(j['laps']),
    pauseAccMs: (j['pauseAccMs'] as int?) ?? 0,
    paused: (j['paused'] as bool?) ?? false,
    pausedAtMs: j['pausedAtMs'] as int?,
    pauses: (j['pauses'] as int?) ?? 0,
    segStartMs: j['segStartMs'] as int?,
    segments: (j['segments'] as List<dynamic>? ?? const [])
        .map((e) => TimerSegment.fromJson(e as Map<String, dynamic>))
        .toList(),
    focusMin: j['focusMin'] as int?,
    breakMin: j['breakMin'] as int?,
  );
}

/// 트래커 측정 기록: 구간 하나(노드 하나를 끊김 없이 잰 시간).
/// 한 번 측정(세션)은 [sessionId]가 같은 구간 여럿이다. 상위 노드 시간은
/// 저장하지 않고, 그 노드와 자손 구간을 더해 계산한다.
/// 플래너 한 일과 1:1 공유 가능.
class TrackerLogEntry {
  const TrackerLogEntry({
    required this.id,
    String? sessionId,
    required this.startMs,
    this.endMs,
    this.nodeId,
    this.barId,
    this.registered = false,
    this.kind = '일반',
    this.title = '',
    this.isExam = false,
    this.crashed = false,
    this.lastAliveMs,
    this.laps = const [],
  }) : sessionId = sessionId ?? id,
       assert(!crashed || endMs == null, '앱이 죽은 기록은 끝 시각이 비어 있다');

  final String id;
  final String sessionId;
  final int startMs;
  final int? endMs;
  final String? nodeId;
  final String? barId;
  final bool registered;
  final String kind;
  final String title;
  final bool isExam;

  /// 재던 중에 앱이 죽어 끝 시각을 모르는 기록(끝은 비어 있고 고쳐야 함)
  final bool crashed;

  /// 앱이 죽은 기록: 앱이 마지막으로 살아 있던 시각(고칠 때 끝 시각의 처음 값)
  final int? lastAliveMs;

  /// 스톱워치 구간 또는 그 과목의 시험 랩(세션의 첫 구간에만)
  final List<LapRecord> laps;

  double get durationSeconds =>
      endMs == null ? 0 : ((endMs! - startMs) / 1000.0).clamp(0, 864000);

  /// 재던 중에 앱이 죽은 기록으로: 끝 시각을 비우고 마지막 생존 시각을 남긴다
  TrackerLogEntry asCrashed({required int? lastAliveMs}) => TrackerLogEntry(
    id: id,
    sessionId: sessionId,
    startMs: startMs,
    nodeId: nodeId,
    barId: barId,
    registered: false,
    kind: kind,
    title: title,
    isExam: isExam,
    crashed: true,
    lastAliveMs: lastAliveMs,
    laps: laps,
  );

  TrackerLogEntry copyWith({
    int? startMs,
    int? endMs,
    String? nodeId,
    String? barId,
    bool? registered,
    String? title,
    bool? crashed,
  }) {
    return TrackerLogEntry(
      id: id,
      sessionId: sessionId,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      nodeId: nodeId ?? this.nodeId,
      barId: barId ?? this.barId,
      registered: registered ?? this.registered,
      kind: kind,
      title: title ?? this.title,
      isExam: isExam,
      crashed: crashed ?? this.crashed,
      lastAliveMs: lastAliveMs,
      laps: laps,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'sessionId': sessionId,
    'startMs': startMs,
    'endMs': endMs,
    'nodeId': nodeId,
    'barId': barId,
    'registered': registered,
    'kind': kind,
    'title': title,
    'isExam': isExam,
    'crashed': crashed,
    'lastAliveMs': ?lastAliveMs,
    if (laps.isNotEmpty) 'laps': laps.map((e) => e.toJson()).toList(),
  };

  factory TrackerLogEntry.fromJson(Map<String, dynamic> j) => TrackerLogEntry(
    id: j['id'] as String,
    sessionId: j['sessionId'] as String?,
    startMs: j['startMs'] as int,
    endMs: j['endMs'] as int?,
    nodeId: j['nodeId'] as String?,
    barId: j['barId'] as String?,
    registered: (j['registered'] as bool?) ?? false,
    kind: (j['kind'] as String?) ?? '일반',
    title: (j['title'] as String?) ?? '',
    isExam: (j['isExam'] as bool?) ?? false,
    crashed: (j['crashed'] as bool?) ?? false,
    lastAliveMs: j['lastAliveMs'] as int?,
    laps: _lapsFromJson(j['laps']),
  );
}

/// 시험 타이머 항목 (과목 또는 쉬는 시간)
class ExamStepItem {
  const ExamStepItem({
    this.subjectName,
    this.minutes = 0,
    this.laneId,
    this.breakMinutes,
    this.breakLabel,
  });

  final String? subjectName;
  final int minutes;
  final String? laneId;
  final int? breakMinutes;
  final String? breakLabel;

  bool get isTest => subjectName != null && subjectName!.isNotEmpty;

  /// 화면에 보이는 단계 이름: 과목 이름, 쉬는 시간이면 그 이름(없으면 '쉬는 시간')
  String get label => isTest ? subjectName! : (breakLabel ?? '쉬는 시간');

  /// 쉬는 시간 길이를 안 정했을 때
  static const defaultBreakMinutes = 10;

  /// 이 단계의 길이(과목은 시험 시간, 쉬는 시간은 쉬는 시간)
  int get durationMs =>
      (isTest ? minutes : (breakMinutes ?? defaultBreakMinutes)) * 60000;

  Map<String, dynamic> toJson() => {
    'subjectName': subjectName,
    'minutes': minutes,
    'laneId': laneId,
    'breakMinutes': breakMinutes,
    'breakLabel': breakLabel,
  };

  factory ExamStepItem.fromJson(Map<String, dynamic> j) => ExamStepItem(
    subjectName: j['subjectName'] as String?,
    minutes: (j['minutes'] as int?) ?? 0,
    laneId: j['laneId'] as String?,
    breakMinutes: j['breakMinutes'] as int?,
    breakLabel: j['breakLabel'] as String?,
  );
}

/// 시험 템플릿 (단일 / 복합)
class ExamTemplate {
  const ExamTemplate({
    required this.id,
    required this.name,
    required this.kind,
    required this.area,
    required this.items,
  });

  final String id;
  final String name;
  final ExamKind kind;
  final String area;
  final List<ExamStepItem> items;

  List<ExamStepItem> get testOnlyItems => items.where((e) => e.isTest).toList();
  int get totalTestMinutes => testOnlyItems.fold(0, (a, b) => a + b.minutes);

  /// [stepIndex] 단계까지 나온 과목 중 마지막 과목의 순번(0부터). 쉬는 시간이면
  /// 막 끝난 과목, 아직 과목이 없으면 -1.
  int testOrderAt(int stepIndex) =>
      items.take(stepIndex + 1).where((i) => i.isTest).length - 1;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'kind': kind.key,
    'area': area,
    'items': items.map((e) => e.toJson()).toList(),
  };

  factory ExamTemplate.fromJson(Map<String, dynamic> j) => ExamTemplate(
    id: j['id'] as String,
    name: j['name'] as String,
    kind: ExamKind.fromKey(j['kind'] as String?),
    area: j['area'] as String,
    items: (j['items'] as List<dynamic>)
        .map((e) => ExamStepItem.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

/// 구간(랩) 기록. 시험 타이머와 스톱워치가 같이 쓴다.
/// - [elapsedSeconds]: 측정(시험은 그 과목) 시작부터 구간을 끊은 때까지
/// - [name]: 그 구간이 무엇이었는지. 찍을 때는 '랩 N'·'구간 N', 나중에 고친다.
/// - [subject]: 시험 과목(스톱워치는 없음)
class LapRecord {
  const LapRecord({
    required this.name,
    required this.elapsedSeconds,
    this.subject,
  });

  final String name;
  final double elapsedSeconds;
  final String? subject;

  LapRecord copyWith({String? name}) => LapRecord(
    name: name ?? this.name,
    elapsedSeconds: elapsedSeconds,
    subject: subject,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'elapsedSeconds': elapsedSeconds,
    if (subject != null) 'subject': subject,
  };

  factory LapRecord.fromJson(Map<String, dynamic> j) => LapRecord(
    name: (j['name'] as String?) ?? '',
    elapsedSeconds: ((j['elapsedSeconds'] as num?) ?? 0).toDouble(),
    subject: j['subject'] as String?,
  );

  @override
  bool operator ==(Object other) =>
      other is LapRecord &&
      other.name == name &&
      other.elapsedSeconds == elapsedSeconds &&
      other.subject == subject;

  @override
  int get hashCode => Object.hash(name, elapsedSeconds, subject);
}

List<LapRecord> _lapsFromJson(Object? raw) => [
  for (final e in (raw as List<dynamic>? ?? const []))
    LapRecord.fromJson(e as Map<String, dynamic>),
];

class ExamOutcomeRow {
  const ExamOutcomeRow({
    required this.subjectName,
    required this.plannedMinutes,
    this.laneId,
    this.usedSeconds,
    this.skipped = false,
    this.startMs,
  });

  final String subjectName;
  final int plannedMinutes;
  final String? laneId;
  final double? usedSeconds;
  final bool skipped;

  /// 이 과목을 시작한 시각(단계 시작). 치르지 않았으면 null.
  final int? startMs;

  Map<String, dynamic> toJson() => {
    'subjectName': subjectName,
    'plannedMinutes': plannedMinutes,
    'laneId': laneId,
    'usedSeconds': usedSeconds,
    'skipped': skipped,
    'startMs': startMs,
  };

  factory ExamOutcomeRow.fromJson(Map<String, dynamic> j) => ExamOutcomeRow(
    subjectName: j['subjectName'] as String,
    plannedMinutes: j['plannedMinutes'] as int,
    laneId: j['laneId'] as String?,
    usedSeconds: (j['usedSeconds'] as num?)?.toDouble(),
    skipped: (j['skipped'] as bool?) ?? false,
    startMs: j['startMs'] as int?,
  );

  ExamOutcomeRow copyWith({double? usedSeconds, bool? skipped, int? startMs}) =>
      ExamOutcomeRow(
        subjectName: subjectName,
        plannedMinutes: plannedMinutes,
        laneId: laneId,
        usedSeconds: usedSeconds ?? this.usedSeconds,
        skipped: skipped ?? this.skipped,
        startMs: startMs ?? this.startMs,
      );
}

class ActiveExamRun {
  const ActiveExamRun({
    required this.template,
    required this.stepIndex,
    required this.stepStartMs,
    required this.overallStartMs,
    required this.outcomes,
    this.laps = const [],
  });

  /// 시작할 때의 템플릿(복사본). 템플릿을 고치거나 지워도 진행 중인 시험은
  /// 이것으로 끝까지 간다.
  final ExamTemplate template;

  String get templateId => template.id;
  final int stepIndex;
  final int stepStartMs;
  final int overallStartMs;
  final List<ExamOutcomeRow> outcomes;
  final List<LapRecord> laps;

  /// 지금 단계가 끝나는 시각
  int stepEndMs(ExamTemplate tpl) =>
      stepStartMs + tpl.items[stepIndex].durationMs;

  /// [nowMs]에 지금 단계에서 지난 시간(0 ~ 단계 길이)
  int stepElapsedMsAt(int nowMs) =>
      (nowMs - stepStartMs).clamp(0, template.items[stepIndex].durationMs);

  /// [nowMs]에 시험 전체에서 지난 비율(0~1): 앞 단계들의 길이 + 지금 단계에서
  /// 지난 시간을 모든 단계 길이의 합으로 나눈다(앞 단계를 일찍 끝냈어도 그
  /// 단계는 다 지난 것으로 본다).
  double overallFractionAt(int nowMs) {
    final items = template.items;
    final total = items.fold<int>(0, (a, i) => a + i.durationMs);
    if (total <= 0) return 0;
    final before = items
        .take(stepIndex)
        .fold<int>(0, (a, i) => a + i.durationMs);
    return ((before + stepElapsedMsAt(nowMs)) / total).clamp(0.0, 1.0);
  }

  Map<String, dynamic> toJson() => {
    'template': template.toJson(),
    'stepIndex': stepIndex,
    'stepStartMs': stepStartMs,
    'overallStartMs': overallStartMs,
    'outcomes': outcomes.map((e) => e.toJson()).toList(),
    'laps': laps.map((e) => e.toJson()).toList(),
  };

  factory ActiveExamRun.fromJson(Map<String, dynamic> j) => ActiveExamRun(
    template: ExamTemplate.fromJson(
      Map<String, dynamic>.from(j['template'] as Map),
    ),
    stepIndex: j['stepIndex'] as int,
    stepStartMs: j['stepStartMs'] as int,
    overallStartMs: j['overallStartMs'] as int,
    outcomes: [
      for (final e in j['outcomes'] as List)
        ExamOutcomeRow.fromJson(e as Map<String, dynamic>),
    ],
    laps: [
      for (final e in (j['laps'] as List?) ?? const [])
        LapRecord.fromJson(e as Map<String, dynamic>),
    ],
  );

  ActiveExamRun copyWith({
    int? stepIndex,
    int? stepStartMs,
    List<ExamOutcomeRow>? outcomes,
    List<LapRecord>? laps,
  }) {
    return ActiveExamRun(
      template: template,
      stepIndex: stepIndex ?? this.stepIndex,
      stepStartMs: stepStartMs ?? this.stepStartMs,
      overallStartMs: overallStartMs,
      outcomes: outcomes ?? this.outcomes,
      laps: laps ?? this.laps,
    );
  }
}

/// 측정 종료 시 뜨는 등록 결과 창 데이터
class StopResultPayload {
  const StopResultPayload({
    required this.startMs,
    required this.endMs,
    required this.totalSeconds,
    this.pauses = 0,
    this.target,
    this.examOutcomes,
    this.laps = const [],
    this.examName,
    this.sessionId,
    this.segments = const [],
  });

  final int startMs;
  final int endMs;
  final double totalSeconds;
  final int pauses;

  /// 멈출 때 재던 대상
  final TrackerTarget? target;
  final String? sessionId;

  /// 이번 세션의 구간(일반 측정). 계층별 시간과 기록 저장에 쓴다.
  final List<TimerSegment> segments;
  final List<ExamOutcomeRow>? examOutcomes;

  /// 시험 랩 또는 스톱워치 구간
  final List<LapRecord> laps;
  final String? examName;

  bool get isExam => examOutcomes != null;

  /// 결과 창에서 [chosen]을 대상으로 골랐을 때 플래너에 등록할 기록이 하나라도
  /// 있는지. 노드가 있는 구간(시험은 과목)이 있거나 고른 대상이 있으면 된다.
  bool canRegisterWith(TrackerTarget? chosen) =>
      chosen?.hasAny == true ||
      (isExam
          ? examOutcomes!.any((o) => o.laneId != null)
          : segments.any((s) => s.nodeId != null));

  /// 모든 시각을 [deltaMs]만큼 옮긴 결과(측정 시각 → 벽시계)
  StopResultPayload shifted(int deltaMs) => deltaMs == 0
      ? this
      : StopResultPayload(
          startMs: startMs + deltaMs,
          endMs: endMs + deltaMs,
          totalSeconds: totalSeconds,
          pauses: pauses,
          target: target,
          examOutcomes: examOutcomes == null
              ? null
              : [
                  for (final o in examOutcomes!)
                    o.startMs == null
                        ? o
                        : o.copyWith(startMs: o.startMs! + deltaMs),
                ],
          laps: laps,
          examName: examName,
          sessionId: sessionId,
          segments: [for (final s in segments) s.shifted(deltaMs)],
        );

  Map<String, dynamic> toJson() => {
    'startMs': startMs,
    'endMs': endMs,
    'totalSeconds': totalSeconds,
    'pauses': pauses,
    'target': target?.toJson(),
    'sessionId': sessionId,
    'segments': [for (final s in segments) s.toJson()],
    'examOutcomes': examOutcomes?.map((e) => e.toJson()).toList(),
    'laps': [for (final l in laps) l.toJson()],
    'examName': examName,
  };

  factory StopResultPayload.fromJson(Map<String, dynamic> j) =>
      StopResultPayload(
        startMs: j['startMs'] as int,
        endMs: j['endMs'] as int,
        totalSeconds: (j['totalSeconds'] as num).toDouble(),
        pauses: (j['pauses'] as int?) ?? 0,
        target: j['target'] is Map
            ? TrackerTarget.fromJson(Map<String, dynamic>.from(j['target']))
            : null,
        sessionId: j['sessionId'] as String?,
        segments: [
          for (final e in (j['segments'] as List?) ?? const [])
            TimerSegment.fromJson(Map<String, dynamic>.from(e as Map)),
        ],
        examOutcomes: (j['examOutcomes'] as List?)
            ?.map(
              (e) =>
                  ExamOutcomeRow.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList(),
        laps: [
          for (final e in (j['laps'] as List?) ?? const [])
            LapRecord.fromJson(Map<String, dynamic>.from(e as Map)),
        ],
        examName: j['examName'] as String?,
      );
}

/// 리마인더: 루틴
class RoutineEntry {
  const RoutineEntry({
    required this.id,
    required this.title,
    this.doneDays = const {},
    this.weekdays = everyDay,
    this.qtyUnit,
    this.qtyGoal,
    this.qtyDay,
    this.qtyVal = 0,
    this.startDay,
    this.nodeId,
  }) : assert(qtyVal >= 0);

  /// 지난 며칠을 보여 주는가(리마인더 줄의 칸 수)
  static const historyDays = 6;

  /// 요일 번호: 0=월 … 6=일(하루 번호를 7로 나눈 나머지와 같음)
  static const everyDay = {0, 1, 2, 3, 4, 5, 6};
  static const weekdayDays = {0, 1, 2, 3, 4};
  static const weekendDays = {5, 6};

  final String id;
  final String title;

  /// 했음으로 표시한 날(day index). 오늘·지난 며칠은 여기서 계산한다.
  final Set<int> doneDays;

  /// 하는 요일(0=월 … 6=일). 매일·평일·주말도 이 집합으로 저장한다.
  final Set<int> weekdays;
  final String? qtyUnit;
  final int? qtyGoal;

  /// [qtyVal]을 센 날. 다른 날이면 그날 수량은 0.
  final int? qtyDay;
  final int qtyVal;

  /// 만든 날. 이보다 앞선 날은 '해당 없음'. null이면 모름(제한 없음).
  final int? startDay;

  /// 연결한 노드(없으면 null)
  final String? nodeId;

  bool get hasQty => qtyGoal != null && qtyGoal! > 0;

  bool isActiveOnDay(int dayIndex) {
    if (startDay != null && dayIndex < startDay!) return false;
    return weekdays.contains(((dayIndex % 7) + 7) % 7);
  }

  bool doneOn(int day) => doneDays.contains(day);

  int qtyOn(int day) => qtyDay == day ? qtyVal : 0;

  /// [today] 앞 [historyDays]일(오래된 날 먼저): 1=했음, 0=안 했음, null=해당 없음
  List<int?> historyBefore(int today) => [
    for (var d = today - historyDays; d < today; d++)
      !isActiveOnDay(d) ? null : (doneOn(d) ? 1 : 0),
  ];

  /// [day]의 했음 표시를 [done]으로
  RoutineEntry withDone(int day, bool done) => copyWith(
    doneDays: done ? {...doneDays, day} : ({...doneDays}..remove(day)),
  );

  /// [day]의 수량을 [val]로. 목표에 닿으면 그날 했음, 아니면 안 했음.
  RoutineEntry withQty(int day, int val) {
    final v = val < 0 ? 0 : val;
    return copyWith(
      qtyDay: day,
      qtyVal: v,
    ).withDone(day, qtyGoal != null && v >= qtyGoal!);
  }

  RoutineEntry copyWith({
    String? title,
    Set<int>? doneDays,
    Set<int>? weekdays,
    int? qtyDay,
    int? qtyVal,
  }) {
    return RoutineEntry(
      id: id,
      title: title ?? this.title,
      doneDays: doneDays ?? this.doneDays,
      weekdays: weekdays ?? this.weekdays,
      qtyUnit: qtyUnit,
      qtyGoal: qtyGoal,
      qtyDay: qtyDay ?? this.qtyDay,
      qtyVal: qtyVal ?? this.qtyVal,
      startDay: startDay,
      nodeId: nodeId,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'doneDays': (doneDays.toList()..sort()),
    'weekdays': (weekdays.toList()..sort()),
    'qtyUnit': qtyUnit,
    'qtyGoal': qtyGoal,
    if (qtyDay != null) 'qtyDay': qtyDay,
    'qtyVal': qtyVal,
    if (startDay != null) 'startDay': startDay,
    if (nodeId != null) 'nodeId': nodeId,
  };

  factory RoutineEntry.fromJson(Map<String, dynamic> j) => RoutineEntry(
    id: j['id'] as String,
    title: j['title'] as String,
    doneDays: {
      for (final d in (j['doneDays'] as List<dynamic>? ?? const [])) d as int,
    },
    weekdays: {
      for (final d in (j['weekdays'] as List<dynamic>? ?? const [])) d as int,
    }.ifEmpty(everyDay),
    qtyUnit: j['qtyUnit'] as String?,
    qtyGoal: j['qtyGoal'] as int?,
    qtyDay: j['qtyDay'] as int?,
    qtyVal: (j['qtyVal'] as int?) ?? 0,
    startDay: j['startDay'] as int?,
    nodeId: j['nodeId'] as String?,
  );
}

extension on Set<int> {
  Set<int> ifEmpty(Set<int> fallback) => isEmpty ? fallback : this;
}

/// 리마인더: 복습
class ReviewEntry {
  const ReviewEntry({
    required this.id,
    required this.title,
    this.laneId,
    this.stage = 0,
    this.dueDay,
    this.postponements = 0,
    this.status = .inProgress,
    this.customIntervals,
  });

  final String id;
  final String title;
  final String? laneId;
  final int stage;
  final int? dueDay;
  final int postponements;
  final ReviewItemStatus status;
  final List<int>? customIntervals;

  bool isMissedAt(int today) =>
      status == .inProgress && dueDay != null && dueDay! < today;

  int effectivePostponementsAt(int today) =>
      postponements + (isMissedAt(today) ? 1 : 0);

  ReviewEntry copyWith({
    int? stage,
    int? dueDay,
    bool clearDueDay = false,
    int? postponements,
    ReviewItemStatus? status,
  }) {
    return ReviewEntry(
      id: id,
      title: title,
      laneId: laneId,
      stage: stage ?? this.stage,
      dueDay: clearDueDay ? null : (dueDay ?? this.dueDay),
      postponements: postponements ?? this.postponements,
      status: status ?? this.status,
      customIntervals: customIntervals,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'laneId': laneId,
    'stage': stage,
    'dueDay': dueDay,
    'postponements': postponements,
    'status': status.key,
    'customIntervals': customIntervals,
  };

  factory ReviewEntry.fromJson(Map<String, dynamic> j) => ReviewEntry(
    id: j['id'] as String,
    title: j['title'] as String,
    laneId: j['laneId'] as String?,
    stage: (j['stage'] as int?) ?? 0,
    dueDay: j['dueDay'] as int?,
    postponements: (j['postponements'] as int?) ?? 0,
    status: ReviewItemStatus.fromKey(j['status'] as String?),
    customIntervals: (j['customIntervals'] as List<dynamic>?)?.cast<int>(),
  );
}

/// 리마인더: 투두. 기한을 정하면 플래너 계획(PlanBar.todoId)이 생기고, 기한은
/// 그 계획의 끝 날이다(AppState.todoPlanOf).
class TodoEntry {
  const TodoEntry({
    required this.id,
    required this.title,
    this.done = false,
    this.nodeId,
  });

  final String id;
  final String title;
  final bool done;

  /// 연결한 노드(없으면 null). 기한을 정하면 기한 계획이 이 노드 줄에 놓인다.
  final String? nodeId;

  TodoEntry copyWith({String? title, bool? done}) => TodoEntry(
    id: id,
    title: title ?? this.title,
    done: done ?? this.done,
    nodeId: nodeId,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'done': done,
    if (nodeId != null) 'nodeId': nodeId,
  };

  factory TodoEntry.fromJson(Map<String, dynamic> j) => TodoEntry(
    id: j['id'] as String,
    title: j['title'] as String,
    done: (j['done'] as bool?) ?? false,
    nodeId: j['nodeId'] as String?,
  );
}

/// 분석: 사용자 커스텀 보기 필터
class CustomAnalysisView {
  const CustomAnalysisView({
    required this.id,
    required this.name,
    required this.startDay,
    required this.endDay,
    this.lanes,
  });

  final String id;
  final String name;
  final int startDay;
  final int endDay;
  final List<String>? lanes;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'startDay': startDay,
    'endDay': endDay,
    'lanes': lanes,
  };

  factory CustomAnalysisView.fromJson(Map<String, dynamic> j) =>
      CustomAnalysisView(
        id: j['id'] as String,
        name: j['name'] as String,
        startDay: j['startDay'] as int,
        endDay: j['endDay'] as int,
        lanes: (j['lanes'] as List<dynamic>?)?.cast<String>(),
      );
}

/// 분석: 회고 문서의 "근거 + 생각" 단위
/// 회고 분석 근거의 조건: 기간과 노드(없으면 전체). "지금 기준으로 다시
/// 보기"는 이 조건으로 새로 계산한다.
class RetroCondition {
  const RetroCondition({required this.fromDay, required this.toDay, this.nodes})
    : assert(fromDay <= toDay);

  final int fromDay;
  final int toDay;
  final List<String>? nodes;

  Map<String, dynamic> toJson() => {
    'fromDay': fromDay,
    'toDay': toDay,
    if (nodes != null) 'nodes': nodes,
  };

  factory RetroCondition.fromJson(Map<String, dynamic> j) => RetroCondition(
    fromDay: j['fromDay'] as int,
    toDay: j['toDay'] as int,
    nodes: (j['nodes'] as List<dynamic>?)?.cast<String>(),
  );
}

class RetroUnit {
  const RetroUnit({
    required this.kind, // 'plan' | 'time' | 'q' | 'memo'
    this.conditionLabel,
    this.condition,
    this.plannedCount,
    this.doneCount,
    this.totalMinutes,
    this.topLanes = const [],
    this.question,
    this.thought = '',
    this.recalculatedNow = false,
  });

  final String kind;
  final String? conditionLabel;

  /// 분석 조건(스냅샷과 함께 저장). 없으면 다시 계산할 수 없다.
  final RetroCondition? condition;
  final int? plannedCount;
  final int? doneCount;
  final int? totalMinutes;
  final List<MapEntry<String, int>> topLanes;
  final String? question;
  final String thought;
  final bool recalculatedNow;

  RetroUnit copyWith({String? thought, bool? recalculatedNow}) => RetroUnit(
    kind: kind,
    conditionLabel: conditionLabel,
    condition: condition,
    plannedCount: plannedCount,
    doneCount: doneCount,
    totalMinutes: totalMinutes,
    topLanes: topLanes,
    question: question,
    thought: thought ?? this.thought,
    recalculatedNow: recalculatedNow ?? this.recalculatedNow,
  );

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'conditionLabel': conditionLabel,
    if (condition != null) 'condition': condition!.toJson(),
    'plannedCount': plannedCount,
    'doneCount': doneCount,
    'totalMinutes': totalMinutes,
    'topLanes': topLanes.map((e) => [e.key, e.value]).toList(),
    'question': question,
    'thought': thought,
    'recalculatedNow': recalculatedNow,
  };

  factory RetroUnit.fromJson(Map<String, dynamic> j) => RetroUnit(
    kind: j['kind'] as String,
    conditionLabel: j['conditionLabel'] as String?,
    condition: j['condition'] is Map
        ? RetroCondition.fromJson(
            Map<String, dynamic>.from(j['condition'] as Map),
          )
        : null,
    plannedCount: j['plannedCount'] as int?,
    doneCount: j['doneCount'] as int?,
    totalMinutes: j['totalMinutes'] as int?,
    topLanes: (j['topLanes'] as List<dynamic>? ?? const []).map((e) {
      final pair = e as List<dynamic>;
      return MapEntry(pair[0] as String, (pair[1] as num).toInt());
    }).toList(),
    question: j['question'] as String?,
    thought: (j['thought'] as String?) ?? '',
    recalculatedNow: (j['recalculatedNow'] as bool?) ?? false,
  );
}

/// 분석: 날짜 기반 회고 문서
class RetroDocument {
  const RetroDocument({
    required this.id,
    required this.date,
    required this.title,
    required this.units,
  });

  final String id;
  final int date;
  final String title;
  final List<RetroUnit> units;

  RetroDocument copyWith({int? date, String? title, List<RetroUnit>? units}) {
    return RetroDocument(
      id: id,
      date: date ?? this.date,
      title: title ?? this.title,
      units: units ?? this.units,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'title': title,
    'units': units.map((e) => e.toJson()).toList(),
  };

  factory RetroDocument.fromJson(Map<String, dynamic> j) => RetroDocument(
    id: j['id'] as String,
    date: j['date'] as int,
    title: j['title'] as String,
    units: (j['units'] as List<dynamic>? ?? const [])
        .map((e) => RetroUnit.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

/// 계정 사용자 정보
class UserAccount {
  const UserAccount({
    required this.uuid,
    required this.userId,
    required this.nickname,
    this.email = '',
    this.isGuest = true,
    this.lastSyncMs,
    this.syncRevision,
    this.syncedFingerprint,
  });

  final String uuid;
  final String userId;
  final String nickname;
  final String email;
  final bool isGuest;

  /// 마지막으로 서버와 맞춘(올리거나 내려받은) 때. 없으면 동기화한 적 없음.
  final int? lastSyncMs;

  /// 마지막으로 맞춘 서버 판 번호. 없으면 서버 판과 맞춘 적 없음.
  final int? syncRevision;

  /// 마지막으로 맞췄을 때 이 기기 앱 데이터의 지문. 지금 지문과 다르면 그 뒤
  /// 이 기기에서 바뀐 것이 있다.
  final String? syncedFingerprint;

  static const guest = UserAccount(
    uuid: 'guest',
    userId: 'guest',
    nickname: '게스트',
    isGuest: true,
  );

  /// 프로필에 보일 동기화 줄
  String get syncText {
    final ms = lastSyncMs;
    if (ms == null) return '동기화 기록 없음';
    final day = StudyDateUtils.dayIndexFromEpochMs(ms);
    return '${StudyDateUtils.formatMonthDay(day)} ${StudyDateUtils.formatHmFromEpochMs(ms)} 마지막 동기화';
  }

  UserAccount copyWith({
    String? uuid,
    String? userId,
    String? nickname,
    String? email,
    bool? isGuest,
    int? lastSyncMs,
    int? syncRevision,
    String? syncedFingerprint,
  }) {
    return UserAccount(
      uuid: uuid ?? this.uuid,
      userId: userId ?? this.userId,
      nickname: nickname ?? this.nickname,
      email: email ?? this.email,
      isGuest: isGuest ?? this.isGuest,
      lastSyncMs: lastSyncMs ?? this.lastSyncMs,
      syncRevision: syncRevision ?? this.syncRevision,
      syncedFingerprint: syncedFingerprint ?? this.syncedFingerprint,
    );
  }

  /// 이 기기 데이터를 비웠음: 서버 판과 맞춘 기록을 지우고, 비운 데이터의
  /// 지문 [emptyFingerprint]를 기준으로 삼는다. 그래서 다음 내려받기는 충돌
  /// 없이 서버 저장본을 받고, 다음 올리기는 빈 데이터로 서버를 덮지 않는다
  /// (서버가 앞서 있다고 알린다).
  UserAccount afterDataReset(String emptyFingerprint) => UserAccount(
    uuid: uuid,
    userId: userId,
    nickname: nickname,
    email: email,
    isGuest: isGuest,
    lastSyncMs: lastSyncMs,
    syncedFingerprint: emptyFingerprint,
  );

  Map<String, dynamic> toJson() => {
    'uuid': uuid,
    'userId': userId,
    'nickname': nickname,
    'email': email,
    'isGuest': isGuest,
    if (lastSyncMs != null) 'lastSyncMs': lastSyncMs,
    if (syncRevision != null) 'syncRevision': syncRevision,
    if (syncedFingerprint != null) 'syncedFingerprint': syncedFingerprint,
  };

  factory UserAccount.fromJson(Map<String, dynamic> j) => UserAccount(
    uuid: (j['uuid'] as String?) ?? 'guest',
    userId: (j['userId'] as String?) ?? 'guest',
    nickname: (j['nickname'] as String?) ?? '게스트',
    email: (j['email'] as String?) ?? '',
    isGuest: (j['isGuest'] as bool?) ?? true,
    lastSyncMs: j['lastSyncMs'] as int?,
    syncRevision: j['syncRevision'] as int?,
    syncedFingerprint: j['syncedFingerprint'] as String?,
  );
}

/// 대시보드 위젯이 플래너에 보내는 일회성 요청(issues_1208 S-3).
/// 받는 화면(플래너 계획 입력, 영역 관리)이 열고 바로 비운다.
sealed class PlannerRequest {
  const PlannerRequest();
}

/// 계획 입력을 [laneId] 노드로 연다. 닫으면 [returnTo] 탭으로 돌아간다
/// (플래너 밖에서 열었을 때, 연 곳으로).
final class PlanInputRequest extends PlannerRequest {
  const PlanInputRequest(this.laneId, {this.returnTo});
  final String laneId;
  final MainNavTab? returnTo;
}

/// 영역 관리 목표 그래프에서 [areaId] 영역을 보인다
final class AreaFocusRequest extends PlannerRequest {
  const AreaFocusRequest(this.areaId);
  final String areaId;
}

/// 영역 관리 구조 편집에서 새 영역 이름 칸을 연다
final class AreaAddRequest extends PlannerRequest {
  const AreaAddRequest();
}
