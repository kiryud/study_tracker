import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../app/router/app_page.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/enum/app_enums.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/utils/study_date_utils.dart';
import '../../../../feature/local/provider/app_state_provider.dart';
import '../../../../models/app_state.dart';
import '../../../../models/domain_models.dart';
import '../../../../models/inbox.dart';
import '../../../widget/common/allow_wrap.dart';
import '../../../widget/common/node_color.dart';
import 'selection_ring.dart';
import '../../../../models/plan_progress.dart';

/// ver.1.0.1 수직 ∞ 보기:
/// - 왼쪽 달력(고정) + 특이사항 열 1칸(고정) + 영역 묶음(영역 열 1칸 + 대상 열 3칸/7칸/4칸)
/// - 달성률 열 제거 (분석에서 확인)
/// - 단위 전환(연 | 월 | 주 | 일) 시 화면 맨 위 날짜 유지
/// - 핀치/Ctrl+휠: 달력 위에서는 단위 전환, 계획 열 위에서는 해당 열 3↔7칸 전환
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

  late final ScrollController _vCalCtrl;
  late final ScrollController _vLaneCtrl;
  late final ScrollController _hHeaderCtrl;
  late final ScrollController _hBodyCtrl;

  bool _syncingV = false;
  bool _syncingH = false;
  late int _topAnchoredDay;

  /// 지난 빌드의 행 나눔(단위·주 시작 요일). 바뀌면 맨 윗날을 다시 맞춘다.
  (InfiniteRowUnit, int)? _lastUnit;
  double _pinchBaseScale = 1.0;
  bool _pinchTriggered = false;

  @override
  void initState() {
    super.initState();
    final st0 = ref.read(appStateProvider);
    _topAnchoredDay = st0.todayIndex;
    final model0 = _InfiniteRowModel.of(st0.infiniteUnit, st0.weekStartDay);
    final initialRow = (model0.rowOfDay(_topAnchoredDay) - 3).clamp(
      0,
      model0.rowCount - 1,
    );
    final initialOffset = initialRow * cellSize;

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

  void _onCalVerticalScroll() {
    if (_syncingV) return;
    _syncingV = true;
    if (_vLaneCtrl.hasClients) {
      _vLaneCtrl.jumpTo(
        _vCalCtrl.offset.clamp(0.0, _vLaneCtrl.position.maxScrollExtent),
      );
    }
    _updateTopDayFromScroll(_vCalCtrl.offset);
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
    _updateTopDayFromScroll(_vLaneCtrl.offset);
    _syncingV = false;
  }

  void _updateTopDayFromScroll(double offset) {
    final st = ref.read(appStateProvider);
    final model = _InfiniteRowModel.of(st.infiniteUnit, st.weekStartDay);
    final row = (offset / cellSize).floor().clamp(0, model.rowCount - 1);
    final nextDay = model.rowStartDay(row);
    if ((model.rowOfDay(_topAnchoredDay) - row).abs() >= 1) {
      setState(() => _topAnchoredDay = nextDay);
    }
  }

  @override
  void dispose() {
    _vCalCtrl.dispose();
    _vLaneCtrl.dispose();
    _hHeaderCtrl.dispose();
    _hBodyCtrl.dispose();
    super.dispose();
  }

  void _confirmResetCollapsedColumns(BuildContext context, AppState st) {
    if (st.collapsedColumns.isEmpty) {
      context.showAppSnackBar('접혀 있는 열이 없어요.');
      return;
    }
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('가로 접힘 초기화'),
        content: const AllowWrap(
          child: Text('접어 둔 영역, 분류, 대상을 모두 펼쳐요. 분류 줄 수와 달력 접기는 그대로예요.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              final notifier = ref.read(appStateProvider.notifier);
              final prev = notifier.resetCollapsedColumnsAndReturnPrevious();
              context.showAppSnackBar(
                '가로 접힘을 초기화했어요.',
                actionLabel: '되돌리기',
                onAction: () => notifier.restoreCollapsedColumns(prev),
              );
            },
            child: const Text('초기화'),
          ),
        ],
      ),
    );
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

    final rowKey = (st.infiniteUnit, st.weekStartDay);
    if (_lastUnit != null && _lastUnit != rowKey) {
      final newModel = _InfiniteRowModel.of(st.infiniteUnit, st.weekStartDay);
      final targetOffset = (newModel.rowOfDay(_topAnchoredDay) * cellSize)
          .clamp(0.0, 999999.0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_vCalCtrl.hasClients) _vCalCtrl.jumpTo(targetOffset);
        if (_vLaneCtrl.hasClients) _vLaneCtrl.jumpTo(targetOffset);
      });
    }
    _lastUnit = rowKey;

    final rowModel = _InfiniteRowModel.of(st.infiniteUnit, st.weekStartDay);
    final headerRows = st.infiniteHeaderLines; // 2 or 3
    final headerHeight = headerRows * cellSize;
    final isWeekUnit = st.infiniteUnit == .week;
    final dayCols = st.infiniteCalExpanded ? 7 : 2;
    // 왼쪽 달력 열 수 + 특이사항 열 1칸
    final calCols = isWeekUnit ? (2 + dayCols + 1) : 5;
    final calWidth = calCols * cellSize;

    // 화면 맨 윗줄 날짜 기준 기간별 우선순위 정렬 및 기간 밖 영역 소멸 계산
    final visibleRowsEstimate = (context.screenHeight / cellSize).ceil();
    final topRow = (rowModel.rowOfDay(
      _topAnchoredDay,
    )).clamp(0, rowModel.rowCount - 1);
    final bottomRow = (topRow + visibleRowsEstimate).clamp(
      0,
      rowModel.rowCount - 1,
    );
    final layout = _InfiniteGridLayout.compute(
      st: st,
      rowModel: rowModel,
      anchorDay: _topAnchoredDay,
      topRow: topRow,
      bottomRow: bottomRow,
      cellSize: cellSize,
    );

    // 사이드 패널: 본문 폭이 expanded 구간이고, 패널을 빼고도
    // 왼쪽 달력 + 대상 열 3개(90×3)가 들어갈 때만.
    const sidePanelW = 300.0;
    final bodyW = context.bodyWidth;
    final showSidePanel =
        WindowSize.ofWidth(bodyW).isExpanded &&
        bodyW - sidePanelW >= calWidth + 90.0 * 3;

    return Row(
      children: [
        Expanded(
          child: GestureDetector(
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
                      final rightViewportW = (constraints.maxWidth - calWidth)
                          .clamp(90.0, 4000.0);
                      final totalLaneWidth = math.max(
                        layout.totalWidth,
                        rightViewportW,
                      );

                      return Column(
                        children: [
                          // 1) 상단 고정 헤더 행 (왼쪽 달력 머리 + 오른쪽 분류 머리)
                          SizedBox(
                            height: headerHeight,
                            child: Row(
                              children: [
                                _buildLeftCalendarHeader(
                                  context,
                                  c,
                                  st,
                                  notifier,
                                  calCols,
                                  calWidth,
                                  headerRows,
                                  isWeekUnit,
                                ),
                                Expanded(
                                  child: SingleChildScrollView(
                                    controller: _hHeaderCtrl,
                                    scrollDirection: Axis.horizontal,
                                    child: SizedBox(
                                      width: totalLaneWidth,
                                      height: headerHeight,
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
                              ],
                            ),
                          ),

                          // 2) 본문 스크롤 영역 (왼쪽 고정 달력·특이사항 열 + 오른쪽 가로·세로 레인)
                          Expanded(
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
                                      } else if (d.scale / _pinchBaseScale <
                                          0.76) {
                                        _pinchTriggered = true;
                                        notifier.stepInfiniteUnit(-1);
                                      }
                                    },
                                    child: SizedBox(
                                      width: calWidth,
                                      child: ListView.builder(
                                        controller: _vCalCtrl,
                                        itemExtent: cellSize,
                                        itemCount: rowModel.rowCount,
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
                                    ),
                                  ),
                                ),

                                // 오른쪽 계획 레인 영역 (핀치/Ctrl+휠 시 해당 계획 열 3↔7칸 전환)
                                Expanded(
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
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  // 우측 상단 분류 줄 수(2줄 ↔ 3줄) 변경 꺾쇠 (첫 줄 높이에 고정)
                  Positioned(
                    right: 12,
                    top: (cellSize - 26) / 2,
                    child: Material(
                      color: c.bg,
                      elevation: 2,
                      shape: CircleBorder(side: BorderSide(color: c.line)),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => notifier.stepInfiniteHeaderLines(
                          headerRows == 3 ? -1 : 1,
                        ),
                        child: SizedBox(
                          width: 26,
                          height: 26,
                          child: Icon(
                            headerRows == 3
                                ? LucideIcons.chevronUp
                                : LucideIcons.chevronDown,
                            size: 15,
                            color: c.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        if (showSidePanel) _buildSideDetailPanel(context, c, st),
      ],
    );
  }

  Widget _buildLeftCalendarHeader(
    BuildContext context,
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
    int calCols,
    double calWidth,
    int headerRows,
    bool isWeekUnit,
  ) {
    final allSeven =
        st.lanes.isNotEmpty &&
        st.lanes.every((l) => st.wideSevenLanes[l.id] == true);

    return Container(
      width: calWidth,
      decoration: BoxDecoration(
        color: c.surf,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Column(
        children: [
          if (headerRows == 3)
            Container(
              height: cellSize,
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(color: c.line),
                  bottom: BorderSide(color: c.line),
                ),
              ),
            ),
          // 윗줄: [모든 계획 칸 3↔7칸 토글] + [연 | 월 | 주 | 일 단위] + 남은 빈칸
          SizedBox(
            height: cellSize,
            child: Row(
              children: [
                _HeaderGridButton(
                  width: cellSize,
                  enabled: isWeekUnit,
                  tooltip: isWeekUnit
                      ? (allSeven ? '모든 계획 칸 3칸으로' : '모든 계획 칸 7칸으로')
                      : '주 단위에서만 사용',
                  onTap: notifier.toggleAllLanesSevenWide,
                  child: Icon(
                    allSeven
                        ? LucideIcons.minimize2
                        : LucideIcons.moveHorizontal,
                    size: 14,
                    color: isWeekUnit ? c.mute : c.line,
                  ),
                ),
                for (final u in InfiniteRowUnit.values)
                  _HeaderGridButton(
                    width: cellSize,
                    selected: st.infiniteUnit == u,
                    onTap: () => notifier.setInfiniteUnit(u),
                    child: Text(
                      u.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: st.infiniteUnit == u
                            ? FontWeight.w700
                            : FontWeight.w400,
                        color: st.infiniteUnit == u ? c.priText : c.mute,
                      ),
                    ),
                  ),
                if (calCols > 5)
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(
                          right: BorderSide(color: c.line),
                          bottom: BorderSide(color: c.line),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // 아랫줄: [달력 접기] [가로 접힘 초기화] [요일/날짜 헤더들] [특이사항 벨 아이콘]
          Expanded(
            child: Row(
              children: [
                _HeaderGridButton(
                  width: cellSize,
                  hasBottomBorder: false,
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
                _HeaderGridButton(
                  width: cellSize,
                  hasBottomBorder: false,
                  tooltip: '가로 접힘 초기화',
                  onTap: () => _confirmResetCollapsedColumns(context, st),
                  child: Icon(LucideIcons.rotateCcw, size: 14, color: c.mute),
                ),
                if (isWeekUnit)
                  for (final (k, wd)
                      in StudyDateUtils.weekdaysFrom(
                        st.weekStartDay,
                      ).indexed.where(
                        (e) => st.infiniteCalExpanded || e.$1 % 6 == 0,
                      ))
                    _HeaderStaticCell(
                      key: ValueKey('inf_wd_$k'),
                      width: cellSize,
                      label: wd,
                    )
                else if (st.infiniteUnit == .day) ...[
                  const _HeaderStaticCell(width: cellSize, label: '일'),
                  const _HeaderStaticCell(width: cellSize, label: '요일'),
                ] else if (st.infiniteUnit == .month)
                  const _HeaderStaticCell(width: cellSize * 2, label: '월')
                else
                  const _HeaderStaticCell(width: cellSize * 2, label: '연'),
                // 특이사항 열 머리 -> 특이사항 목록. 처리할 것 개수를 옆 아이콘과
                // 같은 진한 회색 숫자로 붙인다(0이면 아이콘만).
                _HeaderGridButton(
                  width: cellSize,
                  hasBottomBorder: false,
                  tooltip: '특이사항 목록',
                  onTap: () => context.push(AppPage.specialList.path),
                  child: _IconWithCount(
                    icon: LucideIcons.listChecks,
                    count: st.openChecksSorted.length,
                    color: c.mute,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClassificationHeader(
    AppColors c,
    AppState st,
    AppStateNotifier notifier,
    _InfiniteGridLayout layout,
    int headerRows,
    double totalLaneWidth,
  ) {
    return Container(
      width: totalLaneWidth,
      decoration: BoxDecoration(
        color: c.surf,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Stack(
        children: [
          for (final box in layout.buildHeaderBoxes(headerRows, cellSize))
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
                          onTap: () => notifier.cycleAreaColumnWidth(box.title),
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
                                boxShadow: [
                                  BoxShadow(
                                    color: c.sel.withValues(alpha: 0.6),
                                    spreadRadius: 2.5,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else if (box.leafColor != null && box.width > cellSize)
                        GestureDetector(
                          onTap:
                              (st.selectedHeaderKey == box.key &&
                                  st.infiniteUnit == .week &&
                                  box.laneId != null)
                              ? () => notifier.toggleSingleLaneSevenWide(
                                  box.laneId!,
                                )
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
                                boxShadow:
                                    (st.selectedHeaderKey == box.key &&
                                        st.infiniteUnit == .week)
                                    ? [
                                        BoxShadow(
                                          color: c.sel.withValues(alpha: 0.65),
                                          spreadRadius: 2.5,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      if (box.title.isNotEmpty &&
                          !(box.areaDotColor != null && box.width <= cellSize))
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
                                padding: EdgeInsets.only(left: narrow ? 0 : 3),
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

    RingRange? areaRange(String area) => spanOf(
      st.lanes.where((l) => l.area == area).map((l) => l.id),
      areaColorOf(st, area),
    );
    RingRange? laneRange(LaneTarget l) =>
        spanOf([l.id], AppColors.parseHex(l.colorHex));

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
    } else if (hsel != null && hsel.startsWith('L:')) {
      final l = st.laneById(hsel.substring(2));
      if (l != null) {
        areaOutline = areaRange(l.area);
        laneOutline = laneRange(l);
      }
    } else if (hsel != null && hsel.startsWith('M:')) {
      final parts = hsel.substring(2).split('/');
      final ls = st.lanes
          .where(
            (l) =>
                l.area == parts.first &&
                l.parts.length > 1 &&
                l.parts[1] == parts.last,
          )
          .toList();
      areaOutline = areaRange(parts.first);
      if (ls.isNotEmpty) {
        laneOutline = spanOf(
          ls.map((l) => l.id),
          AppColors.parseHex(ls.first.colorHex),
        );
      }
    } else if (selectedLane != null) {
      areaOutline = areaRange(selectedLane.area);
      laneOutline = laneRange(selectedLane);
    }

    // 칸 하나의 영역·줄 테두리(이웃 칸을 보고 변·오목 모서리 결정)
    (RingCell?, RingCell?) ringsFor(DaySpan cell, RingNeighbors nb) => (
      ringCellFor(areaOutline, cell, nb),
      ringCellFor(laneOutline, cell, nb),
    );
    DaySpan d1(int i) => (i, i);
    DaySpan? rowSpan(int r) => (r < 0 || r >= rowModel.rowCount)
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
    final activeReason = st.reasons
        .where((r) => r.startDay <= rowEnd && r.endDay >= rowStart)
        .firstOrNull;

    Widget specialCell = Container(
      width: cellSize,
      height: cellSize,
      decoration: BoxDecoration(
        color: activeReason != null ? c.reason.withValues(alpha: 0.24) : c.bg,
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
          if (rowCheck.isNotEmpty)
            Positioned.fill(
              child: InkWell(
                onTap: () => widget.onTapCheck(rowCheck.first),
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
        ],
      ),
    );

    if (isWeekUnit) {
      final prevDate = rowIdx > 0
          ? StudyDateUtils.dateFromDayIndex(rowModel.rowStartDay(rowIdx - 1))
          : null;
      final showYear = prevDate == null || prevDate.year != dObj.year;
      final showMonth = prevDate == null || prevDate.month != dObj.month;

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
            _buildCalMetaCell(
              c,
              width: cellSize,
              text: showYear ? '${dObj.year % 100}년' : '',
              muted: true,
            ),
            _buildCalMetaCell(
              c,
              width: cellSize,
              text: showMonth ? '${dObj.month}월' : '',
              muted: false,
            ),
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
      final prevDate = rowIdx > 0
          ? StudyDateUtils.dateFromDayIndex(rowStart - 1)
          : null;
      return SizedBox(
        height: cellSize,
        child: Row(
          children: [
            _buildCalMetaCell(
              c,
              width: cellSize,
              text: (prevDate == null || prevDate.year != dObj.year)
                  ? '${dObj.year % 100}년'
                  : '',
              muted: true,
            ),
            _buildCalMetaCell(
              c,
              width: cellSize,
              text: (prevDate == null || prevDate.month != dObj.month)
                  ? '${dObj.month}월'
                  : '',
              muted: false,
            ),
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
              muted: rowStart % 7 < 5,
              accentWeekend: rowStart % 7 >= 5,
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
            _buildCalMetaCell(
              c,
              width: cellSize * 2,
              text: dObj.month == 1 || rowIdx == 0 ? '${dObj.year}년' : '',
              muted: true,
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
                  child: Text(
                    '${dObj.month}월',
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
              width: cellSize * 4,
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
                child: Text(
                  '${dObj.year}년',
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

  Widget _buildCalMetaCell(
    AppColors c, {
    required double width,
    required String text,
    required bool muted,
    bool accentWeekend = false,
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
          color: accentWeekend ? c.priText : (muted ? c.mute : c.ink),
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
    return _ringed(
      rings,
      InkWell(
        key: ValueKey('inf_day_$dayIdx'),
        onTap: () => widget.onTapDay(dayIdx),
        child: Container(
          width: cellSize,
          height: cellSize,
          decoration: BoxDecoration(
            color: inFill ? planFill.color.withValues(alpha: 0.28) : c.bg,
            border: Border(
              right: BorderSide(color: c.line),
              bottom: BorderSide(color: c.line),
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isSelected)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: c.sel, width: 2),
                    ),
                  ),
                ),
              if (isToday)
                Container(
                  width: 21,
                  height: 21,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: c.pri, width: 1.5),
                  ),
                ),
              Text(
                '$d',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isToday || isSelected
                      ? FontWeight.w700
                      : FontWeight.w400,
                  color: c.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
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
    final totalHeight = rowModel.rowCount * cellSize;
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
                rowCount: rowModel.rowCount,
                todayRow: rowModel.rowOfDay(st.todayIndex),
                cellSize: cellSize,
                lineColor: c.line,
                pastTint: c.surf.withValues(alpha: 0.55),
                areaColumns: layout.groups,
              ),
            ),
          ),

          // 2) 각 영역 묶음: 빈 칸 터치, 영역 열(주차/D-day), 접힌 열, 계획 다각형 막대
          for (final g in layout.groups) ...[
            // 영역 열 1칸 (주차 숫자 / D-day 표시)
            if (g.span != null)
              Positioned(
                left: g.x,
                top: rowModel.rowOfDay(g.span!.s) * cellSize,
                width: cellSize,
                height:
                    (rowModel.rowOfDay(g.span!.e) -
                        rowModel.rowOfDay(g.span!.s) +
                        1) *
                    cellSize,
                child: Container(
                  decoration: BoxDecoration(
                    color: areaColorOf(st, g.areaName).withValues(alpha: 0.14),
                    border: Border.all(
                      color: areaColorOf(
                        st,
                        g.areaName,
                      ).withValues(alpha: 0.65),
                      width: st.selectedHeaderKey == 'A:${g.areaName}' ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      for (
                        int r = rowModel.rowOfDay(g.span!.s);
                        r <= rowModel.rowOfDay(g.span!.e);
                        r++
                      )
                        Expanded(
                          child: Center(
                            child: Text(
                              st.infiniteUnit == .week
                                  ? '${r - rowModel.rowOfDay(g.span!.s) + 1}'
                                  : (st.infiniteUnit == .day
                                        ? (g.span!.e - r == 0
                                              ? 'D-day'
                                              : 'D-${g.span!.e - r}')
                                        : ''),
                              style: TextStyle(
                                fontSize: st.infiniteUnit == .day ? 8.5 : 11.5,
                                fontWeight: FontWeight.w600,
                                color: areaColorOf(st, g.areaName),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

            // 펼쳐진 계획 열 터치 & 핀치/Ctrl+휠(3↔7칸 전환)
            for (final col in g.columns.where((x) => x.kind == 'lane'))
              Positioned(
                left: g.x + col.x,
                top: 0,
                width: col.width,
                height: totalHeight,
                child: Listener(
                  onPointerSignal: (ev) {
                    if (ev is PointerScrollEvent &&
                        (HardwareKeyboard.instance.isControlPressed ||
                            HardwareKeyboard.instance.isMetaPressed) &&
                        st.infiniteUnit == .week &&
                        col.lane != null) {
                      final isWide = st.wideSevenLanes[col.lane!.id] == true;
                      if ((ev.scrollDelta.dy < 0 && !isWide) ||
                          (ev.scrollDelta.dy > 0 && isWide)) {
                        notifier.toggleSingleLaneSevenWide(col.lane!.id);
                      }
                    }
                  },
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTapUp: (details) {
                      final row = (details.localPosition.dy / cellSize)
                          .floor()
                          .clamp(0, rowModel.rowCount - 1);
                      widget.onTapEmptyLane(
                        col.lane!.id,
                        rowModel.rowStartDay(row),
                      );
                    },
                  ),
                ),
              ),

            // 접힌 대상/분류 열 표시 (1칸 너비 세로 글자)
            for (final col in g.columns.where(
              (x) => x.kind == 'collapsed_lane' || x.kind == 'collapsed_mid',
            ))
              if (col.span != null)
                Positioned(
                  left: g.x + col.x,
                  top: rowModel.rowOfDay(col.span!.s) * cellSize,
                  width: cellSize,
                  height:
                      (rowModel.rowOfDay(col.span!.e) -
                          rowModel.rowOfDay(col.span!.s) +
                          1) *
                      cellSize,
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

            // 계획 막대들 (다각형 CustomPaint + 진도 막대)
            for (final bar in st.bars)
              if (g.laneX.containsKey(bar.laneId))
                _buildPlanPolygonBar(
                  c: c,
                  st: st,
                  rowModel: rowModel,
                  groupX: g.x,
                  laneLocalX: g.laneX[bar.laneId]!,
                  trackIndex: layout.trackPos[bar.id] ?? 0,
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

  Widget _buildPlanPolygonBar({
    required AppColors c,
    required AppState st,
    required _InfiniteRowModel rowModel,
    required double groupX,
    required double laneLocalX,
    required int trackIndex,
    required PlanBar bar,
  }) {
    final lane = st.laneById(bar.laneId);
    if (lane == null) return const SizedBox.shrink();
    final isSevenWide =
        st.infiniteUnit == .week && st.wideSevenLanes[lane.id] == true;
    final cellsInTrack = isSevenWide ? 7 : rowModel.unit.defaultCells;
    final trackWidth = cellsInTrack * cellSize;

    final startRow = rowModel.rowOfDay(bar.startDay);
    final endRow = rowModel.rowOfDay(bar.endDay);
    if (endRow < 0 || startRow >= rowModel.rowCount) {
      return const SizedBox.shrink();
    }
    final clampedStartRow = startRow.clamp(0, rowModel.rowCount - 1);
    final clampedEndRow = endRow.clamp(clampedStartRow, rowModel.rowCount - 1);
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
        onTap: () => widget.onTapBar(bar),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _PlanBarPolygonPainter(
                  bar: bar,
                  rowModel: rowModel,
                  cellsInTrack: cellsInTrack,
                  isSevenWide: isSevenWide,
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

  Widget _buildSideDetailPanel(BuildContext context, AppColors c, AppState st) {
    final selectedBar = st.selectedBarId == null
        ? null
        : st.bars.where((b) => b.id == st.selectedBarId).firstOrNull;
    final openChecks = st.checks.where((ck) => ck.isOpen).toList();

    return Container(
      width: 300, // = sidePanelW (build)
      decoration: BoxDecoration(
        color: c.surf,
        border: Border(left: BorderSide(color: c.line)),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 56),
        children: [
          Text(
            '선택한 항목',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 8),
          if (selectedBar != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    st.laneById(selectedBar.laneId)?.path ?? '',
                    style: TextStyle(fontSize: 12, color: c.mute),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    selectedBar.title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final line in [
                    '종류: ${selectedBar.kind}',
                    '기간: ${StudyDateUtils.formatMonthDayWeek(selectedBar.startDay)} ~ ${StudyDateUtils.formatMonthDayWeek(selectedBar.endDay)}',
                  ])
                    Text(
                      line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: c.mute,
                        height: 1.5,
                      ),
                    ),
                  if (selectedBar.total > 0) ...[
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: st.progressOf(selectedBar),
                      color: AppColors.parseHex(
                        st.laneById(selectedBar.laneId)?.colorHex ?? '#3150D0',
                      ),
                      backgroundColor: c.surf2,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${st.doneOf(selectedBar)}/${selectedBar.total}${selectedBar.unit}',
                      style: TextStyle(fontSize: 12, color: c.mute),
                    ),
                  ],
                ],
              ),
            )
          else if (st.selectedDayIndex != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    StudyDateUtils.formatMonthDayWeek(st.selectedDayIndex!),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final rec in st.plannerRecords.where(
                    (r) => r.day == st.selectedDayIndex,
                  ))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Text(
                        '• ${rec.isUntimedDid ? '[한 일]' : '${StudyDateUtils.formatMinutesOfDay(rec.startMin)}–${StudyDateUtils.formatMinutesOfDay(rec.endMin)}'} ${rec.title}',
                        style: TextStyle(fontSize: 12.5, color: c.ink),
                      ),
                    ),
                ],
              ),
            )
          else
            Text(
              '막대나 날짜를 누르면 상세가 나와요.',
              style: TextStyle(fontSize: 13, color: c.mute),
            ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                '확인 필요',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              const SizedBox(width: 6),
              if (openChecks.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: c.amberC,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${openChecks.length}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: c.amber,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (final ck in openChecks)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => widget.onTapCheck(ck),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: ck.status == .needReason ? c.amberC : c.bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: ck.status == .needReason ? c.need : c.line,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ck.title,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                      Text(
                        '${StudyDateUtils.formatMonthDayWeek(ck.day)} · ${ck.status.label}',
                        style: TextStyle(fontSize: 12, color: c.mute),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 14),
          Text(
            '사유',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 8),
          for (final r in st.reasons)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: AllowWrap(
                child: Text(
                  '• ${r.text} (${StudyDateUtils.formatMonthDay(r.startDay)}${r.endDay > r.startDay ? '~${StudyDateUtils.dateFromDayIndex(r.endDay).day}일' : ''})',
                  style: TextStyle(fontSize: 12.5, color: c.mute),
                ),
              ),
            ),
        ],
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
    required this.width,
    this.enabled = true,
    this.selected = false,
    this.hasBottomBorder = true,
    this.tooltip,
    required this.onTap,
    required this.child,
  });

  final double width;
  final bool enabled;
  final bool selected;
  final bool hasBottomBorder;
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
          color: selected ? c.priC : c.surf,
          border: Border(
            right: BorderSide(color: c.line),
            bottom: hasBottomBorder
                ? BorderSide(color: c.line)
                : BorderSide.none,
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

class _HeaderStaticCell extends StatelessWidget {
  const _HeaderStaticCell({
    super.key,
    required this.width,
    required this.label,
  });

  final double width;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: width,
      height: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.surf,
        border: Border(right: BorderSide(color: c.line)),
      ),
      child: Text(label, style: TextStyle(fontSize: 11.5, color: c.mute)),
    );
  }
}

class _InfiniteRowModel {
  _InfiniteRowModel._(this.unit, this.rowRanges, {this.weekStart = 0});

  final InfiniteRowUnit unit;
  final List<({int s, int e})> rowRanges;

  /// 주 단위 행의 시작 요일(0=월 … 6=일)
  final int weekStart;

  int get rowCount => rowRanges.length;
  int rowStartDay(int r) => rowRanges[r.clamp(0, rowCount - 1)].s;
  int rowEndDay(int r) => rowRanges[r.clamp(0, rowCount - 1)].e;

  /// 주 단위 행 안에서 [day]의 자리(0~6)
  int posInWeek(int day) => (((day - weekStart) % 7) + 7) % 7;

  int rowOfDay(int dayIndex) {
    if (unit == .week) {
      return ((dayIndex - rowRanges.first.s) ~/ 7).clamp(0, rowCount - 1);
    }
    if (unit == .day) {
      return dayIndex.clamp(0, rowCount - 1);
    }
    for (int i = 0; i < rowRanges.length; i++) {
      if (dayIndex <= rowRanges[i].e) return i;
    }
    return rowCount - 1;
  }

  double yOffsetForDay(int dayIndex, double cellSize) {
    final r = rowOfDay(dayIndex);
    final s = rowStartDay(r);
    final len = (rowEndDay(r) - s + 1).clamp(1, 400);
    final frac = unit == .day ? 0.5 : ((dayIndex - s + 0.5) / len);
    return r * cellSize + frac * cellSize;
  }

  static final Map<(InfiniteRowUnit, int), _InfiniteRowModel> _cache = {};

  /// [weekStart]는 주 단위에서만 쓴다. 첫 행은 그리드 첫날(day 0)을 품는 주.
  static _InfiniteRowModel of(InfiniteRowUnit unit, int weekStart) {
    final ws = unit == .week ? weekStart : 0;
    return _cache.putIfAbsent((unit, ws), () {
      if (unit == .week) {
        final first = StudyDateUtils.weekStartOf(0, ws);
        final days = StudyDateUtils.totalWeeks * 7;
        return _InfiniteRowModel._(unit, [
          for (var s = first; s < days; s += 7) (s: s, e: s + 6),
        ], weekStart: ws);
      }
      if (unit == .day) {
        return _InfiniteRowModel._(
          unit,
          List.generate(StudyDateUtils.totalWeeks * 7, (d) => (s: d, e: d)),
        );
      }
      if (unit == .month) {
        final ranges = <({int s, int e})>[];
        int y = 2024;
        int m = 12;
        while (y < 2030) {
          final s = math.max(
            0,
            StudyDateUtils.dayIndexFromDate(DateTime.utc(y, m, 1)),
          );
          final lastDay = DateTime.utc(y, m + 1, 0).day;
          final e = StudyDateUtils.dayIndexFromDate(
            DateTime.utc(y, m, lastDay),
          );
          ranges.add((s: s, e: e));
          m++;
          if (m > 12) {
            m = 1;
            y++;
          }
        }
        return _InfiniteRowModel._(unit, ranges);
      }
      // year
      final ranges = [2024, 2025, 2026, 2027, 2028, 2029].map((y) {
        final s = math.max(
          0,
          StudyDateUtils.dayIndexFromDate(DateTime.utc(y, 1, 1)),
        );
        final e = StudyDateUtils.dayIndexFromDate(DateTime.utc(y, 12, 31));
        return (s: s, e: e);
      }).toList();
      return _InfiniteRowModel._(unit, ranges);
    });
  }
}

class _ColumnSlot {
  const _ColumnSlot({
    required this.kind, // 'area' | 'lane' | 'collapsed_lane' | 'collapsed_mid'
    required this.key,
    required this.x,
    required this.width,
    required this.label,
    required this.color,
    this.lane,
    this.midKey,
    this.span,
  });

  final String kind;
  final String key;
  final double x;
  final double width;
  final String label;
  final Color color;
  final LaneTarget? lane;
  final String? midKey;
  final ({int s, int e})? span;
}

class _AreaGroupLayout {
  const _AreaGroupLayout({
    required this.areaName,
    required this.x,
    required this.width,
    required this.columns,
    required this.laneX,
    required this.color,
    this.span,
  });

  final String areaName;
  final Color color;
  final double x;
  final double width;
  final List<_ColumnSlot> columns;
  final Map<String, double> laneX;
  final ({int s, int e})? span;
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
  final bool selectable;
  final Color? areaDotColor;
  final Color? leafColor;
  final String? laneId;
}

class _InfiniteGridLayout {
  const _InfiniteGridLayout({
    required this.groups,
    required this.totalWidth,
    required this.trackPos,
  });

  final List<_AreaGroupLayout> groups;
  final double totalWidth;
  final Map<String, int> trackPos;

  static _InfiniteGridLayout compute({
    required AppState st,
    required _InfiniteRowModel rowModel,
    required int anchorDay,
    required int topRow,
    required int bottomRow,
    required double cellSize,
  }) {
    // 1) 같은 레인 내 겹치는 막대 트랙 배치 계산
    final sortedBars = [...st.bars]
      ..sort((a, b) => a.startDay.compareTo(b.startDay));
    final laneTracks = <String, List<int>>{};
    final trackPos = <String, int>{};
    for (final b in sortedBars) {
      final tr = laneTracks.putIfAbsent(b.laneId, () => []);
      int k = 0;
      while (k < tr.length && tr[k] >= b.startDay) {
        k++;
      }
      if (k == tr.length) {
        tr.add(b.endDay);
      } else {
        tr[k] = b.endDay;
      }
      trackPos[b.id] = k;
    }

    // 2) 기간별 우선순위에 따라 영역과 내부 대상 정렬
    final areaMap = <String, List<LaneTarget>>{};
    for (final l in st.lanes.where((x) => !x.isHidden)) {
      areaMap.putIfAbsent(l.area, () => []).add(l);
    }
    final areaNames = areaMap.keys.toList()
      ..sort(
        (a, b) =>
            st.areaRankAt(anchorDay, a).compareTo(st.areaRankAt(anchorDay, b)),
      );

    ({int s, int e})? spanForLanes(Iterable<String> laneIds) {
      final idSet = laneIds.toSet();
      final bs = st.bars.where((b) => idSet.contains(b.laneId)).toList();
      if (bs.isEmpty) return null;
      return (
        s: bs.map((b) => b.startDay).reduce(math.min),
        e: bs.map((b) => b.endDay).reduce(math.max),
      );
    }

    double curAreaX = 0;
    final groups = <_AreaGroupLayout>[];

    for (final areaName in areaNames) {
      final lanes = [...areaMap[areaName]!];
      final rootId = st.tree.rootNamed(areaName)?.id;
      final innerOrder = rootId == null
          ? null
          : st.priorityAtDay(anchorDay)?.innerLaneOrder[rootId];
      if (innerOrder != null) {
        lanes.sort(
          (a, b) =>
              innerOrder.indexOf(a.id).compareTo(innerOrder.indexOf(b.id)),
        );
      }

      final areaSpan = spanForLanes(lanes.map((l) => l.id));
      // 기간 밖 영역은 화면을 벗어나면 사라짐 (단, 하나도 겹치지 않을 때 최소 기본 표시 예외 처리)
      if (areaSpan != null) {
        final sRow = rowModel.rowOfDay(areaSpan.s);
        final eRow = rowModel.rowOfDay(areaSpan.e);
        final overlapsScreen = eRow >= topRow - 4 && sRow <= bottomRow + 4;
        if (!overlapsScreen) continue;
      }

      final areaKey = 'A:$areaName';
      final cols = <_ColumnSlot>[];
      final laneX = <String, double>{};
      double localX = 0;

      cols.add(
        _ColumnSlot(
          kind: 'area',
          key: areaKey,
          x: localX,
          width: cellSize,
          label: areaName,
          color: areaColorOf(st, areaName),
          span: areaSpan,
        ),
      );
      localX += cellSize;

      if (st.collapsedColumns[areaKey] != true) {
        final handledMid = <String>{};
        for (final l in lanes) {
          final midKey = l.parts.length >= 3
              ? 'M:$areaName/${l.parts[1]}'
              : null;
          if (midKey != null && st.collapsedColumns[midKey] == true) {
            if (handledMid.add(midKey)) {
              final midLanes = lanes
                  .where((z) => z.parts.length >= 3 && z.parts[1] == l.parts[1])
                  .map((z) => z.id);
              cols.add(
                _ColumnSlot(
                  kind: 'collapsed_mid',
                  key: midKey,
                  x: localX,
                  width: cellSize,
                  label: l.parts[1],
                  color: AppColors.parseHex(l.colorHex),
                  midKey: midKey,
                  span: spanForLanes(midLanes),
                ),
              );
              localX += cellSize;
            }
            continue;
          }

          final lKey = 'L:${l.id}';
          if (st.collapsedColumns[lKey] == true) {
            cols.add(
              _ColumnSlot(
                kind: 'collapsed_lane',
                key: lKey,
                x: localX,
                width: cellSize,
                label: l.shortLabel,
                color: AppColors.parseHex(l.colorHex),
                lane: l,
                midKey: midKey,
                span: spanForLanes([l.id]),
              ),
            );
            localX += cellSize;
            continue;
          }

          laneX[l.id] = localX;
          final tracksCount = math.max(1, laneTracks[l.id]?.length ?? 1);
          final cellsPerTrack =
              (st.infiniteUnit == .week && st.wideSevenLanes[l.id] == true)
              ? 7
              : rowModel.unit.defaultCells;
          final w = tracksCount * cellsPerTrack * cellSize;
          cols.add(
            _ColumnSlot(
              kind: 'lane',
              key: lKey,
              x: localX,
              width: w,
              label: l.shortLabel,
              color: AppColors.parseHex(l.colorHex),
              lane: l,
              midKey: midKey,
            ),
          );
          localX += w;
        }
      }

      groups.add(
        _AreaGroupLayout(
          areaName: areaName,
          x: curAreaX,
          width: localX,
          columns: cols,
          laneX: laneX,
          color: areaColorOf(st, areaName),
          span: areaSpan,
        ),
      );
      curAreaX += localX;
    }

    return _InfiniteGridLayout(
      groups: groups,
      totalWidth: curAreaX,
      trackPos: trackPos,
    );
  }

  List<_HeaderBoxSpec> buildHeaderBoxes(int headerRows, double cellSize) {
    final out = <_HeaderBoxSpec>[];
    for (final g in groups) {
      out.add(
        _HeaderBoxSpec(
          key: 'A:${g.areaName}',
          x: g.x,
          width: g.width,
          row: 0,
          rowSpan: 1,
          title: g.areaName,
          isArea: true,
          selectable: true,
          areaDotColor: g.color,
        ),
      );
      out.add(
        _HeaderBoxSpec(
          key: 'Ac:${g.areaName}',
          x: g.x,
          width: cellSize,
          row: 1,
          rowSpan: headerRows - 1,
          title: '',
        ),
      );

      final bodyCols = g.columns.where((c) => c.kind != 'area').toList();
      if (headerRows == 2) {
        for (final c in bodyCols) {
          out.add(
            _HeaderBoxSpec(
              key: c.key,
              x: g.x + c.x,
              width: c.width,
              row: 1,
              rowSpan: 1,
              title: c.label,
              isLeaf: c.kind != 'collapsed_mid',
              selectable: true,
              leafColor: c.kind != 'collapsed_mid' ? c.color : null,
              laneId: c.lane?.id,
            ),
          );
        }
      } else {
        for (int i = 0; i < bodyCols.length; i++) {
          final c = bodyCols[i];
          if (c.kind == 'collapsed_mid') {
            out.add(
              _HeaderBoxSpec(
                key: c.key,
                x: g.x + c.x,
                width: c.width,
                row: 1,
                rowSpan: 2,
                title: c.label,
                selectable: true,
              ),
            );
            continue;
          }
          if (c.midKey == null || c.lane == null || c.lane!.parts.length < 3) {
            out.add(
              _HeaderBoxSpec(
                key: c.key,
                x: g.x + c.x,
                width: c.width,
                row: 1,
                rowSpan: 2,
                title: c.lane?.parts[1] ?? c.label,
                isLeaf: true,
                selectable: true,
                leafColor: c.color,
                laneId: c.lane?.id,
              ),
            );
            continue;
          }
          if (i == 0 || bodyCols[i - 1].midKey != c.midKey) {
            int j = i;
            while (j + 1 < bodyCols.length &&
                bodyCols[j + 1].midKey == c.midKey) {
              j++;
            }
            out.add(
              _HeaderBoxSpec(
                key: c.midKey!,
                x: g.x + c.x,
                width: (bodyCols[j].x + bodyCols[j].width) - c.x,
                row: 1,
                rowSpan: 1,
                title: c.lane!.parts[1],
                selectable: true,
              ),
            );
          }
          out.add(
            _HeaderBoxSpec(
              key: c.key,
              x: g.x + c.x,
              width: c.width,
              row: 2,
              rowSpan: 1,
              title: c.lane!.parts[2],
              isLeaf: true,
              selectable: true,
              leafColor: c.color,
              laneId: c.lane?.id,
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
    if (todayRow > 0) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, todayRow * cellSize),
        Paint()..color = pastTint,
      );
    }

    final subGridPaint = Paint()
      ..color = lineColor.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    final majorLinePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1;

    for (double x = cellSize; x <= size.width; x += cellSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), subGridPaint);
    }
    for (int r = 1; r <= rowCount; r++) {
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
    required this.isSevenWide,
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
  final bool isSevenWide;
  final BarPrecision precision;
  final double cellSize;
  final Color fillColor;
  final Color strokeColor;
  final bool selected;
  final bool isDashedNew;

  static const _h3s = [0, 0, 2, 2, 2, 4, 4];
  static const _h6s = [0, 0, 1, 2, 3, 4, 5];

  int _halfIdx(int day, bool isEnd) {
    final totalHalves = cellsInTrack * 2;
    final coarse = precision == .three;
    if (isSevenWide) {
      final w = rowModel.posInWeek(day);
      return isEnd ? 2 * w + 2 : 2 * w;
    }
    if (rowModel.unit == .day) {
      return isEnd ? totalHalves : 0;
    }
    if (rowModel.unit == .week) {
      final w = rowModel.posInWeek(day);
      if (isEnd) return coarse ? _h3s[w] + 2 : _h6s[w] + 1;
      return coarse ? _h3s[w] : _h6s[w];
    }
    final d = StudyDateUtils.dateFromDayIndex(day);
    if (rowModel.unit == .month) {
      if (coarse) {
        final t = d.day <= 10 ? 0 : (d.day <= 20 ? 1 : 2);
        return isEnd ? 2 * t + 2 : 2 * t;
      }
      final f = math.min(5, (d.day - 1) ~/ 5);
      return isEnd ? f + 1 : f;
    }
    // year
    if (coarse) {
      final q = (d.month - 1) ~/ 3;
      return isEnd ? 2 * q + 2 : 2 * q;
    }
    final f = math.min(
      7,
      (((d.month - 1) + (d.day - 1) / 31.0) * 8 / 12).floor(),
    );
    return isEnd ? f + 1 : f;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final u = cellSize / 2.0;
    final sw = rowModel.rowOfDay(bar.startDay);
    final ew = rowModel.rowOfDay(bar.endDay);
    int off = _halfIdx(bar.startDay, false);
    int end = _halfIdx(bar.endDay, true);
    if (sw == ew && end <= off) end = off + 1;

    final diag = precision == .sixDiagonal && !isSevenWide;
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
