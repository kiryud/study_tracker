import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/app_stats.dart';

import '../../helpers/test_data.dart';

void main() {
  group('글자·숫자는 데이터에서', () {
    test('회고 "지금 기준"은 저장한 조건으로 다시 계산(지어낸 +70분 없음)', () {
      final st0 = TestData.seedState();
      final today = st0.todayIndex;
      final u = RetroUnit(
        kind: 'time',
        condition: RetroCondition(fromDay: today - 6, toDay: today),
        totalMinutes: 0,
      );
      final now = retroNow(st0, u)!;
      expect(now.minutes, totalMinutes(st0, today - 6, today).round());
      expect(
        retroNow(st0, const RetroUnit(kind: 'time', totalMinutes: 5)),
        isNull,
        reason: '조건이 없으면 다시 계산 못 함',
      );
    });

    test('다음 주 계획 없는 영역은 계획에서 계산', () {
      final st0 = TestData.seedState();
      final from = st0.weekStartOf(st0.todayIndex) + 7;
      final empty = areasWithoutPlan(st0, from, from + 6);
      for (final r in st0.areaRootsAt(from)) {
        final has =
            st0.bars.any(
              (b) =>
                  b.startDay <= from + 6 &&
                  b.endDay >= from &&
                  st0.tree.rootOf(b.laneId)?.id == r.id,
            ) ||
            st0.schedules.any(
              (x) =>
                  st0.scheduleDayOf(x) >= from &&
                  st0.scheduleDayOf(x) <= from + 6 &&
                  st0.tree.rootOf(x.laneId)?.id == r.id,
            );
        expect(empty.contains(r), !has, reason: r.name);
      }
      expect(areasWithoutPlan(AppState.initial(), from, from + 6), isEmpty);
    });

    test('간트 범위는 계획과 오늘을 품는 주들', () {
      final st0 = TestData.seedState();
      final r = ganttRange(st0);
      expect(r.from <= st0.todayIndex && st0.todayIndex <= r.to, isTrue);
      for (final b in st0.bars) {
        expect(r.from <= b.startDay && b.endDay <= r.to, isTrue);
      }
      expect(r.from, st0.weekStartOf(r.from));
      final empty = ganttRange(AppState.initial());
      expect(empty.to - empty.from, 6);
    });

    test('동기화 줄은 마지막으로 올린 때에서', () {
      const never = UserAccount(uuid: 'u', userId: 'u', nickname: 'n');
      expect(never.syncText, '동기화 기록 없음');
      final at = StudyDateUtils.epochMsAt(
        StudyDateUtils.dayIndexFromIso('2026-12-03'),
        14 * 60 + 5,
      );
      expect(never.copyWith(lastSyncMs: at).syncText, '12월 3일 14:05 마지막 동기화');
    });
  });
}
