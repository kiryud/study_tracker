// 기능: ∞ 보기: 머리는 최소 3줄
// 근거: spec/decisions.md:87
// 옮기기 전: test/infinite_head_min3_bc_test.dart
//
// 옮기기 전 머리말:
// issues_1208b BC: ∞ 보기 머리는 최소 3줄. 영역이 없거나 얕아도 3줄이고 왼쪽
// 머리는 언제나 3줄 배치(1줄 버튼 / 2줄 '요일' / 3줄 요일 이름). 깊은 영역이
// 있으면 분류 머리가 그 단계 수만큼 높아지고, 왼쪽은 2줄이 늘어난다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';

import '../../helpers/app_harness.dart';

const _cell = 30.0;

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
