// 기능: 시간 범위는 시작·끝 일시로 저장하고 날은 계산
// 근거: CLAUDE.md:64, CLAUDE.md:67, spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md:683
// 옮기기 전: test/pure/datetime_unify_t_test.dart
//
// 옮기기 전 머리말:
// issues_1208 T: 시간 범위는 시작·끝 일시로 저장하고 날은 계산한다(순수)
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/study_date_utils.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/app_state_migration.dart';
import 'package:study_tracker/models/app_stats.dart';
import 'package:study_tracker/models/domain_models.dart';

const _day = 700;
const _h = 3600000;

int _at(int day, int minutes) => StudyDateUtils.epochMsAt(day, minutes);

void main() {
  group('v26 → v27 변환', () {
    Map<String, dynamic> migrate(Map<String, dynamic> extra) =>
        migrateAppStateJson({
          'schemaVersion': 26,
          'dayStartTime': '04:00',
          ...extra,
        });

    test('일정식: 그날 하루 창 기준(하루 시작보다 이른 시각은 다음 날 새벽)', () {
      final j = migrate({
        'schedules': [
          {
            'id': 'a',
            'day': _day,
            'startMin': 600,
            'endMin': 660,
            'laneId': 'l',
            'title': 't',
          },
          {
            'id': 'b',
            'day': _day,
            'startMin': 60,
            'endMin': 120,
            'laneId': 'l',
            'title': 't',
          },
          // 자정을 넘김
          {
            'id': 'c',
            'day': _day,
            'startMin': 23 * 60,
            'endMin': 60,
            'laneId': 'l',
            'title': 't',
          },
          // 시작·끝이 같으면 30분(예전 저장 규칙)
          {
            'id': 'd',
            'day': _day,
            'startMin': 600,
            'endMin': 600,
            'laneId': 'l',
            'title': 't',
          },
        ],
      });
      expect(j['schemaVersion'], AppState.schemaVersion);
      final s = [for (final x in j['schedules'] as List) x as Map];
      expect(
        (s[0]['startMs'], s[0]['endMs']),
        (_at(_day, 600), _at(_day, 660)),
      );
      expect(s[1]['startMs'], _at(_day + 1, 60));
      expect(
        (s[2]['startMs'], s[2]['endMs']),
        (_at(_day, 23 * 60), _at(_day + 1, 60)),
      );
      expect(s[3]['endMs'] - s[3]['startMs'], 30 * 60000);
      expect(s[0].containsKey('day'), isFalse);
      expect(s[0].containsKey('startMin'), isFalse);
      final st = AppState.initial().mergePersisted(j);
      expect(st.scheduleDayOf(st.schedules[1]), _day, reason: '새벽 1시는 그 하루');
    });

    test('그날 쓰던 하루 시작 시각으로(예전 값 기록)', () {
      final j = migrate({
        'dayStartTime': '00:00',
        'pastDayStarts': [
          {'untilMs': _at(_day + 10, 0), 'value': '04:00'},
        ],
        'schedules': [
          {
            'id': 'a',
            'day': _day,
            'startMin': 60,
            'endMin': 120,
            'laneId': 'l',
            'title': 't',
          },
          {
            'id': 'b',
            'day': _day + 20,
            'startMin': 60,
            'endMin': 120,
            'laneId': 'l',
            'title': 't',
          },
        ],
      });
      final s = [for (final x in j['schedules'] as List) x as Map];
      expect(s[0]['startMs'], _at(_day + 1, 60), reason: '04:00 시절');
      expect(s[1]['startMs'], _at(_day + 20, 60), reason: '00:00 시절');
    });

    test('기록: 시간 기록은 일시, "한 일"과 길이 0인 기록은 날만', () {
      final j = migrate({
        'plannerRecords': [
          {
            'id': 'a',
            'day': _day,
            'laneId': 'l',
            'title': 't',
            'isUntimedDid': false,
            'startMin': 540,
            'endMin': 600,
          },
          {
            'id': 'b',
            'day': _day,
            'laneId': 'l',
            'title': 't',
            'isUntimedDid': true,
            'startMin': 0,
            'endMin': 0,
          },
          {
            'id': 'c',
            'day': _day,
            'laneId': 'l',
            'title': 't',
            'isUntimedDid': false,
            'startMin': 540,
            'endMin': 540,
          },
        ],
      });
      final st = AppState.initial().mergePersisted(j);
      final r = st.plannerRecords;
      expect((r[0].startMs, r[0].endMs), (_at(_day, 540), _at(_day, 600)));
      expect(r[0].isUntimedDid, isFalse);
      expect((r[1].isUntimedDid, r[1].untimedDay), (true, _day));
      expect((r[2].isUntimedDid, r[2].untimedDay), (true, _day));
      expect(migrateAppStateJson(Map.of(j)), j, reason: '여러 번 불러도 같음');
    });

    test('기간 계획 시각: 하루짜리는 일시, 여러 날은 종일(날 유지)', () {
      final j = migrate({
        'bars': [
          {
            'id': 'a',
            'laneId': 'l',
            'title': 't',
            'kind': '투두',
            'startDay': _day,
            'endDay': _day,
            'startMin': 540,
            'endMin': 600,
          },
          {
            'id': 'b',
            'laneId': 'l',
            'title': 't',
            'kind': '투두',
            'startDay': _day,
            'endDay': _day + 2,
            'startMin': 540,
            'endMin': 600,
          },
          {
            'id': 'c',
            'laneId': 'l',
            'title': 't',
            'kind': '투두',
            'startDay': _day,
            'endDay': _day + 2,
            'startMin': null,
            'endMin': null,
          },
        ],
      });
      final st = AppState.initial().mergePersisted(j);
      final b = st.bars;
      expect((b[0].startMs, b[0].endMs), (_at(_day, 540), _at(_day, 600)));
      expect((b[0].startDay, b[0].endDay), (_day, _day));
      expect(
        (b[1].isTimed, b[1].startDay, b[1].endDay),
        (false, _day, _day + 2),
      );
      expect(
        (b[2].isTimed, b[2].startDay, b[2].endDay),
        (false, _day, _day + 2),
      );
    });
  });

  group('날은 일시와 하루 시작 시각으로 계산', () {
    final st = AppState.initial().copyWith(dayStartTime: '04:00');

    test('하루 시작 04:00: 03:00 기록은 전날', () {
      final r = PlannerRecord.timed(
        id: 'r',
        startMs: _at(_day, 3 * 60),
        endMs: _at(_day, 3 * 60 + 30),
        laneId: 'l',
        title: 't',
      );
      expect(st.recordDayOf(r), _day - 1);
      expect(st.copyWith(dayStartTime: '00:00').recordDayOf(r), _day);
    });

    test('하루를 넘는 기록은 걸친 날마다 그날 몫(분석 날짜별 시간)', () {
      // 22:00 → 다음 날 06:00: 그 하루 6시간, 다음 하루 2시간
      final s = st.copyWith(
        plannerRecords: [
          PlannerRecord.timed(
            id: 'r',
            startMs: _at(_day, 22 * 60),
            endMs: _at(_day + 1, 6 * 60),
            laneId: 'l',
            title: 't',
          ),
        ],
      );
      final m = minutesByDayAndNode(s, _day - 1, _day + 2);
      expect(m[_day]!['l'], 6 * 60);
      expect(m[_day + 1]!['l'], 2 * 60);
      expect(totalMinutes(s, _day, _day), 6 * 60);
    });

    test('하루를 넘는 계획의 날, 하루 시작을 바꾸면 다시 계산', () {
      final bar = PlanBar.timed(
        id: 'b',
        laneId: 'l',
        title: 't',
        kind: '투두',
        startMs: _at(_day, 22 * 60),
        endMs: _at(_day + 1, 3 * 60),
        dayOf: st.dayOf,
      );
      expect(
        (bar.startDay, bar.endDay),
        (_day, _day),
        reason: '04:00 전까지 그 하루',
      );
      final changed = st
          .copyWith(dayStartTime: '00:00', bars: [bar])
          .withTimedBarDays();
      expect(
        (changed.bars.single.startDay, changed.bars.single.endDay),
        (_day, _day + 1),
      );
      // 저장 형식: 시각 있는 계획은 날을 저장하지 않는다
      final json = bar.toJson();
      expect(json.containsKey('startDay'), isFalse);
      expect(PlanBar.fromJson(json, st.dayOf).startDay, _day);
      // 이월: 일시가 옮겨짐
      final moved = bar.shifted(7, st.dayOf);
      expect(moved.startMs! - bar.startMs!, 7 * 24 * _h);
      expect(moved.startDay, _day + 7);
    });
  });
}
