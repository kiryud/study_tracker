// 기능: 시험 템플릿 종류: 저장 값
// 근거: 근거 못 찾음
// 옮기기 전: test/measurement_rules_test.dart
//
// 옮기기 전 머리말:
// 측정은 한 번에 하나 · 복원 · 백그라운드(2026-12-07 지시)
// - 세 칸 각각 측정 중: 나머지 두 칸으로 못 감, 기록은 열리고 돌아오면 측정 칸
// - 측정 중 다른 측정 시작(시험·대시보드 습관·다른 타이머) 막힘, 원래 측정 그대로
// - 저장 → 다시 열기: 측정과 측정 칸 복원(시험은 단계·랩까지)
// - 백그라운드: 쉬는 동안의 시간이 그대로 반영, 시험은 경계 시각으로 따라잡음
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/domain_models.dart';

void main() {
  test('시험 템플릿 종류: 저장 값은 예전 문자열 그대로', () {
    for (final kind in ExamKind.values) {
      final tpl = ExamTemplate(
        id: 'x',
        name: 'n',
        kind: kind,
        area: 'a',
        items: const [],
      );
      final j = jsonDecode(jsonEncode(tpl.toJson())) as Map<String, dynamic>;
      expect(j['kind'], kind == ExamKind.single ? '단일' : '복합');
      expect(ExamTemplate.fromJson(j).kind, kind);
    }
  });
}
