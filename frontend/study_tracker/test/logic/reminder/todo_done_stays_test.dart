// 기능: 끝낸 투두는 목록에 남는다
// 근거: spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:623, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:625, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:631, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:606, spec/decisions.md:106, spec/decisions.md:107
// 옮기기 전: test/am2_reviews_test.dart
//
// 옮기기 전 머리말:
// issues_1208b AM2: 복습 세 종류(간격 / 일일 / 주간). 일일 목록·체크, 주간
// 요일·목록, 주간 놓침 → 안 함, 미루기 가능 범위, 설정, 알림함.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../flutter_test_config.dart';
import '../../helpers/app_harness.dart';

void main() {
  tearDown(resetTestClock);

  testWidgets('끝낸 투두도 목록에 남는다(숨기기 버튼 없음)', (t) async {
    final h = await AppHarness.launch(t, size: const Size(600, 900));
    h.n.selectMainTab(.reminder);
    h.n.setReminderBranch(.all);
    await AppHarness.settle(t);
    final todo = h.st.todos.firstWhere((x) => !x.done);
    h.n.toggleTodo(todo.id, true);
    await AppHarness.settle(t);
    expect(find.text(todo.title), findsOne);
    expect(find.text('끝낸 것 보기'), findsNothing);
    h.n.setReminderBranch(.todo);
    await AppHarness.settle(t);
    expect(find.text(todo.title), findsOne);
    expect(find.text('끝낸 것 보기'), findsNothing);
  });
}
