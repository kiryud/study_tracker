// 상태 표시줄·잠금 화면의 측정 알림(뼈대 (최신):188~190, 313~318).
//
// 알림에 보일 것은 측정 상태(시작 시각·쌓인 시간·일시정지·집중/휴식 길이)
// 에서만 계산한다. 알림을 위한 타이머는 따로 돌리지 않는다: 시각은 단조
// 시계(Android elapsedRealtime) 값으로 넘기고, OS의 크로노미터가 그 값으로
// 흐르는 시간을 그린다. 다음 시간 이벤트(포모도로 단계 끝, 시험 단계 끝)도
// 네이티브가 이 값에서 계산해 한 번에 하나만 예약한다.
import 'dart:convert';

import '../../core/enum/app_enums.dart';
import '../../models/app_state.dart';
import '../../models/domain_models.dart';
import '../timer/service/timer_service.dart';

/// 네이티브에 넘기는 측정 알림 한 장. 같은 측정이면 같은 값이라 상태가
/// 바뀔 때만 다시 보낸다([==]).
class MeasureNotice {
  const MeasureNotice._(this.map);

  /// 네이티브가 읽는 값. 키:
  /// - key: 측정 식별값(일반 측정은 세션 id, 시험은 'exam_시작시각')
  /// - title: 지금 재는 노드(시험은 시험 이름)
  /// - mode: up(카운트업) | cycle(포모도로) | steps(시험 단계) | paused
  /// - baseMono: 경과 0인 순간의 단조 시계(up·cycle)
  /// - focusMs·breakMs·withBreak·focusLabel·breakLabel: 포모도로 한 바퀴
  /// - steps: [{label, endMono}] 지금 단계부터 끝까지(시험)
  /// - text: 일시정지 때 보일 글자
  final Map<String, Object?> map;

  String get key => map['key']! as String;

  String toJson() => jsonEncode(map);

  @override
  bool operator ==(Object other) =>
      other is MeasureNotice && other.toJson() == toJson();

  @override
  int get hashCode => toJson().hashCode;
}

/// 시험 측정의 식별값
String examMeasureKey(ActiveExamRun ex) => 'exam_${ex.overallStartMs}';

/// [st]의 측정 알림. 측정 중이 아니거나(결과 창 처리 중 포함) 측정 시계가
/// 없으면(예전 저장본) null.
MeasureNotice? measureNoticeOf(AppState st) {
  final mc = st.measureClock;
  if (mc == null || st.pendingStopResult != null) return null;
  // 측정 시각 [t] → 단조 시계. 측정 시각은 시작 벽시계 + 단조 경과다.
  int monoOf(int t) => mc.anchor.monoMs + (t - mc.anchor.wallMs);

  final run = st.activeRun;
  if (run != null) {
    final title = st.nodeLabel(st.trackerTarget?.nodeId);
    final f = run.focusMin ?? st.defaultFocusMin;
    final b = run.breakMin ?? st.defaultBreakMin;
    if (run.paused) {
      final view = const TimerService().computeView(
        kind: run.kind,
        withBreak: st.pomoBreak,
        run: run,
        nowMs: run.pausedAtMs ?? run.startMs,
        effectiveFocusMin: f,
        effectiveBreakMin: b,
      );
      return MeasureNotice._({
        'key': run.sessionId,
        'title': title,
        'mode': 'paused',
        'text': '일시정지 · ${view.displayClock}',
      });
    }
    final baseMono = monoOf(run.startMs + run.pauseAccMs);
    return MeasureNotice._({
      'key': run.sessionId,
      'title': title,
      'mode': run.kind == TimerKind.stopwatch ? 'up' : 'cycle',
      'baseMono': baseMono,
      if (run.kind != TimerKind.stopwatch) ...{
        'focusMs': f * 60000,
        'breakMs': b * 60000,
        'withBreak': st.pomoBreak,
        'focusLabel': '집중',
        'breakLabel': '휴식',
      },
    });
  }

  final ex = st.activeExamRun;
  if (ex != null) {
    final items = ex.template.items;
    // 지금 단계부터 끝까지 각 단계를 다 쓴다고 보고 끝 시각을 잇는다
    // (앱이 쉬는 동안 단계를 넘기는 규칙과 같음).
    var end = ex.stepStartMs;
    final steps = <Map<String, Object?>>[];
    for (var i = ex.stepIndex; i < items.length; i++) {
      end += items[i].durationMs;
      steps.add({'label': items[i].label, 'endMono': monoOf(end)});
    }
    return MeasureNotice._({
      'key': examMeasureKey(ex),
      'title': ex.template.name,
      'mode': 'steps',
      'steps': steps,
    });
  }
  return null;
}
