// 대시보드 '오늘 공부 시간' 그래프 위젯 세 가지(issues_1208b AN, 써 보고
// 고르는 시험용): 영역 색 누적 가로 막대, 도넛, 하루 시간 축 막대.
// 데이터는 오늘(하루 시작 시각 기준) 기록 토막([todaySegments], 측정 중 포함)
// 이고, 노드별 시간은 [levelTimes](겹치는 시간은 한 번)로 센다. 처음에는
// 영역 단위, 하위가 있는 항목의 칩을 누르면 그 아래 계층으로, '위로'로
// 돌아온다. 그래프 면은 누르는 곳이 아니다(위젯을 누른 것과 같음).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../models/app_state.dart';
import '../../../models/app_stats.dart';
import '../../../models/day_window.dart';
import '../../../models/domain_models.dart';
import '../../../models/tracker_levels.dart';
import '../../widget/common/chip_row.dart';
import '../../widget/common/node_color.dart';
import 'today_study_levels.dart';

/// 그래프 모양
enum TodayGraphKind {
  /// 영역 색 누적 가로 막대
  bar('study_bar'),

  /// 도넛
  donut('study_donut'),

  /// 하루 시간 축 막대
  axis('study_axis');

  const TodayGraphKind(this.widgetId);

  /// 대시보드 카탈로그 id
  final String widgetId;
}

/// 그래프 한 칸: 노드, 그 아래 오늘 시간(초), 하위 계층이 있는가
typedef TodayGraphSlice = ({
  String nodeId,
  String name,
  double seconds,
  bool canOpen,
});

/// [parentId] 아래 한 계층의 칸(null이면 영역). 부모가 직접 받은 시간은
/// 부모 이름의 칸 하나로 끝에 둔다.
List<TodayGraphSlice> todayGraphSlices(
  AppState st,
  List<TimerSegment> segments,
  String? parentId,
) {
  final rows = levelTimes(st.tree, segments);
  bool hasKids(String id) => rows.any((r) => r.node.parentId == id);
  return [
    for (final r in rows)
      if (r.node.parentId == parentId)
        (
          nodeId: r.node.id,
          name: r.node.name,
          seconds: r.seconds,
          canOpen: hasKids(r.node.id),
        ),
    if (parentId != null)
      for (final own in levelTimes(st.tree, [
        for (final s in segments)
          if (s.nodeId == parentId) s,
      ]))
        if (own.node.id == parentId)
          (
            nodeId: own.node.id,
            name: own.node.name,
            seconds: own.seconds,
            canOpen: false,
          ),
  ];
}

/// 구간 [s]가 [parentId] 계층에서 속하는 칸의 노드 id(그 계층 밖이면 null)
String? todayGraphSliceOf(AppState st, TimerSegment s, String? parentId) {
  final path = st.tree.ancestors(s.nodeId);
  if (path.isEmpty) return null;
  if (parentId == null) return path.first.id;
  final i = path.indexWhere((n) => n.id == parentId);
  if (i < 0) return null;
  return i + 1 < path.length ? path[i + 1].id : parentId;
}

class TodayStudyGraph extends StatefulWidget {
  const TodayStudyGraph({super.key, required this.st, required this.kind});

  final AppState st;
  final TodayGraphKind kind;

  /// 막대 높이: 그래프 자리 높이의 몫
  static const double barShare = 0.5;

  /// 도넛 두께: 지름의 몫
  static const double ringShare = 0.2;

  @override
  State<TodayStudyGraph> createState() => _TodayStudyGraphState();
}

class _TodayStudyGraphState extends State<TodayStudyGraph> {
  /// 지금 보는 계층의 부모(null = 영역)
  String? _parent;

  String get _k => widget.kind.name;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = widget.st;
    final segs = todaySegments(st);
    // 보던 노드의 오늘 기록이 없어지면 영역으로
    final parent =
        _parent != null &&
            segs.any((s) => st.tree.isDescendant(s.nodeId, _parent))
        ? _parent
        : null;
    final slices = todayGraphSlices(st, segs, parent);
    Color colorOf(String id) => nodeDotColor(st, id) ?? c.mute;

