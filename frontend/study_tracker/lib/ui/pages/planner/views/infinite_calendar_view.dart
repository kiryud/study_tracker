import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../app/router/app_page.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/selection_style.dart';
import '../../../../core/enum/app_enums.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/utils/study_date_utils.dart';
import '../../../../feature/local/provider/app_state_provider.dart';
import '../../../../models/app_state.dart';
import '../../../../models/domain_models.dart';
import '../../../../models/inbox.dart';
import '../../../../models/infinite_header.dart';
import '../../../../models/calendar_label_groups.dart';
import '../../../widget/common/allow_wrap.dart';
import '../../../widget/common/coachmark.dart';
import '../../../widget/common/help_texts.dart';
import '../../../widget/common/preview_frame.dart';
import '../../../widget/common/node_color.dart';
import 'selection_ring.dart';
import '../../../../models/plan_progress.dart';
import '../../../widget/common/calendar_marks_ui.dart';
import '../../../widget/common/day_color.dart';
import '../../../widget/common/action_sheet.dart';
import '../../../../models/calendar_marks.dart';

/// ver.1.0.1 수직 ∞ 보기:
/// - 왼쪽 달력(고정) + 특이사항 열 1칸(고정) + 영역 묶음(영역 열 1칸 + 대상 열 1·3·7칸)
/// - 달성률 열 제거 (분석에서 확인)
/// - 범위는 끝이 없다(4000줄 창을 스크롤에 따라 옮김). 단위 전환·오늘 버튼은 기준점(노란 점) 줄에 그 날을 둔다
/// - 핀치/Ctrl+휠: 달력 위에서는 단위 전환, 계획 열 위에서는 해당 열 칸 수 1·3·7 한 단계씩
class InfiniteCalendarView extends ConsumerStatefulWidget {
  const InfiniteCalendarView({
    super.key,
    required this.onTapDay,
    required this.onTapBar,
    required this.onTapEmptyLane,
    required this.onTapCheck,
  });

  final ValueChanged<int> onTapDay;
  final ValueChanged<PlanBar> onTapBar;
  final void Function(String laneId, int dayIndex) onTapEmptyLane;
  final ValueChanged<PlanCheckItem> onTapCheck;

  @override
  ConsumerState<InfiniteCalendarView> createState() =>
      _InfiniteCalendarViewState();
}

class _InfiniteCalendarViewState extends ConsumerState<InfiniteCalendarView> {
  static const double cellSize = 30.0;

  /// 목차 기준점(노란 점) 크기. 색은 테마 AppColors.anchorDot
  static const anchorDotSize = 12.0;
  static const anchorDotHit = 28.0;
  static const anchorDotKey = ValueKey('inf_anchor_dot');

  /// 처음 사용 안내를 띄우려고 기다리거나 보여 주는 중
  bool _tourPending = false;

