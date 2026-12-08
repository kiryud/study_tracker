// issues_1208 N: 노드 생성·만료 시각 규칙(순수)
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/app_state_migration.dart';
import 'package:study_tracker/models/node_lifecycle.dart';
import 'package:study_tracker/models/node_tree.dart';

const _day = 86400000;

/// 테스트용 하루 시작: 하루 번호 × 하루 길이 + 4시간
int _dayStart(int d) => d * _day + 4 * 3600000;

TreeNode _n(String id, String? parent, {int? s, int? e}) => TreeNode(
  id: id,
  parentId: parent,
  name: id,
  createdAtMs: 0,
  startDay: s,
  endDay: e,
);

/// 영역 a › 기간 있는 p(10~20) › 물려받는 c, 자기 기간이 짧은 d(10~12)
NodeTree _tree() => NodeTree([
  _n('a', null),
  _n('p', 'a', s: 10, e: 20),
  _n('c', 'p'),
  _n('d', 'p', s: 10, e: 12),
  _n('x', 'a'),
]);

NodeTree _sync(NodeTree t, int now) =>
    NodeTree(syncAutoExpiry(t, now, _dayStart));

void main() {
  group('자동 만료', () {
    test('끝난 다음 날 하루 시작 시각에 만료(물려받은 기간도), 그 전엔 살아 있음', () {
      expect(_sync(_tree(), _dayStart(13) - 1).nodeOf('d')!.isExpired, isFalse);
      final before = _sync(_tree(), _dayStart(13));
      expect(before.nodeOf('d')!.expiredAtMs, _dayStart(13));
      expect(before.nodeOf('d')!.expiredAuto, isTrue);
      expect(before.nodeOf('p')!.isExpired, isFalse);
      expect(before.nodeOf('c')!.isExpired, isFalse);

      final after = _sync(_tree(), _dayStart(21) + 5 * _day);
      // 앱이 꺼져 있었어도 그 시각으로 소급
      expect(after.nodeOf('p')!.expiredAtMs, _dayStart(21));
      expect(after.nodeOf('c')!.expiredAtMs, _dayStart(21));
      expect(after.nodeOf('d')!.expiredAtMs, _dayStart(13), reason: '먼저 끝난 하위');
      expect(after.nodeOf('a')!.isExpired, isFalse, reason: '기간 없음(무기한)');
      expect(after.nodeOf('x')!.isExpired, isFalse);
    });

    test('바뀐 게 없으면 같은 목록을 돌려준다', () {
      final t = _tree();
      expect(identical(syncAutoExpiry(t, 0, _dayStart), t.nodes), isTrue);
    });

    test('기간을 늘리면 자동 만료가 풀린다', () {
      final now = _dayStart(25);
      final expired = _sync(_tree(), now);
      expect(expired.nodeOf('c')!.isExpired, isTrue);
      final widened = expired.setPeriod('p', (s: 10, e: 30));
      final t2 = _sync(NodeTree((widened as PeriodApplied).nodes), now);
      expect(t2.nodeOf('p')!.isExpired, isFalse);
      expect(t2.nodeOf('c')!.isExpired, isFalse);
      expect(t2.nodeOf('d')!.isExpired, isTrue, reason: 'd는 자기 기간이 지남');
    });
  });

  group('직접 만료·되돌리기', () {
    test('상위를 만료하면 살아 있는 하위도 같은 시각, 이미 만료된 하위는 그대로', () {
      final t = _sync(_tree(), _dayStart(15));
      final at = _dayStart(15) + 1000;
      final (nodes, block) = expireNode(t, 'p', at);
      expect(block, isNull);
      final t2 = NodeTree(nodes!);
      expect(t2.nodeOf('p')!.expiredAtMs, at);
      expect(t2.nodeOf('c')!.expiredAtMs, at);
      expect(t2.nodeOf('c')!.expiredAuto, isFalse);
      expect(t2.nodeOf('d')!.expiredAtMs, _dayStart(13));
      expect(t2.nodeOf('x')!.isExpired, isFalse);
      expect(expireNode(t2, 'p', at).$2, ExpireBlock.alreadyExpired);
    });

    test('되돌리면 함께 만료된 하위도 살고, 기간이 지난 하위는 자동 만료 그대로', () {
      final now = _dayStart(15);
      final t = NodeTree(expireNode(_sync(_tree(), now), 'p', now).$1!);
      expect(restoreBlockOf(t, 'c'), RestoreBlock.parentExpired);
      final (nodes, block) = restoreNode(t, 'p');
      expect(block, isNull);
      final t2 = _sync(NodeTree(nodes!), now);
      expect(t2.nodeOf('p')!.isExpired, isFalse);
      expect(t2.nodeOf('c')!.isExpired, isFalse);
      expect(t2.nodeOf('d')!.isExpired, isTrue);
    });

    test('자동 만료는 되돌리기 대신 기간을 늘려야 함', () {
      final t = _sync(_tree(), _dayStart(25));
      expect(restoreBlockOf(t, 'p'), RestoreBlock.periodEnded);
      expect(restoreBlockOf(t, 'x'), RestoreBlock.notExpired);
    });

    test('직접 만료한 상위 아래에 새로 붙은 노드도 함께 만료', () {
      final now = _dayStart(15);
      final t = NodeTree(expireNode(_tree(), 'x', now).$1!);
      final added = NodeTree([...t.nodes, _n('y', 'x')]);
      final t2 = _sync(added, now + 1);
      expect(t2.nodeOf('y')!.expiredAtMs, now);
    });
  });

  test('저장·불러오기: 생성·만료 값이 그대로', () {
    const n = TreeNode(
      id: 'q',
      parentId: 'a',
      name: 'q',
      createdAtMs: 123,
      createdAtEstimated: true,
      expiredAtMs: 456,
      expiredAuto: true,
    );
    expect(TreeNode.fromJson(n.toJson()), n);
  });

  test('v23 → v24: 생성 시각 추정 = 가장 이른 기록(자손 포함)·기간 시작·지금 중 가장 이른 값', () {
    final dayStartMin = StudyDateUtils.parseMinutesOfDay('04:00');
    final out = migrateAppStateJson({
      'schemaVersion': 23,
      'dayStartTime': '04:00',
      'nodes': [
        {'id': 'A:r', 'parentId': null, 'name': 'r'},
        {'id': 'm', 'parentId': 'A:r', 'name': 'm', 'startDay': 3, 'endDay': 9},
        {'id': 'k', 'parentId': 'm', 'name': 'k', 'hidden': true},
        {'id': 'z', 'parentId': 'A:r', 'name': 'z'},
      ],
      'trackerLogs': [
        {'id': 'l1', 'nodeId': 'k', 'startMs': 1000},
      ],
      'plannerRecords': [
        {'id': 'p1', 'laneId': 'z', 'day': 1, 'startMin': 60},
      ],
    });
    expect(out['schemaVersion'], greaterThanOrEqualTo(24));
    final t = NodeTree([
      for (final e in out['nodes'] as List)
        TreeNode.fromJson(Map<String, dynamic>.from(e as Map)),
    ]);
    expect(t.nodeOf('k')!.createdAtMs, 1000);
    expect(t.nodeOf('m')!.createdAtMs, 1000, reason: '자손 기록이 기간 시작보다 이름');
    expect(t.nodeOf('A:r')!.createdAtMs, 1000);
    expect(t.nodeOf('z')!.createdAtMs, StudyDateUtils.epochMsAt(1, 60));
    expect(t.nodes.every((n) => n.createdAtEstimated), isTrue);
    expect(t.nodes.any((n) => n.isExpired), isFalse);
    expect(t.nodeOf('k')!.hidden, isTrue, reason: '숨김은 만료로 옮기지 않음');
    // 기록이 없고 기간만 있으면 기간 시작일의 하루 시작
    final only = migrateAppStateJson({
      'schemaVersion': 23,
      'dayStartTime': '04:00',
      'nodes': [
        {
          'id': 'A:r',
          'parentId': null,
          'name': 'r',
          'startDay': 2,
          'endDay': 5,
        },
      ],
    });
    expect(
      (only['nodes'] as List).first['createdAtMs'],
      StudyDateUtils.epochMsAt(2, dayStartMin),
    );
  });
}
