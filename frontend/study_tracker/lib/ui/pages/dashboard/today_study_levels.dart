import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../models/app_state.dart';
import '../../../models/app_stats.dart';
import '../../../models/domain_models.dart';
import '../../../models/tracker_levels.dart';
import '../../widget/common/node_color.dart';

/// 오늘(하루 시작 시각 기준) 기록이 있는 노드와 그 조상, 노드마다 자기와
/// 하위 기록의 합. 측정 중인 시간도 넣는다. 계산은 [levelTimes]
/// (트래커 측정 결과와 같은 것)에 오늘 기록 토막을 넘긴 것뿐.
List<LevelTime> todayLevelTimes(AppState st) =>
    levelTimes(st.tree, todaySegments(st));

/// 오늘(하루 시작 시각 기준) 기록 토막. 측정 중인 시간도 넣는다.
List<TimerSegment> todaySegments(AppState st) => [
  for (final p in timedPieces(st, st.todayIndex, st.todayIndex, live: true))
    TimerSegment(nodeId: p.nodeId, startMs: p.fromMs, endMs: p.toMs),
];

/// 대시보드 '오늘 공부 시간' 위젯의 계층별 목록(issues_1208 R).
/// 한 줄: [들여쓰기] [펼치기] [영역 색 점] [이름] [시간]. 상위 노드는 접고 펴며,
/// 처음에는 영역만 펼친다. 측정 중인 노드는 빨간 점. 위젯 높이가 모자라면
/// 목록만 안에서 스크롤된다.
class TodayStudyLevels extends StatefulWidget {
  const TodayStudyLevels({super.key, required this.st});

  final AppState st;

  static const double indent = 12;

  /// 들여쓰기가 차지할 수 있는 줄 폭의 몫
  static const double maxIndentShare = 0.25;

  /// 시간 글자가 차지할 수 있는 줄 폭의 몫
  static const double maxTimeShare = 0.45;

  @override
  State<TodayStudyLevels> createState() => _TodayStudyLevelsState();
}

class _TodayStudyLevelsState extends State<TodayStudyLevels> {
  /// 처음 상태(영역만 펼침)에서 뒤집은 노드
  final Set<String> _flipped = {};

  void _toggle(String id) => setState(() {
    if (!_flipped.remove(id)) _flipped.add(id);
  });

  bool _isOpen(LevelTime l) => (l.depth == 0) != _flipped.contains(l.node.id);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = widget.st;
    final rows = todayLevelTimes(st);
    final measuring = st.activeRun != null ? st.trackerTarget?.nodeId : null;

    // 접힌 노드의 자손은 뺀다(목록은 깊이 우선 순서)
    final shown = <(LevelTime, bool)>[];
    int? hideBelow;
    for (final (i, l) in rows.indexed) {
      if (hideBelow != null && l.depth > hideBelow) continue;
      hideBelow = null;
      final hasKids = i + 1 < rows.length && rows[i + 1].depth > l.depth;
      shown.add((l, hasKids));
      if (hasKids && !_isOpen(l)) hideBelow = l.depth;
    }

    // 줄 수는 오늘 기록이 닿은 노드만큼이라 한 번에 다 만든다
    return SingleChildScrollView(
      key: const ValueKey('study_levels'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (l, hasKids) in shown)
            _row(c, st, l, hasKids, measuring == l.node.id),
        ],
      ),
    );
  }

  Widget _row(
    AppColors c,
    AppState st,
    LevelTime l,
    bool hasKids,
    bool measuring,
  ) {
    final open = _isOpen(l);
    final name = Text(
      l.node.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        fontWeight: l.depth == 0 ? FontWeight.w600 : FontWeight.w400,
        color: c.ink,
      ),
    );
    return LayoutBuilder(
      key: ValueKey('study_level_${l.node.id}'),
      builder: (context, box) => Padding(
        padding: EdgeInsets.only(
          // 깊어도 들여쓰기는 줄 폭의 일부까지만(좁은 칸에서 이름·시간 자리)
          left: math.min(
            l.depth * TodayStudyLevels.indent,
            box.maxWidth * TodayStudyLevels.maxIndentShare,
          ),
          top: 1,
          bottom: 1,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 16,
              child: hasKids
                  ? InkWell(
                      key: ValueKey('study_level_toggle_${l.node.id}'),
                      onTap: () => _toggle(l.node.id),
                      child: Icon(
                        open
                            ? LucideIcons.chevronDown
                            : LucideIcons.chevronRight,
                        size: 13,
                        color: c.mute,
                      ),
                    )
                  : null,
            ),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: nodeDotColor(st, l.node.id) ?? c.mute,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Expanded(child: name),
            if (measuring) ...[
              MeasuringDot(key: ValueKey('study_level_live_${l.node.id}')),
              const SizedBox(width: 4),
            ],
            // 시간은 오른쪽 끝에 붙이고, 좁으면 줄 폭의 일부까지만
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: box.maxWidth * TodayStudyLevels.maxTimeShare,
              ),
              child: Text(
                StudyDateUtils.formatDurationMinutes((l.seconds / 60).floor()),
                key: ValueKey('study_level_time_${l.node.id}'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 11.5,
                  color: measuring ? c.measuring : c.mute,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 측정 중 표시(빨간 점, 색은 테마 AppColors.measuring). 위젯 아래 줄 '측정 중 · …'과 목록 줄이 같이 쓴다.
class MeasuringDot extends StatelessWidget {
  const MeasuringDot({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 7,
    height: 7,
    decoration: BoxDecoration(
      color: context.colors.measuring,
      shape: BoxShape.circle,
    ),
  );
}