    // 영역 단계는 '오늘 공부 시간'과 같은 오늘 합계, 하위 단계는 그 노드 합계
    final int totalMin = parent == null
        ? totalMinutes(st, st.todayIndex, st.todayIndex, null, true).floor()
        : ((levelTimes(st.tree, segs)
                          .where((r) => r.node.id == parent)
                          .firstOrNull
                          ?.seconds ??
                      0) /
                  60)
              .floor();
    final levelName = parent == null ? '오늘' : st.tree.nodeOf(parent)?.name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (parent != null) ...[
              _UpButton(
                key: ValueKey('g_${_k}_up'),
                onTap: () =>
                    setState(() => _parent = st.tree.nodeOf(parent)?.parentId),
              ),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                '${levelName ?? ''} '
                '${StudyDateUtils.formatDurationMinutes(totalMin)}',
                key: ValueKey('g_${_k}_level'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: _graph(c, st, segs, slices, parent, colorOf),
          ),
        ),
        ChipRow(
          spacing: 6,
          children: [
            for (final s in slices)
              s.canOpen
                  ? _OpenChip(
                      key: ValueKey('g_${_k}_open_${s.nodeId}'),
                      name: s.name,
                      color: colorOf(s.nodeId),
                      onTap: () => setState(() => _parent = s.nodeId),
                    )
                  : _Legend(
                      key: ValueKey('g_${_k}_leg_${s.nodeId}'),
                      name: s.name,
                      color: colorOf(s.nodeId),
                    ),
          ],
        ),
      ],
    );
  }

  Widget _graph(
    AppColors c,
    AppState st,
    List<TimerSegment> segs,
    List<TodayGraphSlice> slices,
    String? parent,
    Color Function(String) colorOf,
  ) {
    final parts = [
      for (final s in slices)
        if (s.seconds > 0) (s.seconds, colorOf(s.nodeId)),
    ];
    final key = ValueKey('g_$_k');
    switch (widget.kind) {
      case .bar:
        return LayoutBuilder(
          builder: (context, cons) => Center(
            child: SizedBox(
              key: key,
              width: cons.maxWidth,
              height: cons.maxHeight * TodayStudyGraph.barShare,
              child: CustomPaint(
                painter: _StackPainter(parts: parts, track: c.line),
              ),
            ),
          ),
        );
      case .donut:
        return LayoutBuilder(
          builder: (context, cons) {
            final side = math.min(cons.maxWidth, cons.maxHeight);
            return Center(
              child: SizedBox.square(
                key: key,
                dimension: side,
                child: CustomPaint(
                  painter: _DonutPainter(parts: parts, track: c.line),
                ),
              ),
            );
          },
        );
      case .axis:
        final w = DayWindow.of(st, st.todayIndex);
        final runs = [
          for (final s in segs)
            if (todayGraphSliceOf(st, s, parent) case final id?)
              (
                (s.startMs - w.fromMs) / (w.toMs - w.fromMs),
                (s.endMs - w.fromMs) / (w.toMs - w.fromMs),
                colorOf(id),
              ),
        ];
        const quarters = 4;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3,
              child: CustomPaint(
                key: key,
                painter: _AxisPainter(
                  runs: runs,
                  track: c.line,
                  tick: c.mute,
                  ticks: quarters,
                ),
              ),
            ),
            // 하루 시작 시각부터 6시간마다
            Row(
              children: [
                for (var q = 0; q < quarters; q++)
                  Expanded(
                    child: Text(
                      w.formatOffset(q * StudyDateUtils.minutesPerDay ~/ 4),
                      key: ValueKey('g_${_k}_tick_$q'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 9.5, color: c.mute),
                    ),
                  ),
              ],
            ),
          ],
        );
    }
  }
}

