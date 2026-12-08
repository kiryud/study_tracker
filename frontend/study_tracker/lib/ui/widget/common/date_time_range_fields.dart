// 시작·끝 일시 입력(issues_1208 T-3). 시간 범위를 받는 모든 화면(기록 고치기,
// 플래너 기록·일정식·시각 있는 계획)이 이 칸 하나를 쓴다. 날짜는 앱의 날짜
// 고르기 창, 시각은 'HH:MM' 칸. 자정·하루 시작 시각을 넘는 범위도 그대로
// 넣을 수 있다. 날짜 버튼은 앱의 일시 고르기 창(날짜 + 시각)을 연다.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../models/domain_models.dart';
import 'app_date_time_picker.dart';
import 'app_text_controller.dart';

/// 시작·끝 일시 입력 값. 날짜는 달력 날짜(하루 번호), 시각은 글자.
class DateTimeRangeController extends ChangeNotifier {
  /// [startMs]에서 시작. 끝이 없으면 끝 날짜는 시작과 같은 날, 시각은 빈칸.
  DateTimeRangeController({required int startMs, int? endMs})
    : startDate = _dateOf(startMs),
      endDate = _dateOf(endMs ?? startMs),
      startTime = AppTextEditingController(
        text: StudyDateUtils.formatHmFromEpochMs(startMs),
      ),
      endTime = AppTextEditingController(
        text: endMs == null ? '' : StudyDateUtils.formatHmFromEpochMs(endMs),
      ) {
    startTime.addListener(notifyListeners);
    endTime.addListener(notifyListeners);
  }

  static int _dateOf(int ms) =>
      StudyDateUtils.dayIndexFromDate(StudyDateUtils.localFieldsOf(ms));

  static final _hhmm = RegExp(r'^([01]?\d|2[0-3]):[0-5]\d$');

  int startDate;
  int endDate;
  final TextEditingController startTime;
  final TextEditingController endTime;

  static int? _msOf(int date, String text) {
    final t = text.trim();
    if (!_hhmm.hasMatch(t)) return null;
    return StudyDateUtils.epochMsAt(date, StudyDateUtils.parseMinutesOfDay(t));
  }

  int? get startMs => _msOf(startDate, startTime.text);
  int? get endMs => _msOf(endDate, endTime.text);

  /// 두 시각 칸이 모두 비었음(시각 없는 계획)
  bool get isBlank =>
      startTime.text.trim().isEmpty && endTime.text.trim().isEmpty;

  /// 바른 범위면 그 값, 아니면 null
  EpochRange? get range {
    final s = startMs, e = endMs;
    return s != null && e != null && e > s ? (startMs: s, endMs: e) : null;
  }

  /// 입력이 틀린 까닭(없으면 null). [noFutureAfterMs]가 있으면 끝이 그
  /// 순간보다 뒤일 수 없다(기록).
  String? errorOf({int? noFutureAfterMs}) {
    final s = startMs, e = endMs;
    if (endTime.text.trim().isEmpty) return '끝 시각을 넣어 주세요.';
    if (s == null || e == null) return '시각은 HH:MM으로 적어 주세요.';
    if (e <= s) return '끝이 시작보다 뒤여야 해요.';
    if (noFutureAfterMs != null && e > noFutureAfterMs) {
      return '기록은 지금보다 뒤일 수 없어요.';
    }
    return null;
  }

  /// 일시 고르기 창에서 고른 [ms]로 그 줄의 날짜와 시각을 함께 바꾼다
  void setMs({required bool start, required int ms}) {
    final hm = StudyDateUtils.formatHmFromEpochMs(ms);
    if (start) {
      setDate(start: true, date: _dateOf(ms));
      startTime.text = hm;
    } else {
      endDate = _dateOf(ms);
      endTime.text = hm;
      notifyListeners();
    }
  }

  /// 그 줄을 고르기 창에서 열 때 처음 일시: 그 줄 값, 없으면 그 날짜의 시작
  /// 시각(끝 줄) 또는 그 날짜 0시
  int initialMsOf({required bool start}) =>
      (start ? startMs : endMs) ??
      StudyDateUtils.epochMsAt(
        start ? startDate : endDate,
        StudyDateUtils.parseMinutesOfDay(
          _hhmm.hasMatch(startTime.text.trim())
              ? startTime.text.trim()
              : '00:00',
        ),
      );

  void setDate({required bool start, required int date}) {
    if (start) {
      // 시작 날짜를 옮기면 끝 날짜도 같은 만큼(범위 길이 유지)
      endDate += date - startDate;
      startDate = date;
    } else {
      endDate = date;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    startTime.dispose();
    endTime.dispose();
    super.dispose();
  }
}

/// '시작 [날짜][시각]', '끝 [날짜][시각]' 두 줄과 그 아래 한 줄 안내
class DateTimeRangeFields extends ConsumerWidget {
  const DateTimeRangeFields({
    super.key,
    required this.controller,
    this.keyPrefix = 'range',
    this.error,
    this.warning,
  });

  final DateTimeRangeController controller;
  final String keyPrefix;

  /// 저장을 막는 문제(빨강)
  final String? error;

  /// 저장은 되는 알림(주황)
  final String? warning;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    Widget row(bool start) {
      final date = start ? controller.startDate : controller.endDate;
      return Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              start ? '시작' : '끝',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            flex: 3,
            child: OutlinedButton(
              key: ValueKey('${keyPrefix}_${start ? 'start' : 'end'}_date'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              // 날짜와 시각을 한 창에서(issues_1208 X)
              onPressed: () async {
                final ms = await pickAppDateTime(
                  context,
                  ref,
                  initialMs: controller.initialMsOf(start: start),
                  title: start ? '시작 일시' : '끝 일시',
                );
                if (ms != null) controller.setMs(start: start, ms: ms);
              },
              child: Text(
                '${StudyDateUtils.isoFromDayIndex(date)}'
                '(${StudyDateUtils.weekdayOf(date)})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: TextField(
              key: ValueKey('${keyPrefix}_${start ? 'start' : 'end'}_time'),
              controller: start ? controller.startTime : controller.endTime,
              maxLines: 1,
              keyboardType: TextInputType.datetime,
              decoration: const InputDecoration(
                hintText: 'HH:MM',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
        ],
      );
    }

    final note = error ?? warning;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row(true),
          const SizedBox(height: 8),
          row(false),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                note,
                key: ValueKey('${keyPrefix}_note'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: error != null ? c.need : c.amber,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