  /// 아직 안 본 ∞ 보기 안내를 그린 뒤 띄운다(issues_1208 O-9). 미리보기
  /// 안이면 띄우지 않는다. 끝까지 보거나 건너뛰면 본 것으로 저장한다.
  void _maybeStartTour(AppState st, AppStateNotifier notifier) {
    if (_tourPending ||
        !CoachmarkAutoStart.enabled ||
        st.seenCoachmarks.contains(infiniteTourId) ||
        PreviewScope.of(context)) {
      return;
    }
    final scope = CoachScope.maybeOf(context);
    if (scope == null) return;
    _tourPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await scope.run(infiniteTourSteps);
      notifier.markCoachmarkSeen(infiniteTourId);
      if (mounted) _tourPending = false;
    });
  }

  late final ScrollController _vCalCtrl;
  late final ScrollController _vLaneCtrl;
  late final ScrollController _hHeaderCtrl;
  late final ScrollController _hBodyCtrl;

  bool _syncingV = false;
  bool _syncingH = false;
  bool _snapping = false;

  /// 지금 창(행 나눔·창 위치)
  late _InfiniteRowModel _model;

  /// 화면 맨 윗줄(창 안 행 번호)
  late int _topRow;

  /// 목차 기준점이 가리키는 날(그 줄의 첫날)
  late int _anchorDay;

  /// 본문 높이에 들어가는 가로 격자선 수(기준점이 갈 수 있는 끝)
  int _maxAnchorLine = 0;

  /// 끄는 중인 기준점 자리(놓으면 저장)
  int? _dragLine;
  int _dragStartLine = 0;
  int? _dragPointer;
  double _dragOriginY = 0;

  /// 지난 빌드의 행 나눔(단위·주 시작 요일). 바뀌면 기준점 날을 다시 맞춘다.
  (PlannerUnit, int)? _lastUnit;
  late int _lastTodayJump;
  double _pinchBaseScale = 1.0;
  bool _pinchTriggered = false;

  int _anchorLine(AppState st) =>
      _dragLine ?? math.min(st.infiniteAnchorLine, _maxAnchorLine);

  @override
  void initState() {
    super.initState();
    final st0 = ref.read(appStateProvider);
    _anchorDay = st0.todayIndex;
    _lastTodayJump = st0.todayJumpSeq;
    _model = _InfiniteRowModel.around(
      st0.infiniteUnit,
      st0.weekStartDay,
      _anchorDay,
    );
    _lastUnit = (st0.infiniteUnit, st0.weekStartDay);
    // 오늘 줄이 기준점 자리에 오게
    final initialOffset = _offsetPutting(_anchorDay, st0.infiniteAnchorLine);
    _topRow = (initialOffset / cellSize).floor();

    _vCalCtrl = ScrollController(initialScrollOffset: initialOffset);
    _vLaneCtrl = ScrollController(initialScrollOffset: initialOffset);
    _hHeaderCtrl = ScrollController();
    _hBodyCtrl = ScrollController();

    _vCalCtrl.addListener(_onCalVerticalScroll);
    _vLaneCtrl.addListener(_onLaneVerticalScroll);
    _hHeaderCtrl.addListener(() {
      if (_syncingH || !_hBodyCtrl.hasClients) return;
      _syncingH = true;
      _hBodyCtrl.jumpTo(
        _hHeaderCtrl.offset.clamp(0.0, _hBodyCtrl.position.maxScrollExtent),
      );
      _syncingH = false;
    });
    _hBodyCtrl.addListener(() {
      if (_syncingH || !_hHeaderCtrl.hasClients) return;
      _syncingH = true;
      _hHeaderCtrl.jumpTo(
        _hBodyCtrl.offset.clamp(0.0, _hHeaderCtrl.position.maxScrollExtent),
      );
      _syncingH = false;
    });
  }

  /// [day]의 줄이 [line]번째 격자선 아래에 오는 세로 오프셋(지금 창 기준)
  double _offsetPutting(int day, int line) =>
      math.max(0.0, (_model.rowOfDay(day) - line) * cellSize);

  void _onCalVerticalScroll() {
    if (_syncingV) return;
    _syncingV = true;
    if (_vLaneCtrl.hasClients) {
      _vLaneCtrl.jumpTo(
        _vCalCtrl.offset.clamp(0.0, _vLaneCtrl.position.maxScrollExtent),
      );
    }
    _updateFromScroll(_vCalCtrl.offset);
    _syncingV = false;
  }

  void _onLaneVerticalScroll() {
    if (_syncingV) return;
    _syncingV = true;
    if (_vCalCtrl.hasClients) {
      _vCalCtrl.jumpTo(
        _vLaneCtrl.offset.clamp(0.0, _vCalCtrl.position.maxScrollExtent),
      );
    }
    _updateFromScroll(_vLaneCtrl.offset);
    _syncingV = false;
  }

  /// 맨 윗줄과 기준점 날을 스크롤 위치에서 다시 계산한다. 기준점 줄은 가장
  /// 가까운 격자선(반올림) 기준이라 스냅이 끝난 뒤의 줄과 같다.
  void _updateFromScroll(double offset) {
    final st = ref.read(appStateProvider);
    final top = (offset / cellSize).floor();
    final anchorRow = (offset / cellSize).round() + _anchorLine(st);
    final day = _model.rowStartDay(anchorRow);
    if (top != _topRow || day != _anchorDay) {
      setState(() {
        _topRow = top;
        _anchorDay = day;
      });
    }
  }

  /// 스크롤이 끝나면 가장 가까운 격자선에 맞추고(스냅), 창 끝에 가까우면 창을
  /// 옮긴다(재중심). 맞추는 동안·맞춘 뒤 옮기는 동안의 알림은 무시한다.
  bool _onScrollNotification(ScrollNotification n) {
    if (n is! ScrollEndNotification ||
        n.metrics.axis != Axis.vertical ||
        _syncingV ||
        _snapping) {
      return false;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _snapAndRecenter());
    return false;
  }

  Future<void> _snapAndRecenter() async {
    if (!mounted || !_vCalCtrl.hasClients || _snapping) return;
    final pos = _vCalCtrl.position;
    final off = pos.pixels;
    final target = ((off / cellSize).round() * cellSize).clamp(
      pos.minScrollExtent,
      pos.maxScrollExtent,
    );
    if ((target - off).abs() > 0.5) {
      _snapping = true;
      try {
        await _vCalCtrl.animateTo(
          target,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
        );
      } finally {
        _snapping = false;
      }
      if (!mounted) return;
    }
    _recenterIfNeeded();
  }

  void _recenterIfNeeded() {
    if (!_vCalCtrl.hasClients) return;
    final off = _vCalCtrl.offset;
    final top = (off / cellSize).floor();
    const n = _InfiniteRowModel.rowCount;
    const margin = _InfiniteRowModel.recenterMargin;
    if (top >= margin && top <= n - margin) return;
    final shift = top - n ~/ 2;
    _moveWindow(_model.shifted(_model.first + shift), off - shift * cellSize);
  }

  /// 창을 [next]로 바꾸고 두 세로 스크롤을 [offset]으로(같은 날이 같은 자리).
  /// 빌드 중에 부르면([inBuild]) 다시 그리기를 요청하지 않는다.
  void _moveWindow(
    _InfiniteRowModel next,
    double offset, {
    bool inBuild = false,
  }) {
    if (inBuild) {
      _model = next;
    } else {
      setState(() => _model = next);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncingV = true;
      if (_vCalCtrl.hasClients) _vCalCtrl.jumpTo(offset);
      if (_vLaneCtrl.hasClients) _vLaneCtrl.jumpTo(offset);
      _syncingV = false;
      _updateFromScroll(offset);
    });
  }

  /// [day]를 창 가운데로 두고 그 줄을 기준점 자리로(빌드 중에 부른다)
  void _jumpToDay(AppState st, int day) {
    final next = _InfiniteRowModel.around(
      st.infiniteUnit,
      st.weekStartDay,
      day,
    );
    final offset = math.max(
      0.0,
      (next.rowOfDay(day) - _anchorLine(st)) * cellSize,
    );
    _anchorDay = day;
    _moveWindow(next, offset, inBuild: true);
  }

  @override
  void dispose() {
    _vCalCtrl.dispose();
    _vLaneCtrl.dispose();
    _hHeaderCtrl.dispose();
    _hBodyCtrl.dispose();
    super.dispose();
  }

  /// 잘린 머리 제목 끝에 '.' 점 찍기
  /// 목업 fitLabel: 실제 글꼴로 폭을 재서 [avail]에 들어가면 그대로, 아니면
  /// 들어가는 만큼 남기고 끝에 말줄임(…).
  static String fitLabel(
    BuildContext context,
    String text,
    double avail,
    TextStyle style,
  ) {
    if (avail <= 0 || text.isEmpty) return '';
    final base = DefaultTextStyle.of(context).style.merge(style);
    final scaler = MediaQuery.textScalerOf(context);
    double widthOf(String t) {
      final tp = TextPainter(
        text: TextSpan(text: t, style: base),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final w = tp.width;
      tp.dispose();
      return w;
    }

    if (widthOf(text) <= avail) return text;
    final dotW = widthOf('…');
    var out = '';
    for (final ch in text.characters) {
      if (widthOf('$out$ch') + dotW > avail) break;
      out += ch;
    }
    return out.isEmpty ? '' : '$out…';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);

    // 단위·주 시작 요일이 바뀌면 기준점 날이 기준점 자리에 그대로 오게
    final rowKey = (st.infiniteUnit, st.weekStartDay);
    if (_lastUnit != rowKey) {
      _lastUnit = rowKey;
      _jumpToDay(st, _anchorDay);
    }
    // 오늘 버튼
    if (_lastTodayJump != st.todayJumpSeq) {
      _lastTodayJump = st.todayJumpSeq;
      _jumpToDay(st, st.todayIndex);
    }
    _maybeStartTour(st, notifier);

    final rowModel = _model;
    final isWeekUnit = st.infiniteUnit == .week;
    final dayCols = st.infiniteCalExpanded ? 7 : 2;
    // 왼쪽 달력 열 수 + 특이사항 열 1칸
    final calCols = isWeekUnit ? (2 + dayCols + 1) : 5;
    final calWidth = calCols * cellSize;

    // 목차(영역 순서·기간 밖 영역 숨김)는 기준점이 가리키는 날로 만든다.
    // 화면에 걸친 행은 맨 윗줄부터 화면 높이만큼.
    final visibleRowsEstimate = (context.screenHeight / cellSize).ceil();
    final topRow = _topRow;
    final bottomRow = topRow + visibleRowsEstimate;
    final layout = _InfiniteGridLayout.compute(
      st: st,
      rowModel: rowModel,
      anchorDay: _anchorDay,
      topRow: topRow,
      bottomRow: bottomRow,
      cellSize: cellSize,
    );
    // 머리줄 행 수는 트리에서 계산(issues_1208 L-1)
    final headerRows = layout.rows;
    final headerHeight = headerRows * cellSize;

    return GestureDetector(
      onTap: () {
        if (st.selectedHeaderKey != null) {
          notifier.tapInfiniteHeaderCell(null);
        }
      },
      // 칸 크기는 30dp 고정이라 칸 안 글자는 배율을 키우지 않는다.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.0,
        child: Stack(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final rightViewportW = (constraints.maxWidth - calWidth).clamp(
                  90.0,
                  4000.0,
                );
                // 기준점이 갈 수 있는 끝: 본문에 보이는 마지막 격자선
                _maxAnchorLine = math.max(
                  0,
                  ((constraints.maxHeight - headerHeight) / cellSize).floor(),
                );
                final totalLaneWidth = math.max(
                  layout.totalWidth,
                  rightViewportW,
                );

                return Column(
                  children: [
                    // 1) 상단 고정 헤더 행 (왼쪽 달력 머리 + 오른쪽 분류 머리).
                    // 머리 버튼의 툴팁은 위로 띄운다: 아래로 뜨면 본문 첫 줄의
                    // 노란 점을 덮고, 툴팁 상자가 누르기를 받아 가 점을 다시
                    // 끌 수 없다(issues_1208b BA-2).
                    SizedBox(
                      height: headerHeight,
                      child: TooltipTheme(
                        data: TooltipTheme.of(
                          context,
                        ).copyWith(preferBelow: false),
                        child: Row(
                          children: [
                            _buildLeftCalendarHeader(
                              context,
                              c,
                              st,
                              notifier,
                              calWidth,
                              isWeekUnit,
                            ),
                            Expanded(
                              child: SingleChildScrollView(
                                controller: _hHeaderCtrl,
                                scrollDirection: Axis.horizontal,
                                child: SizedBox(
                                  width: totalLaneWidth,
                                  height: headerHeight,
                                  child: CoachTarget(
                                    id: 'inf_header',
                                    child: _buildClassificationHeader(
                                      c,
                                      st,
                                      notifier,
                                      layout,
                                      headerRows,
                                      totalLaneWidth,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // 2) 본문 스크롤 영역 (왼쪽 고정 달력·특이사항 열 + 오른쪽 가로·세로 레인).
                    // 세로 스크롤이 끝나면 격자선에 맞추고 창을 옮긴다.
                    Expanded(
                      child: NotificationListener<ScrollNotification>(
                        onNotification: _onScrollNotification,
                        child: Row(
                          children: [
                            // 왼쪽 달력 + 특이사항 열 (핀치/Ctrl+휠 시 단위 전환)
                            Listener(
                              onPointerSignal: (ev) {
                                if (ev is PointerScrollEvent &&
                                    (HardwareKeyboard
                                            .instance
                                            .isControlPressed ||
                                        HardwareKeyboard
                                            .instance
                                            .isMetaPressed)) {
                                  notifier.stepInfiniteUnit(
                                    ev.scrollDelta.dy < 0 ? 1 : -1,
                                  );
                                }
                              },
                              child: GestureDetector(
                                onScaleStart: (_) {
                                  _pinchBaseScale = 1.0;
                                  _pinchTriggered = false;
                                },
                                onScaleUpdate: (d) {
                                  if (_pinchTriggered) return;
                                  if (d.scale / _pinchBaseScale > 1.28) {
                                    _pinchTriggered = true;
                                    notifier.stepInfiniteUnit(1);
                                  } else if (d.scale / _pinchBaseScale < 0.76) {
                                    _pinchTriggered = true;
                                    notifier.stepInfiniteUnit(-1);
                                  }
                                },
                                child: CoachTarget(
                                  id: 'inf_dates',
                                  child: SizedBox(
                                    width: calWidth,
                                    child: LayoutBuilder(
                                      builder: (context, calBox) => Stack(
                                        children: [
                                          ListView.builder(
                                            controller: _vCalCtrl,
                                            // 안전 영역 여백을 넣지 않는다(계획
                                            // 영역과 길이가 같아야 함께 움직임)
                                            padding: EdgeInsets.zero,
                                            itemExtent: cellSize,
                                            itemCount:
                                                _InfiniteRowModel.rowCount,
                                            itemBuilder: (ctx, rIdx) =>
                                                _buildCalendarRow(
                                                  ctx,
                                                  c,
                                                  st,
                                                  rowModel,
                                                  rIdx,
                                                  calCols,
                                                  isWeekUnit,
                                                ),
                                          ),
                                          Positioned.fill(
                                            child: _buildCalLabels(
                                              context,
                                              c,
                                              st,
                                              rowModel,
                                              calBox.maxHeight,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // 오른쪽 계획 레인 영역 (Ctrl+휠: 해당 계획 열 칸 수 1·3·7)
                            Expanded(
                              child: CoachTarget(
                                id: 'inf_body',
                                child: SingleChildScrollView(
                                  controller: _hBodyCtrl,
                                  scrollDirection: Axis.horizontal,
                                  child: SizedBox(
                                    width: totalLaneWidth,
                                    child: SingleChildScrollView(
                                      controller: _vLaneCtrl,
                                      child: _buildLanesBodyCanvas(
                                        c,
                                        st,
                                        notifier,
                                        rowModel,
                                        layout,
                                        totalLaneWidth,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

            // 목차 기준점(노란 점)
            _buildAnchorDot(c, st, notifier, calWidth, headerHeight),
          ],
        ),
      ),
    );
  }

  /// 점 끌기를 마친다([commit]이면 놓은 줄을 저장)
  void _endAnchorDrag(
    int pointer,
    AppStateNotifier notifier, {
    required bool commit,
  }) {
    if (pointer != _dragPointer) return;
    final v = _dragLine;
    setState(() {
      _dragPointer = null;
      _dragLine = null;
    });
    if (commit && v != null) notifier.setInfiniteAnchorLine(v);
  }

  /// 목차 기준점(노란 점): 왼쪽 고정 영역의 가장 오른쪽 세로줄 위, 가로 격자선과
  /// 만나는 점. 세로로만 움직이고, 눌러 끌면 다른 격자선으로 옮긴다(놓으면
  /// 저장). 내용을 스크롤해도 화면의 같은 줄에 머문다.
  Widget _buildAnchorDot(
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
    double calWidth,
    double headerHeight,
  ) {
    final line = _anchorLine(st);
    const half = anchorDotHit / 2;
    // 왼쪽 고정 영역(달력 + 특이사항 열, 폭 calWidth)의 가장 오른쪽 세로선은
    // 특이사항 칸 안쪽 오른쪽 끝 1px([calWidth − 1, calWidth])이다. 점 중심을
    // 그 선 가운데에 둔다(issues_1208b BA-3).
    const gridLine = 1.0;
    return Positioned(
      key: anchorDotKey,
      left: calWidth - gridLine / 2 - half,
      top: headerHeight + line * cellSize - half,
      width: anchorDotHit,
      height: anchorDotHit,
      // 점 위에서 누른 포인터는 바로 점이 가진다(issues_1208 H-1): 즉시 이기는
      // 인식기로 스크롤·핀치 같은 다른 제스처를 물리고, 움직임은 Listener로
      // 따라간다. 마우스·터치 모두 누르자마자 끈다.
      child: CoachTarget(
        id: 'inf_anchor',
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: {
            EagerGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                  EagerGestureRecognizer.new,
                  (_) {},
                ),
          },
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => setState(() {
              _dragPointer = e.pointer;
              _dragOriginY = e.position.dy;
              _dragStartLine = line;
              _dragLine = line;
            }),
            onPointerMove: (e) {
              if (e.pointer != _dragPointer) return;
              final next =
                  (_dragStartLine +
                          ((e.position.dy - _dragOriginY) / cellSize).round())
                      .clamp(0, _maxAnchorLine);
              if (next != _dragLine) {
                setState(() => _dragLine = next);
                _updateFromScroll(_vCalCtrl.hasClients ? _vCalCtrl.offset : 0);
              }
            },
            onPointerUp: (e) =>
                _endAnchorDrag(e.pointer, notifier, commit: true),
            onPointerCancel: (e) =>
                _endAnchorDrag(e.pointer, notifier, commit: false),
            child: Center(
              child: Container(
                width: anchorDotSize,
                height: anchorDotSize,
                decoration: BoxDecoration(
                  color: c.anchorDot,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.ink.withValues(alpha: 0.55)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 왼쪽 위 달력 머리(issues_1208b AQ). 세로 세 줄:
  /// 1줄 = [1·3·7](연 열 위) … 빈칸 … [달력 접기·펴기](특이사항 열 위),
  /// 2줄 = 연 | 월 | 요일(요일 칸 병합) | 특이사항 아이콘(글자 없음),
  /// 3줄 = 빈칸 | 빈칸 | 요일 이름(접으면 시작·끝 요일) | 빈칸.
  /// 1줄은 맨 위, 3줄은 본문 바로 위에 붙고, 분류 머리가 3줄보다 높으면 2줄이
  /// 남는 높이를 차지한다(분류 머리는 최소 3줄, issues_1208b BC). 주가 아닌
  /// 단위도 본문 열마다 병합 칸에 열 이름을 둔다(연: 연 / 월: 연·월 /
  /// 일: 연·월·일·요일). 1·3·7 버튼 폭은 연 열 폭.
  Widget _buildLeftCalendarHeader(
    BuildContext context,
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
    double calWidth,
    bool isWeekUnit,
  ) {
    // 모든 열 칸 수 단계(1 → 3 → 7 → 1). 모든 단위에서 쓴다.
    const steps = AppState.laneCellSteps;
    final nextCells =
        steps[(steps.indexOf(st.infiniteLaneCells) + 1) % steps.length];
    final dayCols = st.infiniteCalExpanded ? 7 : 2;
    final unit = st.infiniteUnit;
    final yearWidth = cellSize * _yearColCells(unit);

    // 머리 칸 하나: 오른쪽·아래 격자선
    Widget cell(double width, {Key? key, Widget? child, bool bottom = true}) =>
        Container(
          key: key,
          width: width,
          height: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.surf,
            border: Border(
              right: BorderSide(color: c.line),
              bottom: bottom ? BorderSide(color: c.line) : BorderSide.none,
            ),
          ),
          child: child,
        );
    Widget label(String text, {Color? color}) => Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.clip,
      softWrap: false,
      style: TextStyle(fontSize: 11.5, color: color ?? c.mute),
    );

    // 1줄: [1·3·7] 빈칸 [달력 접기·펴기]
    final row1 = Row(
      children: [
        CoachTarget(
          id: 'inf_lane_cells',
          child: _HeaderGridButton(
            key: const ValueKey('inf_lane_cells'),
            width: yearWidth,
            tooltip: '모든 계획 칸 $nextCells칸으로',
            onTap: notifier.cycleAllLaneCells,
            child: Text(
              '${st.infiniteLaneCells}',
              maxLines: 1,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: c.mute,
              ),
            ),
          ),
        ),
        // 연 단위는 연 열 바로 옆이 특이사항 열이라 사이 빈칸이 없다
        if (unit != .year) Expanded(child: cell(double.infinity)),
        _HeaderGridButton(
          key: const ValueKey('inf_cal_fold'),
          width: cellSize,
          enabled: isWeekUnit,
          tooltip: isWeekUnit
              ? (st.infiniteCalExpanded ? '달력 접기' : '달력 펼치기')
              : '주 단위에서만 접어요',
          onTap: notifier.toggleInfiniteCalendarFold,
          child: Icon(
            st.infiniteCalExpanded || !isWeekUnit
                ? LucideIcons.chevronLeft
                : LucideIcons.chevronRight,
            size: 15,
            color: isWeekUnit ? c.mute : c.line,
          ),
        ),
      ],
    );

    // 특이사항 열 머리 -> 특이사항 목록. 아이콘(처리할 것이 있으면 옆에 개수)
    final special = _HeaderGridButton(
      key: const ValueKey('inf_special_head'),
      width: cellSize,
      // 1줄 아래 남은 높이 전체를 차지하는 병합 칸. 아래 선은 머리 전체가 맡는다
      bottom: false,
      tooltip: '특이사항 목록',
      onTap: () => context.push(AppPage.specialList.path),
      child: _IconWithCount(
        icon: LucideIcons.listChecks,
        count: st.openChecksSorted.length,
        color: c.mute,
      ),
    );

    // 2·3줄(issues_1208b AW): 연·월·특이사항 열은 2·3줄을 하나로 병합한 세로
    // 칸이고 글자·아이콘은 그 가운데. 열 폭은 본문과 같다(연 열은
    // _yearColCells, 월 단위의 월 열은 2칸). 주 단위의 요일 열만 2줄
    // '요일'(요일 칸 병합) + 3줄 요일 이름(접으면 시작·끝 요일)으로 나뉜다.
    // 본문과 맞닿는 아래 선은 머리 전체의 아래 선이 맡는다.
    final weekdayNames = Row(
      children: [
        for (final (k, wd) in StudyDateUtils.weekdaysFrom(
          st.weekStartDay,
        ).indexed.where((e) => st.infiniteCalExpanded || e.$1 % 6 == 0))
          cell(
            cellSize,
            key: ValueKey('inf_wd_$k'),
            bottom: false,
            child: label(
              wd,
              color: weekdayTextColor(c, st, (st.weekStartDay + k) % 7),
            ),
          ),
      ],
    );
    final rest = Row(
      children: [
        cell(
          yearWidth,
          key: const ValueKey('inf_head_year'),
          bottom: false,
          child: label('연'),
        ),
        if (unit != .year)
          cell(
            unit == .month ? cellSize * 2 : cellSize,
            key: const ValueKey('inf_head_month'),
            bottom: false,
            child: label('월'),
          ),
        if (unit == .day) ...[
          cell(
            cellSize,
            key: const ValueKey('inf_head_day'),
            bottom: false,
            child: label('일'),
          ),
          cell(
            cellSize,
            key: const ValueKey('inf_head_weekday'),
            bottom: false,
            child: label('요일'),
          ),
        ],
        if (isWeekUnit)
          SizedBox(
            width: cellSize * dayCols,
            child: Column(
              children: [
                Expanded(
                  child: cell(
                    cellSize * dayCols,
                    key: const ValueKey('inf_head_weekday'),
                    child: label('요일'),
                  ),
                ),
                SizedBox(height: cellSize, child: weekdayNames),
              ],
            ),
          ),
        special,
      ],
    );

    return Container(
      width: calWidth,
      decoration: BoxDecoration(
        color: c.surf,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Column(
        children: [
          SizedBox(height: cellSize, child: row1),
          Expanded(child: rest),
        ],
      ),
    );
  }

  /// 왼쪽 달력에서 연 열이 차지하는 칸 수. 머리(1·3·7 버튼, '연' 칸)와 본문
  /// 연 칸, 연 라벨이 함께 쓴다.
  static int _yearColCells(PlannerUnit unit) => switch (unit) {
    .year => 4,
    .month => 2,
    .week || .day => 1,
  };

  /// 줄 머리의 색 점(누르면 그 열 칸 수 1·3·7 순환). 펼친 줄이면 칸 수와
  /// 상관없이 늘 둔다(1칸 폭은 자리가 점 하나뿐이라 이름 없이 점만).
  bool _showsLeafDot(AppState st, _HeaderBoxSpec box) =>
      box.leafColor != null &&
      box.laneId != null &&
      st.collapsedColumns[box.key] != true;

  Widget _buildClassificationHeader(
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
    _InfiniteGridLayout layout,
    int headerRows,
    double totalLaneWidth,
  ) {
    final boxes = layout.buildHeaderBoxes(st, cellSize);
    final firstFold = boxes.where((b) => b.foldOf != null).firstOrNull;
    return Container(
      key: const ValueKey('inf_class_header'),
      width: totalLaneWidth,
      decoration: BoxDecoration(
        color: c.surf,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Stack(
        children: [
          for (final box in boxes)
            if (box.foldOf case final foldKey?)
              // 접기 버튼(L-1): 영역·보이는 중간 노드 아래 빈 칸. 누르면 그
              // 노드의 하위를 가로로 접고 편다.
              Positioned(
                left: box.x,
                top: box.row * cellSize,
                width: box.width,
                height: box.rowSpan * cellSize,
                // 처음 사용 안내는 첫 접기 버튼을 가리킨다
                child: CoachTarget(
                  id: identical(box, firstFold)
                      ? 'inf_fold'
                      : 'inf_fold_${box.key}',
                  child: Tooltip(
                    message: box.folded ? '하위 펼치기' : '하위 접기',
                    child: InkWell(
                      key: ValueKey('inf_fold_${box.key.substring(2)}'),
                      onTap: () => notifier.toggleHeaderFold(foldKey),
                      child: Container(
                        alignment: Alignment.topCenter,
                        padding: const EdgeInsets.only(top: 7),
                        decoration: BoxDecoration(
                          color: c.surf,
                          border: Border(
                            right: BorderSide(color: c.line),
                            bottom: BorderSide(color: c.line),
                          ),
                        ),
                        child: Icon(
                          box.folded
                              ? LucideIcons.chevronRight
                              : LucideIcons.chevronLeft,
                          size: 14,
                          color: c.mute,
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else if (_showsLeafDot(st, box) case final leafDot)
              Positioned(
                left: box.x,
                top: box.row * cellSize,
                width: box.width,
                height: box.rowSpan * cellSize,
                child: GestureDetector(
                  onTap: box.selectable
                      ? () => notifier.tapInfiniteHeaderCell(box.key)
                      : null,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: box.width <= cellSize ? 2 : 7,
                    ),
                    decoration: BoxDecoration(
                      color: box.isArea
                          ? c.surf
                          : (box.isLeaf ? c.surf : c.surf2),
                      border: Border(
                        right: BorderSide(color: c.line),
                        bottom: BorderSide(color: c.line),
                      ),
                    ),
                    foregroundDecoration: st.selectedHeaderKey == box.key
                        ? BoxDecoration(
                            border: Border.all(color: c.sel, width: 2),
                          )
                        : null,
                    child: Row(
                      mainAxisAlignment: box.width <= cellSize
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.start,
                      children: [
                        if (box.areaDotColor != null)
                          GestureDetector(
                            onTap: () =>
                                notifier.cycleAreaColumnWidth(box.title),
                            child: Container(
                              width: 18,
                              height: 18,
                              alignment: Alignment.center,
                              child: Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: box.areaDotColor,
                                  shape: BoxShape.circle,
                                  // 고리: 점 밖으로 그리는 테두리(크기·자리 그대로)
                                  border: Border.all(
                                    color: c.sel.withValues(alpha: 0.6),
                                    width: 2.5,
                                    strokeAlign: BorderSide.strokeAlignOutside,
                                  ),
                                ),
                              ),
                            ),
                          )
                        else if (leafDot)
                          GestureDetector(
                            key: ValueKey('inf_leaf_dot_${box.laneId}'),
                            onTap:
                                (st.selectedHeaderKey == box.key &&
                                    box.laneId != null)
                                ? () => notifier.cycleLaneCells(box.laneId!)
                                : null,
                            child: Container(
                              width: 16,
                              height: 16,
                              alignment: Alignment.center,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: box.leafColor,
                                  shape: BoxShape.circle,
                                  // 고른 칸의 고리: 점 밖으로 그리는 테두리(크기·자리 그대로)
                                  border: st.selectedHeaderKey == box.key
                                      ? Border.all(
                                          color: c.sel.withValues(alpha: 0.65),
                                          width: 2.5,
                                          strokeAlign:
                                              BorderSide.strokeAlignOutside,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          ),
                        // 1칸 폭에서는 점과 이름 중 하나만(점이 보이면 이름 숨김)
                        if (box.title.isNotEmpty &&
                            !(box.areaDotColor != null &&
                                box.width <= cellSize) &&
                            !(leafDot && box.width <= cellSize))
                          Flexible(
                            child: Builder(
                              builder: (context) {
                                // 목업 hdrBoxes3: 좁은 칸(1칸)은 양옆 6, 아니면 16,
                                // 색 점이 있으면 14 더 뺀 폭에 맞춘다.
                                final narrow = box.width <= cellSize;
                                final hasDot =
                                    box.areaDotColor != null ||
                                    (box.leafColor != null && !narrow);
                                final avail =
                                    box.width -
                                    (narrow ? 6 : 16) -
                                    (hasDot ? 14 : 0);
                                final style = TextStyle(
                                  fontSize: box.isArea ? 12.5 : 12,
                                  fontWeight: box.isArea
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: box.isLeaf || box.isArea
                                      ? c.ink
                                      : c.mute,
                                );
                                return Padding(
                                  padding: EdgeInsets.only(
                                    left: narrow ? 0 : 3,
                                  ),
                                  child: Text(
                                    fitLabel(context, box.title, avail, style),
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.clip,
                                    style: style,
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildCalendarRow(
    BuildContext context,
    AppColors c,
    AppState st,
    _InfiniteRowModel rowModel,
    int rowIdx,
    int calCols,
    bool isWeekUnit,
  ) {
    final rowStart = rowModel.rowStartDay(rowIdx);
    final rowEnd = rowModel.rowEndDay(rowIdx);
    final dObj = StudyDateUtils.dateFromDayIndex(rowStart);

    // 달력 칠하기(목업 Gantt): 고른 계획은 그 날들을 줄 색으로 채우고,
    // 고른 머리(또는 계획만 골랐으면 그 계획의 영역·줄)의 기간은 테두리.
    // 바깥 링 = 영역, 안쪽 링 = 줄(또는 고른 중간 분류), 채우기 = 계획.
    final selectedBar = st.selectedBarId == null
        ? null
        : st.bars.where((b) => b.id == st.selectedBarId).firstOrNull;
    final selectedLane = selectedBar != null
        ? st.laneById(selectedBar.laneId)
        : null;

    RingRange? spanOf(Iterable<String> laneIds, Color color) {
      final ids = laneIds.toSet();
      final bs = st.bars.where((b) => ids.contains(b.laneId)).toList();
      if (bs.isEmpty) return null;
      return (
        s: bs.map((b) => b.startDay).reduce(math.min),
        e: bs.map((b) => b.endDay).reduce(math.max),
        color: color,
      );
    }

    // 노드와 그 아래 전체의 계획 기간
    Set<String> subtree(String id) => {
      id,
      for (final d in st.tree.descendants(id)) d.id,
    };
    RingRange? areaRange(String area) {
      final root = st.tree.rootNamed(area);
      return root == null
          ? null
          : spanOf(subtree(root.id), areaColorOf(st, area));
    }

    RingRange? nodeRange(String id) =>
        spanOf(subtree(id), nodeDotColor(st, id) ?? c.mute);

    final RingRange? planFill = (selectedBar != null && selectedLane != null)
        ? (
            s: selectedBar.startDay,
            e: selectedBar.endDay,
            color: AppColors.parseHex(selectedLane.colorHex),
          )
        : null;
    RingRange? areaOutline;
    RingRange? laneOutline;
    final hsel = st.selectedHeaderKey;
    if (hsel != null && hsel.startsWith('A:')) {
      areaOutline = areaRange(hsel.substring(2));
    } else if (hsel != null &&
        (hsel.startsWith('L:') || hsel.startsWith('N:'))) {
      // 줄·중간 노드: 바깥은 영역, 안쪽은 그 노드 아래 전체
      final id = hsel.substring(2);
      final area = st.tree.rootOf(id)?.name;
      if (area != null) areaOutline = areaRange(area);
      laneOutline = nodeRange(id);
    } else if (selectedLane != null) {
      areaOutline = areaRange(selectedLane.area);
      laneOutline = spanOf({
        selectedLane.id,
      }, AppColors.parseHex(selectedLane.colorHex));
    }

    // 칸 하나의 영역·줄 테두리(이웃 칸을 보고 변·오목 모서리 결정)
    (RingCell?, RingCell?) ringsFor(DaySpan cell, RingNeighbors nb) => (
      ringCellFor(areaOutline, cell, nb),
      ringCellFor(laneOutline, cell, nb),
    );
    DaySpan d1(int i) => (i, i);
    DaySpan? rowSpan(int r) => (r < 0 || r >= _InfiniteRowModel.rowCount)
        ? null
        : (rowModel.rowStartDay(r), rowModel.rowEndDay(r));

    // 특이사항 열(사유 및 확인필요/사유필요)
    final rowCheck =
        st.checks
            .where((ck) => ck.isOpen && ck.day >= rowStart && ck.day <= rowEnd)
            .toList()
          ..sort(
            (a, b) =>
                (a.status == .needReason ? 0 : 1) -
                (b.status == .needReason ? 0 : 1),
          );
    final rowReasons = st.reasons
        .where((r) => r.startDay <= rowEnd && r.endDay >= rowStart)
        .toList();
    final activeReason = rowReasons.firstOrNull;
    final rowItems = st.dateItemRunsIn(rowStart, rowEnd);
    final hasSpecial =
        rowCheck.isNotEmpty || rowReasons.isNotEmpty || rowItems.isNotEmpty;

    Widget specialCell = Container(
      width: cellSize,
      height: cellSize,
      decoration: BoxDecoration(
        color: activeReason != null ? c.reasonCover : c.bg,
        border: Border(
          right: BorderSide(color: c.line),
          bottom: BorderSide(color: c.line),
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 목업 sxr: 사유 기간 전체가 띠 하나, 글자는 띠 위에서부터 세로로
          // 쌓인다. 줄마다 띠 안 자기 위치만큼 올려서 잘라 보여 준다.
          if (activeReason != null)
            Positioned.fill(
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  minHeight: 0,
                  maxHeight: double.infinity,
                  child: Transform.translate(
                    offset: Offset(
                      0,
                      6 -
                          (rowIdx - rowModel.rowOfDay(activeReason.startDay)) *
                              cellSize,
                    ),
                    child: AllowWrap(
                      child: _StackedChars(
                        clip: false,
                        text: activeReason.text,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          // 기간 템플릿: 템플릿마다 가는 세로 선(목록 순서대로 왼쪽부터, 줄이
          // 바뀌어도 같은 자리라 기간 내내 한 선으로 이어진다)
          for (final (i, t) in st.templates.indexed)
            if (t.startDay <= rowEnd &&
                t.endDay >= rowStart &&
                _tplLineLeft(i) + _tplLineWidth <= cellSize)
              Positioned(
                key: ValueKey('inf_tpl_${t.id}_$rowStart'),
                left: _tplLineLeft(i),
                top: 0,
                bottom: 0,
                width: _tplLineWidth,
                child: IgnorePointer(
                  child: ColoredBox(color: AppColors.parseHex(t.colorHex)),
                ),
              ),
          if (rowCheck.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  margin: const EdgeInsets.all(1.5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: rowCheck.first.status == .needReason
                          ? c.need
                          : c.amber,
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
          // 누르면 그 주 특이사항 목록(확인 필요·사유·날짜 항목, AT-3)
          if (hasSpecial)
            Positioned.fill(
              child: InkWell(
                key: ValueKey('inf_special_$rowStart'),
                onTap: () => _showWeekSpecial(
                  c,
                  rowStart,
                  rowEnd,
                  rowCheck,
                  rowReasons,
                  rowItems,
                ),
              ),
            ),
        ],
      ),
    );

    if (isWeekUnit) {
      final dayIndices = st.infiniteCalExpanded
          ? List.generate(7, (d) => rowStart + d)
          : [rowStart, rowStart + 6];
      final foldedTodayBetween =
          !st.infiniteCalExpanded &&
          st.todayIndex > rowStart &&
          st.todayIndex < rowStart + 6;

      return SizedBox(
        height: cellSize,
        child: Row(
          children: [
            // 연·월은 묶음 칸(라벨은 위 층에서 따로 그린다)
            _buildGroupCell(
              c,
              rowModel,
              rowIdx,
              cellSize * _yearColCells(st.infiniteUnit),
              yearKeyOfDay,
            ),
            _buildGroupCell(c, rowModel, rowIdx, cellSize, monthKeyOfDay),
            Stack(
              // 영역 테두리는 칸 바깥 격자선(1px)까지 그린다
              clipBehavior: Clip.none,
              children: [
                Row(
                  children: [
                    for (final d in dayIndices)
                      _buildDayButtonCell(
                        c: c,
                        st: st,
                        dayIdx: d,
                        planFill: planFill,
                        rings: ringsFor(
                          d1(d),
                          _weekNeighbors(
                            d - rowStart,
                            d,
                            st.infiniteCalExpanded,
                          ),
                        ),
                      ),
                  ],
                ),
                if (foldedTodayBetween)
                  Positioned(
                    left: cellSize - 1.5,
                    top: 4,
                    bottom: 4,
                    width: 3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.pri,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
            specialCell,
          ],
        ),
      );
    }

    if (st.infiniteUnit == .day) {
      return SizedBox(
        height: cellSize,
        child: Row(
          children: [
            _buildGroupCell(
              c,
              rowModel,
              rowIdx,
              cellSize * _yearColCells(st.infiniteUnit),
              yearKeyOfDay,
            ),
            _buildGroupCell(c, rowModel, rowIdx, cellSize, monthKeyOfDay),
            _buildDayButtonCell(
              c: c,
              st: st,
              dayIdx: rowStart,
              planFill: planFill,
              rings: ringsFor(d1(rowStart), {
                RingSide.t: d1(rowStart - 1),
                RingSide.b: d1(rowStart + 1),
              }),
            ),
            _buildCalMetaCell(
              c,
              width: cellSize,
              text: StudyDateUtils.weekdayOf(rowStart),
              muted: true,
              color: dayTextColor(c, st, rowStart),
            ),
            specialCell,
          ],
        ),
      );
    }

    if (st.infiniteUnit == .month) {
      final hasToday = st.todayIndex >= rowStart && st.todayIndex <= rowEnd;
      return SizedBox(
        height: cellSize,
        child: Row(
          children: [
            _buildGroupCell(
              c,
              rowModel,
              rowIdx,
              cellSize * _yearColCells(st.infiniteUnit),
              yearKeyOfDay,
            ),
            _ringed(
              ringsFor(
                (rowStart, rowEnd),
                {
                  RingSide.t: rowSpan(rowIdx - 1),
                  RingSide.b: rowSpan(rowIdx + 1),
                },
              ),
              Container(
                width: cellSize * 2,
                height: cellSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color:
                      (planFill != null &&
                          rowStart <= planFill.e &&
                          rowEnd >= planFill.s)
                      ? planFill.color.withValues(alpha: 0.25)
                      : c.bg,
                  border: Border(
                    right: BorderSide(color: c.line),
                    bottom: BorderSide(color: c.line),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: hasToday
                      ? BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: c.pri, width: 1.5),
                        )
                      : null,
                  // 머리에 '월'이 있으므로 숫자만(issues_1208b AW)
                  child: Text(
                    '${dObj.month}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: hasToday ? FontWeight.w700 : FontWeight.w400,
                      color: c.ink,
                    ),
                  ),
                ),
              ),
            ),
            specialCell,
          ],
        ),
      );
    }

    // 연 단위
    final hasToday = st.todayIndex >= rowStart && st.todayIndex <= rowEnd;
    return SizedBox(
      height: cellSize,
      child: Row(
        children: [
          _ringed(
            ringsFor(
              (rowStart, rowEnd),
              {
                RingSide.t: rowSpan(rowIdx - 1),
                RingSide.b: rowSpan(rowIdx + 1),
              },
            ),
            Container(
              width: cellSize * _yearColCells(st.infiniteUnit),
              height: cellSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.bg,
                border: Border(
                  right: BorderSide(color: c.line),
                  bottom: BorderSide(color: c.line),
                ),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2,
                ),
                decoration: hasToday
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: c.pri, width: 1.5),
                      )
                    : null,
                // 머리에 '연'이 있으므로 숫자만(issues_1208b AW)
                child: Text(
                  '${dObj.year}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: hasToday ? FontWeight.w700 : FontWeight.w500,
                    color: c.ink,
                  ),
                ),
              ),
            ),
          ),
          specialCell,
        ],
      ),
    );
  }

  /// 특이사항 열 안 기간 템플릿 세로 선: 폭과 [i]번째 선의 왼쪽 자리
  static const _tplLineWidth = 2.0;
  static double _tplLineLeft(int i) => 2.0 + i * (_tplLineWidth + 2);

  /// 연·월 묶음 칸 한 줄분: 글자 없이 오른쪽 선, 아래 선은 묶음이 끝나는
  /// 줄에만(묶음 안 줄 사이에는 격자선을 긋지 않는다, issues_1208b AI).
  Widget _buildGroupCell(
    AppColors c,
    _InfiniteRowModel m,
    int row,
    double width,
    int Function(int day) keyOfDay,
  ) {
    final closes =
        keyOfDay(m.rowStartDay(row)) != keyOfDay(m.rowStartDay(row + 1));
    return Container(
      width: width,
      height: cellSize,
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(
          right: BorderSide(color: c.line),
          bottom: closes ? BorderSide(color: c.line) : BorderSide.none,
        ),
      ),
    );
  }

  /// 연 라벨: 네 자리 연도를 한 글자씩 세로로
  static const _yearLabelStyle = TextStyle(
    fontSize: 12,
    height: 1.15,
    fontWeight: FontWeight.w500,
  );

  /// 월 라벨: 한 줄(주 단위는 숫자만, 일 단위는 'N월')
  static const _monthLabelStyle = TextStyle(
    fontSize: 11,
    height: 1.15,
    fontWeight: FontWeight.w600,
  );

  /// 라벨 위아래 여백
  static const _labelPad = 6.0;

  /// 왼쪽 달력 연·월 라벨 층(issues_1208b AI, 뼈대 설계 (최신) 456행). 묶음
  /// 칸마다 라벨 하나를 두고, 라벨은 묶음 안에서 화면 위에 붙어 따라가다가
  /// 묶음 끝에서 밀려 올라간다. 연 단위는 한 줄이 한 해라 묶음이 없다.
  Widget _buildCalLabels(
    BuildContext context,
    AppColors c,
    AppState st,
    _InfiniteRowModel m,
    double viewHeight,
  ) {
    final unit = st.infiniteUnit;
    if (unit == .year) return const SizedBox.shrink();
    // (열 왼쪽 끝, 폭, 열쇠, 연인가)
    final columns = <(double, double, int Function(int), bool)>[
      (0, cellSize * _yearColCells(unit), yearKeyOfDay, true),
      if (unit != .month) (cellSize, cellSize, monthKeyOfDay, false),
    ];
    final scaler = MediaQuery.textScalerOf(context);
    double lineHeight(TextStyle style) {
      final tp = TextPainter(
        text: TextSpan(text: '0', style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final h = tp.height;
      tp.dispose();
      return h;
    }

    final yearLine = lineHeight(_yearLabelStyle);
    final monthLine = lineHeight(_monthLabelStyle);
    return AnimatedBuilder(
      animation: _vCalCtrl,
      builder: (context, _) {
        final offset = _vCalCtrl.hasClients
            ? _vCalCtrl.offset
            : _vCalCtrl.initialScrollOffset;
        const lo = 0, hi = _InfiniteRowModel.rowCount - 1;
        final from = (offset / cellSize).floor().clamp(lo, hi);
        final to = ((offset + viewHeight) / cellSize).ceil().clamp(from, hi);
        final labels = <Widget>[];
        for (final (left, width, keyOfDay, isYear) in columns) {
          int keyOf(int r) => keyOfDay(m.rowStartDay(r));
          for (final g in labelGroups(
            keyOf,
            from: from,
            to: to,
            lo: lo,
            hi: hi,
          )) {
            // 머리에 '연'·'월'이 있으므로 숫자만(issues_1208b AW)
            final text = '${isYear ? g.key : monthOfKey(g.key)}';
            final style = (isYear ? _yearLabelStyle : _monthLabelStyle)
                .copyWith(color: isYear ? c.mute : c.ink);
            final labelH = isYear
                ? yearLine * text.characters.length
                : monthLine;
            final groupTop = g.start * cellSize;
            final groupH = g.count * cellSize;
            final top = stickyLabelTop(
              groupTop: groupTop,
              groupHeight: groupH,
              viewTop: offset,
              labelHeight: labelH,
              pad: _labelPad,
            );
            labels.add(
              Positioned(
                left: left,
                width: width,
                top: groupTop - offset,
                height: groupH,
                child: ClipRect(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        key: ValueKey(
                          isYear ? 'inf_ylab_${g.key}' : 'inf_mlab_${g.key}',
                        ),
                        left: 0,
                        right: 0,
                        top: top,
                        height: labelH,
                        child: isYear
                            ? Column(
                                children: [
                                  for (final ch in text.characters)
                                    Text(ch, maxLines: 1, style: style),
                                ],
                              )
                            : Text(
                                text,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.clip,
                                textAlign: TextAlign.center,
                                style: style,
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
        }
        return IgnorePointer(
          child: ClipRect(child: Stack(children: labels)),
        );
      },
    );
  }

  Widget _buildCalMetaCell(
    AppColors c, {
    required double width,
    required String text,
    required bool muted,
    Color? color,
  }) {
    return Container(
      width: width,
      height: cellSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(
          right: BorderSide(color: c.line),
          bottom: BorderSide(color: c.line),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: muted ? FontWeight.w400 : FontWeight.w600,
          color: color ?? (muted ? c.mute : c.ink),
        ),
      ),
    );
  }

  /// 칸 위에 영역·줄 선택 테두리를 그린다.
  Widget _ringed((RingCell?, RingCell?) rings, Widget child) =>
      SelectionRingPaint(area: rings.$1, lane: rings.$2, child: child);

  /// 주 단위 칸의 이웃(목업 cell 함수): 펼침이면 7칸 격자, 접힘이면
  /// 월·일 두 칸만 있어 서로가 좌우 이웃이고 대각선은 없다.
  /// [d]는 행 안 자리(0~6), [i]는 날짜.
  static RingNeighbors _weekNeighbors(int d, int i, bool expanded) {
    DaySpan d1(int x) => (x, x);
    if (expanded) {
      return {
        RingSide.l: d > 0 ? d1(i - 1) : null,
        RingSide.r: d < 6 ? d1(i + 1) : null,
        RingSide.t: d1(i - 7),
        RingSide.b: d1(i + 7),
        RingSide.tl: d > 0 ? d1(i - 8) : null,
        RingSide.tr: d < 6 ? d1(i - 6) : null,
        RingSide.bl: d > 0 ? d1(i + 6) : null,
        RingSide.br: d < 6 ? d1(i + 8) : null,
      };
    }
    return {
      RingSide.l: d == 6 ? d1(i - 6) : null,
      RingSide.r: d == 0 ? d1(i + 6) : null,
      RingSide.t: d1(i - 7),
      RingSide.b: d1(i + 7),
    };
  }

  /// '8일(화)'
  static String _dayLabel(int d) =>
      '${StudyDateUtils.dateFromDayIndex(d).day}일(${StudyDateUtils.weekdayOf(d)})';

  static String _monthDay(int d) {
    final date = StudyDateUtils.dateFromDayIndex(d);
    return '${date.month}월 ${date.day}일';
  }

  /// 특이사항 열 한 주 칸을 눌렀을 때: 그 주의 확인 필요·사유·날짜 항목
  void _showWeekSpecial(
    AppColors c,
    int from,
    int to,
    List<PlanCheckItem> checks,
    List<ReasonPeriod> reasons,
    List<({DateItem item, int first, int last})> items,
  ) {
    Widget dot(Color col) => Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: col, shape: BoxShape.circle),
    );
    Widget line(Key key, Widget lead, String text, {VoidCallback? onTap}) =>
        InkWell(
          key: key,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                lead,
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (onTap != null)
                  Icon(LucideIcons.chevronRight, size: 16, color: c.mute),
              ],
            ),
          ),
        );
    String span(int a, int b) =>
        a == b ? _dayLabel(a) : '${_dayLabel(a)}~${_dayLabel(b)}';
    showActionSheet<void>(
      context,
      builder: (ctx) => ActionSheet(
        title: '${_monthDay(from)} ~ ${_monthDay(to)}',
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('닫기', maxLines: 1),
          ),
        ],
        children: [
          for (final ck in checks)
            line(
              ValueKey('week_check_${ck.id}'),
              dot(ck.status == .needReason ? c.need : c.amber),
              '${_dayLabel(ck.day)} ${ck.title}',
              onTap: () {
                Navigator.of(ctx).pop();
                widget.onTapCheck(ck);
              },
            ),
          for (final r in reasons)
            Padding(
              key: ValueKey('week_reason_${r.id}'),
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: dot(c.reason),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '사유 ${span(r.startDay, r.endDay)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        // 사용자가 쓴 사유(여러 줄 허용)
                        AllowWrap(
                          child: Text(
                            r.text,
                            style: TextStyle(fontSize: 12.5, color: c.mute),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          for (final x in items)
            line(
              ValueKey('week_item_${x.item.id}_${x.first}'),
              dot(AppColors.parseHex(x.item.colorHex)),
              '${span(x.first, x.last)} ${x.item.name}',
            ),
        ],
      ),
    );
  }

  Widget _buildDayButtonCell({
    required AppColors c,
    required AppState st,
    required int dayIdx,
    required RingRange? planFill,
    required (RingCell?, RingCell?) rings,
  }) {
    final d = StudyDateUtils.dateFromDayIndex(dayIdx).day;
    final isToday = dayIdx == st.todayIndex;
    final isSelected = dayIdx == st.selectedDayIndex;
    final inFill =
        planFill != null && dayIdx >= planFill.s && dayIdx <= planFill.e;
    final marks = st.marksOn(dayIdx);
    final items = dateItemColorsOn(st, dayIdx);
    return _ringed(
      rings,
      CalendarMarkTooltip(
        marks: st.markTipsOn(dayIdx),
        child: InkWell(
          key: ValueKey('inf_day_$dayIdx'),
          onTap: () => widget.onTapDay(dayIdx),
          child: Container(
            width: cellSize,
            height: cellSize,
            // 고른 날(issues_1208b AZ-1): 칸 바탕 프라임 + 흰 글자(SelectionStyle).
            // 오늘 원·표시 점은 프라임 바탕 위에서도 보이게 같은 흰색으로.
            decoration: BoxDecoration(
              color:
                  SelectionStyle.background(c, isSelected) ??
                  (inFill
                      ? planFill.color.withValues(alpha: 0.28)
                      : st.hasReasonOn(dayIdx)
                      ? c.reasonCover
                      : c.bg),
              border: Border(
                right: BorderSide(color: c.line),
                bottom: BorderSide(color: c.line),
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (isToday)
                  Container(
                    key: ValueKey('inf_today_ring_$dayIdx'),
                    width: 21,
                    height: 21,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: SelectionStyle.foreground(c, isSelected, c.pri),
                        width: 1.5,
                      ),
                    ),
                  ),
                Text(
                  '$d',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                    color: SelectionStyle.foreground(
                      c,
                      isSelected,
                      dayTextColor(c, st, dayIdx) ?? c.ink,
                    ),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (marks.isNotEmpty)
                  Positioned(
                    bottom: 2,
                    child: CalendarMarkDot(
                      key: ValueKey('inf_mark_$dayIdx'),
                      color: SelectionStyle.foreground(c, isSelected, c.pri),
                    ),
                  ),
                if (items.isNotEmpty)
                  DateItemDots.positioned(
                    key: ValueKey('inf_items_$dayIdx'),
                    colors: items,
                    cellSize: cellSize,
                    plusColor: c.mute,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLanesBodyCanvas(
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
    _InfiniteRowModel rowModel,
    _InfiniteGridLayout layout,
    double totalLaneWidth,
  ) {
    final totalHeight = _InfiniteRowModel.rowCount * cellSize;
    final todayY = rowModel.yOffsetForDay(st.todayIndex, cellSize);

    return SizedBox(
      width: totalLaneWidth,
      height: totalHeight,
      child: Stack(
        children: [
          // 1) 배경 30dp 정사각 격자 및 지난 기간 음영
          Positioned.fill(
            child: CustomPaint(
              painter: _InfiniteGridBackgroundPainter(
                rowCount: _InfiniteRowModel.rowCount,
                todayRow: rowModel.rowOfDay(st.todayIndex),
                cellSize: cellSize,
                lineColor: c.line,
                pastTint: c.surf.withValues(alpha: 0.55),
                areaColumns: layout.groups,
              ),
            ),
          ),

          // 2) 각 영역 묶음: 접기 칸(묶음 기간·주차/D-day), 줄 빈 칸 터치,
          //    접은 줄, 계획 다각형 막대
          for (final g in layout.groups) ...[
            for (final col in g.columns)
              if (col.col.kind == .fold || col.col.kind == .foldedArea)
                if (_rowsInWindow(rowModel, col.span) case (
                  final sRow,
                  final eRow,
                ))
                  Positioned(
                    key: ValueKey('inf_span_${col.col.nodeId}'),
                    left: g.x + col.x,
                    top: sRow * cellSize,
                    width: cellSize,
                    height: (eRow - sRow + 1) * cellSize,
                    child: _spanColumn(st, rowModel, col, sRow, eRow),
                  ),

            // 줄 열 터치 & Ctrl+휠(칸 수 1·3·7 한 단계씩)
            for (final col in g.columns)
              if (col.col.kind == .line)
                Positioned(
                  left: g.x + col.x,
                  top: 0,
                  width: col.width,
                  height: totalHeight,
                  child: Listener(
                    onPointerSignal: (ev) {
                      if (ev is PointerScrollEvent &&
                          (HardwareKeyboard.instance.isControlPressed ||
                              HardwareKeyboard.instance.isMetaPressed)) {
                        notifier.stepLaneCells(
                          col.col.nodeId,
                          ev.scrollDelta.dy < 0 ? 1 : -1,
                        );
                      }
                    },
                    // 빈 칸을 누르면 그 줄에 계획 입력(계획을 둘 수 있는 줄만)
                    child: st.laneById(col.col.nodeId) != null
                        ? GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onTapUp: (details) {
                              final row = (details.localPosition.dy / cellSize)
                                  .floor()
                                  .clamp(0, _InfiniteRowModel.rowCount - 1);
                              widget.onTapEmptyLane(
                                col.col.nodeId,
                                rowModel.rowStartDay(row),
                              );
                            },
                          )
                        : null,
                  ),
                ),

            // 접은 줄·접은 가운데 단계(1칸 너비 세로 글자)
            for (final col in g.columns)
              if (col.col.kind == .foldedLine)
                if (_rowsInWindow(rowModel, col.span) case (
                  final sRow,
                  final eRow,
                ))
                  Positioned(
                    left: g.x + col.x,
                    top: sRow * cellSize,
                    width: cellSize,
                    height: (eRow - sRow + 1) * cellSize,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: col.color.withValues(alpha: 0.14),
                        border: Border.all(
                          color: col.color.withValues(alpha: 0.6),
                        ),
                      ),
                      // 목업 stack(): 이름을 한 글자씩 세로로 쌓고, 칸 높이를
                      // 넘는 글자는 잘라 숨긴다(줄바꿈 허용 구역).
                      child: AllowWrap(
                        child: _StackedChars(
                          text: col.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: col.color,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ),
                  ),

            // 계획 막대들(줄보다 깊은 노드의 계획은 그 줄에 모인다)
            for (final bar in st.bars)
              if (g.columnOf(bar.laneId) case final col? when col.col.drawsBars)
                _buildPlanPolygonBar(
                  c: c,
                  st: st,
                  rowModel: rowModel,
                  groupX: g.x,
                  laneLocalX: col.barsX(cellSize),
                  cellsInTrack: col.cells,
                  trackIndex: layout.trackPos[bar.id] ?? 0,
                  columnLabel: col.label,
                  bar: bar,
                ),
          ],

          // 3) 연한 오늘 가로선 (막대와 주차 숫자 위로 비쳐 지나감)
          Positioned(
            left: 0,
            right: 0,
            top: todayY,
            child: IgnorePointer(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(height: 2, color: c.ink.withValues(alpha: 0.28)),
                  Positioned(
                    right: 6,
                    top: -9,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: c.ink.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        '오늘',
                        style: TextStyle(fontSize: 10, color: c.bg),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 접기 칸 본문: 그 노드 아래 계획 기간을 노드 색으로 칠하고, 주 단위는
  /// 주차, 일 단위는 D-day를 줄마다(예전 영역 열과 같음)
  Widget _spanColumn(
    AppState st,
    _InfiniteRowModel rowModel,
    _ColumnSlot col,
    int sRow,
    int eRow,
  ) {
    final span = col.span!;
    final node = st.tree.nodeOf(col.col.nodeId);
    final selected =
        node != null && st.selectedHeaderKey == InfiniteHeader.foldKey(node);
    return Container(
      decoration: BoxDecoration(
        color: col.color.withValues(alpha: 0.14),
        border: Border.all(
          color: col.color.withValues(alpha: 0.65),
          width: selected ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          for (int r = sRow; r <= eRow; r++)
            Expanded(
              child: Center(
                child: Text(
                  switch (st.infiniteUnit) {
                    .week => '${r - rowModel.rowOfDay(span.s) + 1}',
                    .day =>
                      span.e == rowModel.rowStartDay(r)
                          ? 'D-day'
                          : 'D-${span.e - rowModel.rowStartDay(r)}',
                    _ => '',
                  },
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: st.infiniteUnit == .day ? 8.5 : 11.5,
                    fontWeight: FontWeight.w600,
                    color: col.color,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlanPolygonBar({
    required AppColors c,
    required AppState st,
    required _InfiniteRowModel rowModel,
    required double groupX,
    required double laneLocalX,
    required int cellsInTrack,
    required int trackIndex,
    required String columnLabel,
    required PlanBar bar,
  }) {
    final lane = st.laneById(bar.laneId);
    if (lane == null) return const SizedBox.shrink();
    // 만료된 노드의 계획은 만료 뒤 날을 그리지 않는다(issues_1208 N-2). 누르면
    // 원래 계획을 넘긴다.
    final tapped = bar;
    final last = st.lastShownDayOf(bar.laneId);
    if (last != null) {
      if (last < bar.startDay) return const SizedBox.shrink();
      if (last < bar.endDay) bar = bar.copyWith(endDay: last);
    }
    final trackWidth = cellsInTrack * cellSize;

    final startRow = rowModel.rowOfDay(bar.startDay);
    final endRow = rowModel.rowOfDay(bar.endDay);
    if (endRow < 0 || startRow >= _InfiniteRowModel.rowCount) {
      return const SizedBox.shrink();
    }
    final clampedStartRow = startRow.clamp(0, _InfiniteRowModel.rowCount - 1);
    final clampedEndRow = endRow.clamp(
      clampedStartRow,
      _InfiniteRowModel.rowCount - 1,
    );
    final rowsCount = clampedEndRow - clampedStartRow + 1;

    final isSelected = st.selectedBarId == bar.id;
    final laneColor = AppColors.parseHex(lane.colorHex);
    final progress = st.progressOf(bar);

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 260),
      curve: const Cubic(0.2, 0.0, 0.0, 1.0),
      left: groupX + laneLocalX + trackIndex * trackWidth,
      top: clampedStartRow * cellSize,
      width: trackWidth,
      height: rowsCount * cellSize,
      child: GestureDetector(
        onTap: () => widget.onTapBar(tapped),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _PlanBarPolygonPainter(
                  bar: bar,
                  rowModel: rowModel,
                  cellsInTrack: cellsInTrack,
                  clippedStart: startRow < 0,
                  clippedEnd: endRow >= _InfiniteRowModel.rowCount,
                  precision: st.barPrecision,
                  cellSize: cellSize,
                  fillColor: Color.alphaBlend(
                    laneColor.withValues(alpha: 0.22),
                    c.bg,
                  ),
                  strokeColor: laneColor,
                  selected: isSelected,
                  isDashedNew: bar.isNew,
                ),
              ),
            ),
            // 1칸 폭 열: 머리에는 색 점뿐이라 열 이름을 막대 안에 한 글자씩
            // 세로로 쌓는다(막대 높이를 넘으면 잘라 숨김, 줄바꿈 허용 구역).
            if (cellsInTrack == 1)
              Positioned(
                key: ValueKey('inf_bar_stacked_${bar.id}'),
                left: 0,
                right: 0,
                top: (rowsCount > 1 ? cellSize : 0) + 3,
                bottom: 3,
                child: IgnorePointer(
                  child: AllowWrap(
                    child: _StackedChars(
                      text: columnLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                        height: 1.15,
                      ),
                    ),
                  ),
                ),
              )
            else
              Positioned(
                left: 5,
                right: 5,
                top: (rowsCount > 1 ? cellSize : 0) + 3,
                child: IgnorePointer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bar.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                      if (rowsCount >= 3 && bar.total > 0) ...[
                        const SizedBox(height: 3),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            minHeight: 3,
                            value: progress,
                            backgroundColor: c.ink.withValues(alpha: 0.1),
                            color: laneColor,
                          ),
                        ),
                      ],
                      if (rowsCount >= 3) ...[
                        const SizedBox(height: 2),
                        Text(
                          bar.total > 0
                              ? '${st.doneOf(bar)}/${bar.total}${bar.unit}'
                              : bar.kind,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10, color: c.mute),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 칸 안 아이콘 + 오른쪽 위 작은 개수(배경 없이 아이콘과 같은 색). 칸을 넘으면 잘림.
class _IconWithCount extends StatelessWidget {
  const _IconWithCount({
    required this.icon,
    required this.count,
    required this.color,
  });

  final IconData icon;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: _InfiniteCalendarViewState.cellSize,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Center(child: Icon(icon, size: 14, color: color)),
          if (count > 0)
            Positioned(
              key: const ValueKey('special_count'),
              top: 1,
              right: 1,
              child: Text(
                badgeText(count),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 9,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeaderGridButton extends StatelessWidget {
  const _HeaderGridButton({
    super.key,
    required this.width,
    this.enabled = true,
    this.bottom = true,
    this.tooltip,
    required this.onTap,
    required this.child,
  });

  final double width;
  final bool enabled;

  /// 아래 격자선을 그리는가(머리 맨 아래까지 병합된 칸은 그리지 않는다)
  final bool bottom;
  final String? tooltip;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final box = InkWell(
      onTap: enabled ? onTap : null,
      child: Container(
        width: width,
        height: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.surf,
          border: Border(
            right: BorderSide(color: c.line),
            bottom: bottom ? BorderSide(color: c.line) : BorderSide.none,
          ),
        ),
        child: child,
      ),
    );
    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(message: tooltip!, child: box);
    }
    return box;
  }
}

/// ∞ 보기 행 나눔. 날짜 ↔ 행은 범위 없는 산술(절대 행: 날짜 0을 품는 행이 0,
/// 위로는 음수)이고, 화면이 쓰는 것은 그중 [first]부터 [rowCount]행의 창이다.
/// 창 안 행 번호(0 ~ rowCount-1)로 묻고 답한다. 창 밖 행 번호도 계산은 된다
/// (이웃 행·라벨용). 스크롤이 창 끝에 가까워지면 화면이 창을 옮긴다.
/// 날짜 구간 [span]이 창 안에서 차지하는 행 범위. 창 밖이면 null.
(int, int)? _rowsInWindow(_InfiniteRowModel m, ({int s, int e})? span) {
  if (span == null) return null;
  final s = m.rowOfDay(span.s);
  final e = m.rowOfDay(span.e);
  if (e < 0 || s >= _InfiniteRowModel.rowCount) return null;
  return (math.max(0, s), math.min(_InfiniteRowModel.rowCount - 1, e));
}

class _InfiniteRowModel {
  const _InfiniteRowModel(
    this.unit, {
    required this.weekStart,
    required this.first,
  });

  final PlannerUnit unit;

  /// 주 단위 행의 시작 요일(0=월 … 6=일)
  final int weekStart;

  /// 창 첫 행의 절대 행 번호
  final int first;

  /// 창의 행 수. 스크롤이 창 끝 [recenterMargin]행 안으로 들어가면 창을 옮긴다.
  static const rowCount = 4000;
  static const recenterMargin = 600;

  /// 창 안 행 [r]의 첫날·끝날
  int rowStartDay(int r) => absRowStart(first + r);
  int rowEndDay(int r) => absRowStart(first + r + 1) - 1;

  /// 주 단위 행 안에서 [day]의 자리(0~6)
  int posInWeek(int day) => (((day - weekStart) % 7) + 7) % 7;

  /// [dayIndex]를 품는 창 안 행 번호(창 밖이면 음수나 rowCount 이상)
  int rowOfDay(int dayIndex) => absRowOfDay(dayIndex) - first;

  double yOffsetForDay(int dayIndex, double cellSize) {
    final r = rowOfDay(dayIndex);
    final s = rowStartDay(r);
    final len = math.max(1, rowEndDay(r) - s + 1);
    final frac = unit == .day ? 0.5 : ((dayIndex - s + 0.5) / len);
    return r * cellSize + frac * cellSize;
  }

  /// [dayIndex] 날의 행 안 위치(0~1): 행 첫날 0, 행 끝날의 다음 날 1
  double fractionInRow(int dayIndex, {required bool atEnd}) {
    final r = rowOfDay(dayIndex);
    final s = rowStartDay(r);
    final len = rowEndDay(r) - s + 1;
    return ((dayIndex - s) + (atEnd ? 1 : 0)) / len;
  }

  /// 기준일(날짜 0)의 연·월
  static DateTime get _epoch => StudyDateUtils.dateFromDayIndex(0);

  static int _monthOrdinal(DateTime d) => d.year * 12 + (d.month - 1);

  int absRowOfDay(int day) {
    switch (unit) {
      case .day:
        return day;
      case .week:
        final base = StudyDateUtils.weekStartOf(0, weekStart);
        return ((day - base) / 7).floor();
      case .month:
        return _monthOrdinal(StudyDateUtils.dateFromDayIndex(day)) -
            _monthOrdinal(_epoch);
      case .year:
        return StudyDateUtils.dateFromDayIndex(day).year - _epoch.year;
    }
  }

  int absRowStart(int r) {
    switch (unit) {
      case .day:
        return r;
      case .week:
        return StudyDateUtils.weekStartOf(0, weekStart) + 7 * r;
      case .month:
        final m = _monthOrdinal(_epoch) + r;
        return StudyDateUtils.dayIndexFromDate(
          DateTime.utc(m ~/ 12, m % 12 + 1, 1),
        );
      case .year:
        return StudyDateUtils.dayIndexFromDate(
          DateTime.utc(_epoch.year + r, 1, 1),
        );
    }
  }

  /// [day]가 창 가운데쯤 오는 창
  static _InfiniteRowModel around(PlannerUnit unit, int weekStart, int day) {
    final ws = unit == .week ? weekStart : 0;
    final probe = _InfiniteRowModel(unit, weekStart: ws, first: 0);
    return _InfiniteRowModel(
      unit,
      weekStart: ws,
      first: probe.absRowOfDay(day) - rowCount ~/ 2,
    );
  }

  _InfiniteRowModel shifted(int newFirst) =>
      _InfiniteRowModel(unit, weekStart: weekStart, first: newFirst);

  @override
  bool operator ==(Object other) =>
      other is _InfiniteRowModel &&
      other.unit == unit &&
      other.weekStart == weekStart &&
      other.first == first;

  @override
  int get hashCode => Object.hash(unit, weekStart, first);
}

/// 본문 열 하나(머리줄 모델의 열 + 화면 자리)
class _ColumnSlot {
  const _ColumnSlot({
    required this.col,
    required this.x,
    required this.width,
    required this.cells,
    required this.label,
    required this.color,
    this.span,
  });

  final HeaderCol col;
  final double x;
  final double width;

  /// 트랙 하나의 칸 수(접기 칸은 1)
  final int cells;

  /// 계획 막대가 시작하는 자리(열 안). 접기 칸은 기간 1칸 다음부터.
  double barsX(double cellSize) => x + (col.kind == .fold ? cellSize : 0);
  final String label;
  final Color color;

  /// 이 열에 그려지는 계획들의 기간(없으면 null)
  final ({int s, int e})? span;
}

class _AreaGroupLayout {
  const _AreaGroupLayout({
    required this.header,
    required this.x,
    required this.width,
    required this.columns,
    required this.color,
    this.span,
  });

  final AreaHeader header;
  final Color color;
  final double x;
  final double width;
  final List<_ColumnSlot> columns;
  final ({int s, int e})? span;

  String get areaName => header.root.name;

  /// 노드 [nodeId]의 계획이 그려지는 열(없으면 null)
  _ColumnSlot? columnOf(String nodeId) {
    final i = header.colOfNode[nodeId];
    return i == null ? null : columns[i];
  }
}

class _HeaderBoxSpec {
  const _HeaderBoxSpec({
    required this.key,
    required this.x,
    required this.width,
    required this.row,
    required this.rowSpan,
    required this.title,
    this.isArea = false,
    this.isLeaf = false,
    this.foldOf,
    this.folded = false,
    this.selectable = false,
    this.areaDotColor,
    this.leafColor,
    this.laneId,
  });

  final String key;
  final double x;
  final double width;
  final int row;
  final int rowSpan;
  final String title;
  final bool isArea;
  final bool isLeaf;

  /// 접기 버튼이면 그 노드를 접는 키
  final String? foldOf;

  /// 접기 버튼의 노드가 지금 접혀 있는지
  final bool folded;
  final bool selectable;
  final Color? areaDotColor;
  final Color? leafColor;

  /// 칸 수(1·3·7)를 바꾸는 열의 id(줄)
  final String? laneId;
}

class _InfiniteGridLayout {
  const _InfiniteGridLayout({
    required this.header,
    required this.groups,
    required this.totalWidth,
    required this.trackPos,
  });

  final InfiniteHeader header;
  final List<_AreaGroupLayout> groups;
  final double totalWidth;

  /// 계획 id → 그 열 안 트랙 번호
  final Map<String, int> trackPos;

  int get rows => header.rows;

  static _InfiniteGridLayout compute({
    required AppState st,
    required _InfiniteRowModel rowModel,
    required int anchorDay,
    required int topRow,
    required int bottomRow,
    required double cellSize,
  }) {
    // 영역 순서: 기준점 날의 우선순위
    final roots = [...st.tree.allKidsOf(null)]
      ..sort(
        (a, b) => st
            .areaRankAt(anchorDay, a.name)
            .compareTo(st.areaRankAt(anchorDay, b.name)),
      );
    // 보이는 첫 날 전에 만료됐거나 숨긴 노드는 머리줄에서 뺀다(issues_1208 N-2)
    final firstDay = rowModel.rowStartDay(math.max(0, topRow));
    final header = InfiniteHeader.build(
      st.tree,
      roots,
      st.collapsedColumns,
      gone: (n) => !st.shownOn(n.id, firstDay),
    );

    final sortedBars = [
      for (final b in st.bars)
        if (st.shownOn(b.laneId, b.startDay)) b,
    ]..sort((a, b) => a.startDay.compareTo(b.startDay));
    final trackPos = <String, int>{};
    final groups = <_AreaGroupLayout>[];
    double curX = 0;

    for (final area in header.areas) {
      // 열마다 계획을 겹치지 않는 트랙에 나눈다
      final barsOf = <int, List<PlanBar>>{};
      for (final b in sortedBars) {
        final i = area.colOfNode[b.laneId];
        if (i != null) barsOf.putIfAbsent(i, () => []).add(b);
      }
      final tracksOf = <int, int>{};
      for (final MapEntry(key: i, value: bs) in barsOf.entries) {
        final ends = <int>[];
        for (final b in bs) {
          var k = ends.indexWhere((end) => end < b.startDay);
          if (k < 0) {
            k = ends.length;
            ends.add(b.endDay);
          } else {
            ends[k] = b.endDay;
          }
          trackPos[b.id] = k;
        }
        tracksOf[i] = ends.length;
      }

      ({int s, int e})? spanOf(Iterable<PlanBar> bs) => bs.isEmpty
          ? null
          : (
              s: bs.map((b) => b.startDay).reduce(math.min),
              e: bs.map((b) => b.endDay).reduce(math.max),
            );
      final areaSpan = spanOf(barsOf.values.expand((x) => x));
      // 기간이 화면 근처에 없는 영역은 숨긴다(계획이 없으면 늘 보임)
      if (areaSpan != null) {
        final sRow = rowModel.rowOfDay(areaSpan.s);
        final eRow = rowModel.rowOfDay(areaSpan.e);
        if (eRow < topRow - 4 || sRow > bottomRow + 4) continue;
      }

      final areaColor = areaColorOf(st, area.root.name);
      final cols = <_ColumnSlot>[];
      double x = 0;
      for (final (i, col) in area.cols.indexed) {
        final tracks = math.max(1, tracksOf[i] ?? 1);
        final cells = col.hasCells ? st.laneCellsOf(col.nodeId) : 1;
        // 접기 칸: 기간 1칸 + (자기 계획이 있으면) 1칸 트랙들
        final w = switch (col.kind) {
          .foldedLine || .foldedArea => cellSize,
          .fold => (1 + (tracksOf[i] ?? 0)) * cellSize,
          .line => tracks * cells * cellSize,
        };
        final node = st.tree.nodeOf(col.nodeId);
        // 주차·D-day 기간 줄은 영역 열 하나뿐(영역 접기 칸 = 영역 전체 기간).
        // 가운데 단계의 접기 칸에는 그리지 않는다: 같은 기간 줄이 단계마다
        // 되풀이되면 영역이 여러 줄로 보인다. 그 밖의 열은 이 열의 계획 기간.
        final span = switch (col.kind) {
          .fold when node?.isRoot ?? false => areaSpan,
          .fold => null,
          _ => spanOf(barsOf[i] ?? const []),
        };
        cols.add(
          _ColumnSlot(
            col: col,
            x: x,
            width: w,
            cells: cells,
            label: node?.headerName ?? '',
            color: node == null || node.isRoot
                ? areaColor
                : (nodeDotColor(st, node.id) ?? areaColor),
            span: span,
          ),
        );
        x += w;
      }
      groups.add(
        _AreaGroupLayout(
          header: area,
          x: curX,
          width: x,
          columns: cols,
          color: areaColor,
          span: areaSpan,
        ),
      );
      curX += x;
    }
    return _InfiniteGridLayout(
      header: header,
      groups: groups,
      totalWidth: curX,
      trackPos: trackPos,
    );
  }

  /// [j]번 열이 [fold]번 접기 칸 노드의 아래(자기 포함)인지
  List<_HeaderBoxSpec> buildHeaderBoxes(AppState st, double cellSize) {
    final out = <_HeaderBoxSpec>[];
    for (final g in groups) {
      for (final b in g.header.boxes) {
        final first = g.columns[b.firstCol];
        final last = g.columns[b.lastCol];
        final x = g.x + first.x;
        final width = last.x + last.width - first.x;
        final node = st.tree.nodeOf(b.nodeId);
        switch (b.kind) {
          case .area:
            out.add(
              _HeaderBoxSpec(
                key: 'A:${b.title}',
                x: x,
                width: width,
                row: b.row,
                rowSpan: b.rowSpan,
                title: b.title,
                isArea: true,
                selectable: true,
                areaDotColor: g.color,
              ),
            );
          case .mid:
            out.add(
              _HeaderBoxSpec(
                key: node == null
                    ? 'N:${b.nodeId}'
                    : InfiniteHeader.foldKey(node),
                x: x,
                width: width,
                row: b.row,
                rowSpan: b.rowSpan,
                title: b.title,
                selectable: true,
              ),
            );
          case .fold:
            final key = node == null
                ? 'N:${b.nodeId}'
                : InfiniteHeader.foldKey(node);
            out.add(
              _HeaderBoxSpec(
                key: 'F:${b.nodeId}',
                x: x,
                width: width,
                row: b.row,
                rowSpan: b.rowSpan,
                title: '',
                foldOf: key,
                folded: st.collapsedColumns[key] == true,
              ),
            );
          case .line:
            out.add(
              _HeaderBoxSpec(
                key: InfiniteHeader.lineKey(b.nodeId),
                x: x,
                width: width,
                row: b.row,
                rowSpan: b.rowSpan,
                title: b.title,
                isLeaf: true,
                selectable: true,
                leafColor: first.color,
                laneId: first.col.hasCells ? b.nodeId : null,
              ),
            );
        }
      }
    }
    return out;
  }
}

class _InfiniteGridBackgroundPainter extends CustomPainter {
  const _InfiniteGridBackgroundPainter({
    required this.rowCount,
    required this.todayRow,
    required this.cellSize,
    required this.lineColor,
    required this.pastTint,
    required this.areaColumns,
  });

  final int rowCount;
  final int todayRow;
  final double cellSize;
  final Color lineColor;
  final Color pastTint;
  final List<_AreaGroupLayout> areaColumns;

  @override
  void paint(Canvas canvas, Size size) {
    // 오늘이 창 밖일 수 있어 지난 줄 칠하기는 창 높이로 자른다.
    final pastRows = todayRow.clamp(0, rowCount);
    if (pastRows > 0) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, pastRows * cellSize),
        Paint()..color = pastTint,
      );
    }
    // 4000줄 창 전체가 아니라 보이는 부분의 가로줄만 긋는다.
    final clip = canvas.getLocalClipBounds();
    final firstLine = math.max(1, (clip.top / cellSize).floor());
    final lastLine = math.min(rowCount, (clip.bottom / cellSize).ceil());

    final subGridPaint = Paint()
      ..color = lineColor.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    final majorLinePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1;

    for (double x = cellSize; x <= size.width; x += cellSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), subGridPaint);
    }
    for (int r = firstLine; r <= lastLine; r++) {
      final y = r * cellSize;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), majorLinePaint);
    }

    for (final g in areaColumns) {
      for (final col in g.columns) {
        final edgeX = g.x + col.x + col.width;
        canvas.drawLine(
          Offset(edgeX, 0),
          Offset(edgeX, size.height),
          majorLinePaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _InfiniteGridBackgroundPainter oldDelegate) {
    return oldDelegate.rowCount != rowCount ||
        oldDelegate.todayRow != todayRow ||
        oldDelegate.areaColumns != areaColumns;
  }
}

/// ver.1.0.1 다각형 막대 페인터:
/// - 시작 주 줄은 시작 요일만큼 앞을 비우고, 끝 주 줄은 끝 요일만큼 뒤를 비움
/// - 테두리는 회색 격자선 안쪽 1px (]|[), 선택 시 2px로 격자선을 덮음 (][)
class _PlanBarPolygonPainter extends CustomPainter {
  const _PlanBarPolygonPainter({
    required this.bar,
    required this.rowModel,
    required this.cellsInTrack,
    required this.clippedStart,
    required this.clippedEnd,
    required this.precision,
    required this.cellSize,
    required this.fillColor,
    required this.strokeColor,
    required this.selected,
    required this.isDashedNew,
  });

  final PlanBar bar;
  final _InfiniteRowModel rowModel;
  final int cellsInTrack;

  /// 막대가 창(행 범위) 앞·뒤로 잘렸는지. 잘린 쪽은 행 전체 폭으로 그린다.
  final bool clippedStart;
  final bool clippedEnd;
  final BarPrecision precision;
  final double cellSize;
  final Color fillColor;
  final Color strokeColor;
  final bool selected;
  final bool isDashedNew;

  static const _h3s = [0, 0, 2, 2, 2, 4, 4];
  static const _h6s = [0, 0, 1, 2, 3, 4, 5];

  /// 하루씩 칸이 되는 경우(주 단위 7칸): 요일 하나가 칸 하나
  bool get _dayPerCell => rowModel.unit == .week && cellsInTrack == 7;

  /// [day]의 막대 경계를 행 안 반칸 번호(0‥2×칸 수)로 바꾼다.
  int _halfIdx(int day, bool isEnd) {
    final totalHalves = cellsInTrack * 2;
    final coarse = precision == .three;
    if (_dayPerCell) {
      final w = rowModel.posInWeek(day);
      return isEnd ? 2 * w + 2 : 2 * w;
    }
    if (rowModel.unit == .day || cellsInTrack == 1) {
      return isEnd ? totalHalves : 0;
    }
    // 3칸 주·월은 목업 표(요일·열흘 단위)를 그대로 쓴다.
    if (cellsInTrack == 3 && rowModel.unit == .week) {
      final w = rowModel.posInWeek(day);
      if (isEnd) return coarse ? _h3s[w] + 2 : _h6s[w] + 1;
      return coarse ? _h3s[w] : _h6s[w];
    }
    if (cellsInTrack == 3 && rowModel.unit == .month) {
      final d = StudyDateUtils.dateFromDayIndex(day);
      if (coarse) {
        final t = d.day <= 10 ? 0 : (d.day <= 20 ? 1 : 2);
        return isEnd ? 2 * t + 2 : 2 * t;
      }
      final f = math.min(5, (d.day - 1) ~/ 5);
      return isEnd ? f + 1 : f;
    }
    // 그 밖(연 단위, 월 7칸 등): 행 안 비율을 칸(거칠게) 또는 반칸으로 맞춘다.
    final f = rowModel.fractionInRow(day, atEnd: isEnd);
    final steps = coarse ? cellsInTrack : totalHalves;
    final q = isEnd ? (f * steps - 1e-9).ceil() : (f * steps + 1e-9).floor();
    final clamped = q.clamp(isEnd ? 1 : 0, isEnd ? steps : steps - 1);
    return coarse ? clamped * 2 : clamped;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final u = cellSize / 2.0;
    final sw = rowModel.rowOfDay(bar.startDay);
    final ew = rowModel.rowOfDay(bar.endDay);
    int off = clippedStart ? 0 : _halfIdx(bar.startDay, false);
    int end = clippedEnd ? cellsInTrack * 2 : _halfIdx(bar.endDay, true);
    if (sw == ew && end <= off) end = off + 1;

    final diag = precision == .sixDiagonal && !_dayPerCell;
    (double topX, double botX) edgeFor(int o) {
      if (diag && o.isOdd) {
        return ((o / 2).ceil() * cellSize, (o / 2).floor() * cellSize);
      }
      return (o * u, o * u);
    }

    final a = selected ? 0.0 : 0.75;
    final z = selected ? 0.0 : -0.75;
    final w = size.width;
    final h = size.height;
    final (l0, l1) = edgeFor(off);
    final (r0, r1) = edgeFor(end);

    final path = Path();
    if (sw == ew || h <= cellSize + 0.5) {
      path
        ..moveTo(l0 + a, a)
        ..lineTo(r0 + z, a)
        ..lineTo(r1 + z, cellSize + z)
        ..lineTo(l1 + a, cellSize + z)
        ..close();
    } else {
      path
        ..moveTo(l0 + a, a)
        ..lineTo(w + z, a)
        ..lineTo(w + z, h - cellSize + z)
        ..lineTo(r0 + z, h - cellSize + z)
        ..lineTo(r1 + z, h + z)
        ..lineTo(a, h + z)
        ..lineTo(a, cellSize + a)
        ..lineTo(l1 + a, cellSize + a)
        ..close();
    }

    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 2.0 : 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _PlanBarPolygonPainter oldDelegate) {
    return oldDelegate.bar != bar ||
        oldDelegate.selected != selected ||
        oldDelegate.cellsInTrack != cellsInTrack ||
        oldDelegate.clippedStart != clippedStart ||
        oldDelegate.clippedEnd != clippedEnd ||
        oldDelegate.precision != precision ||
        oldDelegate.rowModel != rowModel;
  }
}

/// 목업 stack(t): 빈칸을 빼고 한 글자씩 세로로 쌓는다. 받은 높이를 넘는
/// 글자는 잘라서 숨긴다(overflow 없이).
class _StackedChars extends StatelessWidget {
  const _StackedChars({
    required this.text,
    required this.style,
    this.clip = true,
  });

  final String text;
  final TextStyle style;

  /// false면 자르지 않고 글자 기둥만(바깥에서 자를 때)
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final ch in text.replaceAll(RegExp(r'\s+'), '').characters)
          Text(ch, maxLines: 1, style: style),
      ],
    );
    if (!clip) return column;
    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.topCenter,
        minHeight: 0,
        maxHeight: double.infinity,
        child: column,
      ),
    );
  }
}