/// 위 계층으로 돌아가는 버튼
class _UpButton extends StatelessWidget {
  const _UpButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.bg,
      shape: StadiumBorder(side: BorderSide(color: c.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.cornerLeftUp, size: 12, color: c.ink),
              const SizedBox(width: 3),
              Text(
                '위로',
                maxLines: 1,
                style: TextStyle(fontSize: 11, color: c.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 하위 계층으로 들어가는 칩: 색 점 + 이름 + ›
class _OpenChip extends StatelessWidget {
  const _OpenChip({
    super.key,
    required this.name,
    required this.color,
    required this.onTap,
  });

  final String name;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.bg,
      shape: StadiumBorder(side: BorderSide(color: c.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(7, 2, 4, 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dot(color),
              const SizedBox(width: 4),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: c.ink),
              ),
              Icon(LucideIcons.chevronRight, size: 12, color: c.mute),
            ],
          ),
        ),
      ),
    );
  }
}

/// 하위가 없는 칸의 범례(누르는 곳 아님): 색 점 + 이름
class _Legend extends StatelessWidget {
  const _Legend({super.key, required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _dot(color),
          const SizedBox(width: 4),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: c.mute),
          ),
        ],
      ),
    );
  }
}

Widget _dot(Color color) => Container(
  width: 7,
  height: 7,
  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
);

/// 누적 가로 막대: 칸마다 시간 비율만큼 그 색. 기록이 없으면 빈 막대.
class _StackPainter extends CustomPainter {
  _StackPainter({required this.parts, required this.track});

  final List<(double, Color)> parts;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 4),
    );
    canvas.save();
    canvas.clipRRect(r);
    canvas.drawRect(Offset.zero & size, Paint()..color = track);
    final total = parts.fold<double>(0, (a, p) => a + p.$1);
    var x = 0.0;
    for (final (sec, color) in parts) {
      final w = size.width * sec / total;
      canvas.drawRect(
        Rect.fromLTWH(x, 0, w, size.height),
        Paint()..color = color,
      );
      x += w;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StackPainter old) =>
      old.track != track || !_samePartsAs(old.parts, parts);
}

/// 도넛: 12시 방향부터 시계 방향으로 칸마다 비율만큼
class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.parts, required this.track});

  final List<(double, Color)> parts;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * TodayStudyGraph.ringShare;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - stroke) / 2,
    );
    Paint ring(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, 2 * math.pi, false, ring(track));
    final total = parts.fold<double>(0, (a, p) => a + p.$1);
    var start = -math.pi / 2;
    for (final (sec, color) in parts) {
      final sweep = 2 * math.pi * sec / total;
      canvas.drawArc(rect, start, sweep, false, ring(color));
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.track != track || !_samePartsAs(old.parts, parts);
}

/// 하루 시간 축: 하루 시작부터 24시간 막대 위에 잰 구간을 그 색으로,
/// [ticks]등분 눈금
class _AxisPainter extends CustomPainter {
  _AxisPainter({
    required this.runs,
    required this.track,
    required this.tick,
    required this.ticks,
  });

  /// (시작 몫, 끝 몫, 색). 몫은 하루 창 길이에 대한 비율(0–1)
  final List<(double, double, Color)> runs;
  final Color track;
  final Color tick;
  final int ticks;

  @override
  void paint(Canvas canvas, Size size) {
    final bar = Rect.fromLTWH(0, size.height / 4, size.width, size.height / 2);
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(bar, Radius.circular(bar.height / 4)),
    );
    canvas.drawRect(bar, Paint()..color = track);
    for (final (a, b, color) in runs) {
      canvas.drawRect(
        Rect.fromLTRB(
          bar.left + bar.width * a.clamp(0, 1),
          bar.top,
          bar.left + bar.width * b.clamp(0, 1),
          bar.bottom,
        ),
        Paint()..color = color,
      );
    }
    canvas.restore();
    final p = Paint()
      ..color = tick
      ..strokeWidth = 1;
    for (var q = 0; q <= ticks; q++) {
      final x = size.width * q / ticks;
      canvas.drawLine(Offset(x, bar.bottom), Offset(x, size.height), p);
    }
  }

  @override
  bool shouldRepaint(_AxisPainter old) =>
      old.track != track ||
      old.tick != tick ||
      old.ticks != ticks ||
      old.runs.length != runs.length ||
      [
        for (var i = 0; i < runs.length; i++) old.runs[i] != runs[i],
      ].any((x) => x);
}

bool _samePartsAs(List<(double, Color)> a, List<(double, Color)> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
