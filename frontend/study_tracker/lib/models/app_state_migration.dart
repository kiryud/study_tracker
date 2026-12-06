import 'node_tree.dart';

/// 저장된 앱 상태 JSON을 지금 형식([AppState.schemaVersion])으로 옮긴다.
///
/// SQLite onUpgrade와 불러오기(웹·SharedPreferences 폴백 포함) 두 곳에서
/// 같은 함수를 쓴다. 이미 최신이면 그대로 돌려준다(여러 번 불러도 같음).
Map<String, dynamic> migrateAppStateJson(Map<String, dynamic> raw) {
  var j = Map<String, dynamic>.from(raw);
  final version = (j['schemaVersion'] as int?) ?? 1;
  if (version < 2) j = _v1ToV2(j);
  if (version < 3) j = _v2ToV3(j);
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
        for (final e in existing) TreeNode.fromJson(e as Map<String, dynamic>),
    ]);
    final lanes = <Map<String, dynamic>>[];
    for (final e in rawLanes) {
      final lane = Map<String, dynamic>.from(e as Map);
      final id = lane['id'] as String;
      final area = (lane['area'] as String?)?.trim();
      final path = (lane['path'] as String?)?.trim();
      final parts = (lane['parts'] as List?)?.cast<String>() ?? const [];
      var names = (path != null && path.isNotEmpty)
          ? path.split('›').map((x) => x.trim()).where((x) => x.isNotEmpty).toList()
          : [...parts];
      final areaName = (area != null && area.isNotEmpty)
          ? area
          : (names.isNotEmpty ? names.first : '영역 없음');
      if (names.isEmpty || names.first != areaName) names = [areaName, ...names];
      if (names.length == 1) {
        names = [areaName, (lane['shortLabel'] as String?) ?? id];
      }
      if (!tree.contains(id)) {
        final (nodes, _) = tree.ensurePath(
          names,
          leafId: id,
          newId: migratedNodeId,
        );
        tree = NodeTree(nodes);
        if (lane['isHidden'] == true) {
          tree = NodeTree([
            for (final n in tree.nodes) n.id == id ? n.copyWith(hidden: true) : n,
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
