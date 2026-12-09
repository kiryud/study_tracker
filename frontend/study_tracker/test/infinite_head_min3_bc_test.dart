// issues_1208b BC: ∞ 보기 머리는 최소 3줄. 영역이 없거나 얕아도 3줄이고 왼쪽
// 머리는 언제나 3줄 배치(1줄 버튼 / 2줄 '요일' / 3줄 요일 이름). 깊은 영역이
// 있으면 분류 머리가 그 단계 수만큼 높아지고, 왼쪽은 2줄이 늘어난다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';
import 'package:study_tracker/models/infinite_header.dart';
import 'package:study_tracker/models/node_tree.dart';

import 'helpers/app_harness.dart';

const _cell = 30.0;

TreeNode _n(String id, String? p, String name, {int o = 0}) => TreeNode(
  createdAtMs: 0,
  id: id,
  parentId: p,
  name: name,
  inHeader: true,
  order: o,
);

Future<AppHarness> _open(WidgetTester t, {bool empty = false}) async {
  final h = await AppHarness.launch(
    t,
    size: const Size(1280, 900),
    overrides: [
      ...AppHarness.offlineServer,
      if (empty)
        appSeedLoaderProvider.overrideWithValue(
          () async => <String, dynamic>{},
        ),
    ],
  );
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(.infinite);
  h.n.setInfiniteUnit(.week);
  await AppHarness.settle(t);
  return h;
}

/// 왼쪽 머리 칸들의 위·아래 경계를 분류 머리 위에서 잰 행 번호(칸 단위)로.
/// 격자선이 칸 안쪽 1px이라 경계는 반올림한다.
({
  double row1End,
  double weekdayTop,
  double weekdayEnd,
  double namesTop,
  double namesEnd,
  double headerRows,
})
_left(WidgetTester t) {
  final header = t.getRect(find.byKey(const ValueKey('inf_class_header')));
  double at(double y) => ((y - header.top) / _cell * 10).round() / 10;
  final row1 = t.getRect(find.byKey(const ValueKey('inf_lane_cells')));
  final weekday = t.getRect(find.byKey(const ValueKey('inf_head_weekday')));
  final names = t.getRect(find.byKey(const ValueKey('inf_wd_0')));
  return (
    row1End: at(row1.bottom).roundToDouble(),
    weekdayTop: at(weekday.top).roundToDouble(),
    weekdayEnd: at(weekday.bottom).roundToDouble(),
    namesTop: at(names.top).roundToDouble(),
    namesEnd: at(names.bottom).roundToDouble(),
    headerRows: at(header.bottom).roundToDouble(),
  );
}

/// 4단계 영역(영역 › 가운데 › 아래 › 대상)을 넣는다
void _addDeepArea(AppHarness h) {
  final r = h.n.addNode(name: '깊은영역');
  final m = h.n.addNode(parentId: r, name: '가운데');
  final k = h.n.addNode(parentId: m, name: '아래');
  h.n.addNode(parentId: k, name: '대상');
}

void main() {
  group('모델', () {
    test('영역이 없으면 3행', () {
      final t = NodeTree(const []);
      expect(InfiniteHeader.build(t, t.roots, const {}).rows, 3);
    });

    test('영역만 있거나(1단계) 영역 + 대상(2단계)이어도 3행', () {
      final one = NodeTree([_n('r', null, '영역')]);
      expect(InfiniteHeader.build(one, one.roots, const {}).rows, 3);
      final two = NodeTree([_n('r', null, '영역'), _n('a', 'r', '대상')]);
      final hd = InfiniteHeader.build(two, two.roots, const {});
      expect(hd.rows, 3);
      // 얕은 영역도 빈 칸 없이 머리 높이를 채운다(AR)
      final area = hd.areas.single;
      final blank = area.boxes.where(
        (b) => b.kind != HeaderBoxKind.fold && b.title.isEmpty,
      );
      expect(blank, isEmpty);
      for (var col = 0; col < area.cols.length; col++) {
        final covered = <int>{};
        for (final b in area.boxes) {
          if (b.firstCol <= col && col <= b.lastCol) {
            for (var r = b.row; r < b.row + b.rowSpan; r++) {
              covered.add(r);
            }
          }
        }
        expect(covered, {0, 1, 2}, reason: '열 $col: 세 행을 모두 채움');
      }
    });

    test('4단계 영역이면 4행', () {
      final t = NodeTree([
        _n('r', null, '영역'),
        _n('m', 'r', '가운데'),
        _n('k', 'm', '아래'),
        _n('a', 'k', '대상'),
      ]);
      expect(InfiniteHeader.build(t, t.roots, const {}).rows, 4);
    });
  });

  testWidgets('빈 상태: 머리 3줄, 왼쪽은 1줄·2줄 요일·3줄 요일 이름', (t) async {
    final h = await _open(t, empty: true);
    expect(h.st.tree.roots, isEmpty);
    final l = _left(t);
    expect(l.headerRows, 3);
    expect((l.row1End, l.weekdayTop, l.weekdayEnd), (1, 1, 2));
    expect((l.namesTop, l.namesEnd), (2, 3));
    await h.dispose();
  });

  testWidgets('얕은 영역만: 머리 3줄 그대로', (t) async {
    final h = await _open(t, empty: true);
    h.n.addNode(name: '운동');
    await AppHarness.settle(t);
    expect(h.st.tree.roots, hasLength(1));
    final l = _left(t);
    expect(l.headerRows, 3);
    expect((l.weekdayTop, l.weekdayEnd, l.namesEnd), (1, 2, 3));
    await h.dispose();
  });

  testWidgets('깊은 영역: 분류 머리가 단계 수만큼, 왼쪽은 2줄이 늘어난다', (t) async {
    final h = await _open(t, empty: true);
    _addDeepArea(h);
    await AppHarness.settle(t);
    final l = _left(t);
    expect(l.headerRows, 4);
    expect(l.row1End, 1);
    expect((l.weekdayTop, l.weekdayEnd), (1, 3), reason: '2줄이 2칸 높이');
    expect((l.namesTop, l.namesEnd), (3, 4), reason: '3줄은 본문 바로 위 1칸');
    expect(t.takeException(), isNull);
    await h.dispose();
  });
}
