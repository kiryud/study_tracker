import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../app/router/app_page.dart';
import '../../../core/enum/app_enums.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/study_date_utils.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/app_state.dart';
import '../../../models/domain_models.dart';
import '../../widget/common/custom_input_scaffold.dart';
import '../../widget/common/coachmark.dart';
import '../../widget/common/preview_frame.dart';
import '../../widget/common/app_date_time_picker.dart';
import '../../widget/common/date_time_range_fields.dart';
import '../../../models/day_window.dart';
import 'area_and_templates_views.dart';
import 'views/infinite_calendar_view.dart';
import 'views/calendar_view_bar.dart';
import 'views/gantt_view.dart';
import 'views/month_view.dart';
import 'views/standard_calendar_views.dart';
import 'views/time_grid_view.dart';
import '../../widget/common/allow_wrap.dart';
import '../../widget/common/chip_row.dart';
import '../../widget/common/check_resolve_dialog.dart';
import '../../../models/plan_progress.dart';

class _ActivePlannerInput {
  const _ActivePlannerInput({
    required this.type, // 'plan' | 'record' | 'reason' | 'template'
    this.day,
    this.laneId,
    this.barId,
    this.defaultKind,
    this.at,
    this.linkedCheck,
  });

  final String type;
  final int? day;
  final String? laneId;
  final String? barId;
  final String? defaultKind;

  /// 시간 칸을 끌어 열면 그 시작·끝 일시. 없으면 시작은 지금 시각(그날),
  /// 끝 시각은 빈칸.
  final EpochRange? at;
  final PlanCheckItem? linkedCheck;
}

class PlannerPage extends ConsumerStatefulWidget {
  const PlannerPage({super.key});

  @override
  ConsumerState<PlannerPage> createState() => _PlannerPageState();
}

class _PlannerPageState extends ConsumerState<PlannerPage> {
  _ActivePlannerInput? _activeInput;

  int _stepCursor(CalendarViewMode v, int cur, int dir) {
    final d = StudyDateUtils.dateFromDayIndex(cur);
    if (v == .year) {
      return StudyDateUtils.dayIndexFromDate(DateTime.utc(d.year + dir, 1, 1));
    }
    if (v == .month) {
      return StudyDateUtils.dayIndexFromDate(
        DateTime.utc(d.year, d.month + dir, 1),
      );
    }
    if (v == .week) return cur + 7 * dir;
    return cur + dir;
  }

  String _cursorPeriodLabel(CalendarViewMode v, int cur) {
    final d = StudyDateUtils.dateFromDayIndex(cur);
    if (v == .year) return '${d.year}년';
    if (v == .month) return '${d.year}년 ${d.month}월';
    if (v == .week) {
      final first = ref.read(appStateProvider).weekStartOf(cur);
      final a = StudyDateUtils.dateFromDayIndex(first);
      final b = StudyDateUtils.dateFromDayIndex(first + 6);
      return '${a.month}월 ${a.day}일 ~ ${b.month == a.month ? '' : '${b.month}월 '}${b.day}일';
    }
    return StudyDateUtils.formatMonthDayWeek(cur);
  }

  void _onTapDayInCalendar(AppState st, int day) {
    final notifier = ref.read(appStateProvider.notifier);
    if (st.plannerInputMode == .view) {
      if (st.calendarViewMode == .month && st.selectedDayIndex == day) {
        notifier.setCalendarViewMode(.day);
        notifier.setCalendarCursorDay(day);
      } else {
        notifier.selectCalendarDay(day);
      }
    } else if (st.plannerInputMode == .planEdit) {
      if (day < st.todayIndex) {
        context.showAppSnackBar('지난 날에는 계획을 세우지 않아요. 기록 추가(펜)로 바꿔 보세요.');
      } else {
        setState(
          () => _activeInput = _ActivePlannerInput(type: 'plan', day: day),
        );
      }
    } else {
      if (day > st.todayIndex) {
        context.showAppSnackBar('아직 오지 않은 날에는 기록을 남길 수 없어요.');
      } else {
        setState(
          () => _activeInput = _ActivePlannerInput(type: 'record', day: day),
        );
      }
    }
  }

  void _onTapBar(AppState st, PlanBar bar) {
    final notifier = ref.read(appStateProvider.notifier);
    if (st.plannerInputMode == .view) {
      notifier.selectPlanBar(bar.id);
    } else if (st.plannerInputMode == .planEdit) {
      // 밀린 계획이면 이월 묻기 창 표시, 아니면 계획 추가
      if (bar.endDay < st.todayIndex && st.doneOf(bar) < bar.total) {
        _showCarryOverDialog(bar);
      } else {
        setState(
          () => _activeInput = _ActivePlannerInput(
            type: 'plan',
            day: bar.startDay < st.todayIndex ? st.todayIndex : bar.startDay,
            laneId: bar.laneId,
          ),
        );
      }
    } else {
      setState(
        () => _activeInput = _ActivePlannerInput(
          type: 'record',
          day: st.todayIndex,
          laneId: bar.laneId,
          barId: bar.id,
        ),
      );
    }
  }

  void _onTapEmptyLane(AppState st, String laneId, int day) {
    if (st.plannerInputMode == .view) {
      context.showAppSnackBar('보기 모드라 바뀌지 않아요. 자물쇠 버튼으로 모드를 바꾸세요.');
    } else if (st.plannerInputMode == .planEdit) {
      setState(
        () => _activeInput = _ActivePlannerInput(
          type: 'plan',
          day: day < st.todayIndex ? st.todayIndex : day,
          laneId: laneId,
        ),
      );
    } else {
      setState(
        () => _activeInput = _ActivePlannerInput(
          type: 'record',
          day: day > st.todayIndex ? st.todayIndex : day,
          laneId: laneId,
        ),
      );
    }
  }

  void _onTapCheckItem(AppState st, PlanCheckItem ck) {
    if (ck.status == .needReason) {
      setState(
        () => _activeInput = _ActivePlannerInput(
          type: 'reason',
          day: ck.day,
          linkedCheck: ck,
        ),
      );
      return;
    }

    showCheckResolveDialog(
      context,
      ref,
      st,
      ck,
      onNotDone: () => setState(
        () => _activeInput = _ActivePlannerInput(
          type: 'reason',
          day: ck.day,
          linkedCheck: ck,
        ),
      ),
    );
  }

  void _showCarryOverDialog(PlanBar bar) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('밀린 계획 이월'),
        content: AllowWrap(
          child: Text(
            '"${bar.title}" 계획이 아직 끝나지 않았어요.\n예비 칸(다음 주)으로 일정을 밀어줄까요?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('그대로 두기'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ref
                  .read(appStateProvider.notifier)
                  .carryOverPlanBar(barId: bar.id, shiftDays: 7);
              context.showAppSnackBar('계획을 1주 뒤 예비 구간으로 이월했어요.');
            },
            child: const Text('1주 뒤로 이월'),
          ),
        ],
      ),
    );
  }

  /// 알림함·특이사항 목록에서 온 사유 입력 요청을 받아 연다.
  void _takeReasonRequest() {
    final st = ref.read(appStateProvider);
    final id = st.pendingReasonCheckId;
    if (id == null || !mounted) return;
    ref.read(appStateProvider.notifier).clearCheckReasonRequest();
    final ck = st.checks.where((x) => x.id == id && x.isOpen).firstOrNull;
    if (ck == null) return;
    setState(
      () => _activeInput = _ActivePlannerInput(
        type: 'reason',
        day: ck.day,
        linkedCheck: ck,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);
    final notifier = ref.read(appStateProvider.notifier);
    if (st.pendingReasonCheckId != null && !PreviewScope.of(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _takeReasonRequest());
    }

    if (_activeInput != null) {
      return _PlannerInputScreen(
        spec: _activeInput!,
        onClose: () => setState(() => _activeInput = null),
      );
    }

    if (st.plannerSubTab == .areas) {
      return const AreaManagementView();
    }
    if (st.plannerSubTab == .templates) {
      return PeriodTemplatesView(
        onAddTemplate: () => setState(
          () => _activeInput = const _ActivePlannerInput(type: 'template'),
        ),
      );
    }

    // 캘린더 메인 뷰
    final modeIcon = switch (st.plannerInputMode) {
      .view => LucideIcons.lock,
      .planEdit => LucideIcons.lockOpen,
      .recordAdd => LucideIcons.penLine,
    };
    final modeColor = switch (st.plannerInputMode) {
      .view => c.mute,
      .planEdit => c.priText,
      .recordAdd => c.rec,
    };

    // 처음 사용 안내가 툴바 버튼과 ∞ 보기 요소를 함께 가리킨다(O-9)
    return CoachScope(
      child: Column(
        children: [
          // 툴바: 왼쪽 보기 전환(∞ 연 월 주 일 간트), 오른쪽 오늘 버튼 + 모드 버튼
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              children: [
                // 왼쪽 보기 전환은 남는 폭 안에서만(넘치면 가로 스크롤).
                // 날짜·기간 글자와 화살표는 아래 줄(issues_1208 H-3).
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: c.line),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final v in CalendarViewMode.values)
                                  InkWell(
                                    onTap: () =>
                                        notifier.setCalendarViewMode(v),
                                    child: Container(
                                      height: 34,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: v == .infinite ? 13 : 10,
                                      ),
                                      alignment: Alignment.center,
                                      color: st.calendarViewMode == v
                                          ? c.ink
                                          : c.bg,
                                      child: Text(
                                        v.label,
                                        style: TextStyle(
                                          fontSize: v == .infinite ? 17 : 13,
                                          fontWeight: st.calendarViewMode == v
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color: st.calendarViewMode == v
                                              ? c.bg
                                              : c.mute,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // 디자인 설정(트래커의 비주얼 설정 버튼과 같은 팔레트 아이콘)
                CoachTarget(
                  id: 'planner_design',
                  child: Tooltip(
                    message: '디자인 설정',
                    child: InkWell(
                      key: const ValueKey('planner_design'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => context.push(AppPage.plannerDesign.path),
                      child: Container(
                        width: 42,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: c.line, width: 1.5),
                        ),
                        child: Icon(
                          LucideIcons.palette,
                          size: 19,
                          color: c.mute,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                // 오늘 버튼
                CoachTarget(
                  id: 'planner_today',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      notifier.jumpToToday();
                      context.showAppSnackBar('오늘로 이동했어요.');
                    },
                    child: Container(
                      width: 42,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: c.line, width: 1.5),
                      ),
                      child: Icon(
                        LucideIcons.calendarCheck,
                        size: 19,
                        color: c.mute,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                // 모드 순환 버튼 (보기 -> 계획 편집 -> 기록 추가) + 스낵바 알림
                CoachTarget(
                  id: 'planner_mode',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      final next = notifier.cyclePlannerInputMode();
                      context.showAppSnackBar('${next.label} 모드');
                    },
                    child: Tooltip(
                      message: '모드: ${st.plannerInputMode.label}',
                      child: Container(
                        width: 42,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: st.plannerInputMode == .view
                              ? c.bg
                              : modeColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: st.plannerInputMode == .view
                                ? c.line
                                : modeColor,
                            width: 1.5,
                          ),
                        ),
                        child: Icon(modeIcon, size: 19, color: modeColor),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 보기 줄: ‹ 날짜·기간 ›, 계획·기록 보이기, 나란히·겹쳐 보기
          if (st.calendarViewMode.hasViewBar)
            CalendarViewBar(
              mode: st.calendarViewMode,
              periodLabel: st.calendarViewMode.hasPeriodNav
                  ? _cursorPeriodLabel(
                      st.calendarViewMode,
                      st.calendarCursorDay,
                    )
                  : '',
              onPrev: () => notifier.setCalendarCursorDay(
                _stepCursor(st.calendarViewMode, st.calendarCursorDay, -1),
              ),
              onNext: () => notifier.setCalendarCursorDay(
                _stepCursor(st.calendarViewMode, st.calendarCursorDay, 1),
              ),
            ),

          // 선택된 캘린더 뷰 본문
          Expanded(
            child: switch (st.calendarViewMode) {
              .infinite => InfiniteCalendarView(
                onTapDay: (d) => _onTapDayInCalendar(st, d),
                onTapBar: (b) => _onTapBar(st, b),
                onTapEmptyLane: (laneId, d) => _onTapEmptyLane(st, laneId, d),
                onTapCheck: (ck) => _onTapCheckItem(st, ck),
              ),
              .year => YearCalendarView(
                cursorDay: st.calendarCursorDay,
                onJumpView: (view, d) {
                  notifier.setCalendarViewMode(view);
                  notifier.setCalendarCursorDay(d);
                },
              ),
              .month => MonthGridView(
                cursorDay: st.calendarCursorDay,
                onTapDay: (d) => _onTapDayInCalendar(st, d),
                onOpenDay: (d) {
                  notifier.setCalendarViewMode(.day);
                  notifier.setCalendarCursorDay(d);
                },
                onTapBar: (b) => _onTapBar(st, b),
                onTapCheck: (ck) => _onTapCheckItem(st, ck),
              ),
              .week || .day => TimeGridView(
                daysCount: st.calendarViewMode == .week ? 7 : 1,
                cursorDay: st.calendarCursorDay,
                onJumpDayView: (d) {
                  notifier.setCalendarViewMode(.day);
                  notifier.setCalendarCursorDay(d);
                },
                onOpenRangeInput:
                    ({required day, required isPlan, required at}) => setState(
                      () => _activeInput = _ActivePlannerInput(
                        type: isPlan ? 'plan' : 'record',
                        day: day,
                        defaultKind: isPlan ? '일정식' : null,
                        at: at,
                      ),
                    ),
                onTapBar: (b) => _onTapBar(st, b),
              ),
              .gantt => GanttView(
                onTapBar: (b) => _onTapBar(st, b),
                onTapEmptyRowDay: (laneId, d) => _onTapEmptyLane(st, laneId, d),
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _PlannerInputScreen extends ConsumerStatefulWidget {
  const _PlannerInputScreen({required this.spec, required this.onClose});

  final _ActivePlannerInput spec;
  final VoidCallback onClose;

  @override
  ConsumerState<_PlannerInputScreen> createState() =>
      _PlannerInputScreenState();
}

class _PlannerInputScreenState extends ConsumerState<_PlannerInputScreen> {
  /// 고른 줄. 줄이 하나도 없으면 null이고 계획·기록 저장을 막는다.
  String? _laneId;
  late String _kind;
  late int _startDay;
  late int _endDay;
  String? _selectedBarId;
  bool _isUntimedDid = false;
  bool _connectReviewCycle = false;

  late final TextEditingController _titleCtrl;

  /// 시작·끝 일시(기록·일정식·시각 있는 계획)
  late final DateTimeRangeController _range;

  /// 투두·해야 하는 것에 시각을 정했는가(끄면 종일 기간 계획)
  late bool _timed;

  /// 시간식의 '시간 양'·'반복' 칸
  late final TextEditingController _hoursCtrl;
  late final TextEditingController _repeatCtrl;
  late final TextEditingController _amountCtrl;

  /// '해야 하는 것' 계획의 분량(총량)과 단위. 총량은 사용자가 넣는다.
  late final TextEditingController _totalCtrl;
  late final TextEditingController _unitCtrl;
  late final TextEditingController _reasonCtrl;
  late final TextEditingController _tplNameCtrl;

  /// 기간 템플릿의 한 주(월~일)와 메모
  late final List<TextEditingController> _tplDayCtrls;
  late final TextEditingController _tplNoteCtrl;

  @override
  void initState() {
    super.initState();
    final st = ref.read(appStateProvider);
    _laneId =
        widget.spec.laneId ??
        st.lanes.where((l) => st.isPickableNode(l.id)).firstOrNull?.id;
    _kind = widget.spec.defaultKind ?? '해야 하는 것';
    _startDay = widget.spec.day ?? st.todayIndex;
    _endDay = widget.spec.type == 'plan' && _kind != '일정식'
        ? _startDay + 6
        : _startDay;
    _selectedBarId = widget.spec.barId;

    _titleCtrl = TextEditingController();
    final at = widget.spec.at;
    // 처음 값: 끈 범위, 없으면 그날(하루 창)의 지금 시각부터, 끝 시각은 빈칸
    final now = st.nowEpochMs;
    final w = DayWindow.of(st, _startDay);
    _range = DateTimeRangeController(
      startMs:
          at?.startMs ??
          w.epochAt(
            w.offsetOfClock(StudyDateUtils.minuteOfDayFromEpochMs(now)),
          ),
      endMs: at?.endMs,
    )..addListener(_onRangeChanged);
    _timed = at != null;
    _hoursCtrl = TextEditingController();
    _repeatCtrl = TextEditingController();
    _amountCtrl = TextEditingController();
    _totalCtrl = TextEditingController();
    _unitCtrl = TextEditingController();
    _reasonCtrl = TextEditingController();
    _tplNameCtrl = TextEditingController();
    _tplDayCtrls = [for (var k = 0; k < 7; k++) TextEditingController()];
    _tplNoteCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _range
      ..removeListener(_onRangeChanged)
      ..dispose();
    _hoursCtrl.dispose();
    _repeatCtrl.dispose();
    _amountCtrl.dispose();
    _totalCtrl.dispose();
    _unitCtrl.dispose();
    _reasonCtrl.dispose();
    _tplNameCtrl.dispose();
    for (final d in _tplDayCtrls) {
      d.dispose();
    }
    _tplNoteCtrl.dispose();
    super.dispose();
  }

  void _onRangeChanged() => setState(() {});

  /// 이 계획이 시작·끝 일시를 쓰는가(일정식, 시각을 정한 투두·해야 하는 것)
  bool get _planUsesRange =>
      _kind == '일정식' || (_timed && (_kind == '투두' || _kind == '해야 하는 것'));

  /// 일시 입력이 막는 까닭(쓰지 않으면 null)
  String? get _rangeError => switch (widget.spec.type) {
    'plan' when _planUsesRange => _range.errorOf(),
    'record' when !_isUntimedDid => _range.errorOf(
      noFutureAfterMs: ref.read(appStateProvider).nowEpochMs,
    ),
    _ => null,
  };

  /// 기록이 다른 기록과 겹치면 알림(저장은 됨)
  String? get _recordWarning {
    final r = _range.range;
    if (widget.spec.type != 'record' || _isUntimedDid || r == null) return null;
    return ref.read(appStateProvider.notifier).recordOverlaps(r)
        ? '다른 기록과 겹쳐요. 저장은 돼요.'
        : null;
  }

  void _handleExit() {
    final notifier = ref.read(appStateProvider.notifier);
    if (widget.spec.type == 'reason' && widget.spec.linkedCheck != null) {
      notifier.cancelReasonAndMarkNeedReason(widget.spec.linkedCheck!.id);
      context.showAppSnackBar('사유를 남겨야 함으로 표시했어요. 확인 필요에 다시 들어갔어요.');
    }
    widget.onClose();
  }

  void _handleSave() {
    final notifier = ref.read(appStateProvider.notifier);
    switch (widget.spec.type) {
      case 'plan':
        notifier.addPlanFromInput(
          laneId: _laneId!,
          kind: _kind,
          title: _titleCtrl.text,
          startDay: _startDay,
          endDay: _endDay,
          at: _planUsesRange ? _range.range : null,
          connectReviewCycle: _connectReviewCycle,
          total: _kind == '해야 하는 것'
              ? (int.tryParse(_totalCtrl.text.trim()) ?? 0)
              : 0,
          unit: _kind == '해야 하는 것' ? _unitCtrl.text : '',
        );
        context.showAppSnackBar(
          _kind == '일정식' ? '일정식 계획을 시간 위에 놓았어요.' : '계획을 캘린더에 놓았어요.',
        );
      case 'record':
        final overlap = notifier.addPlannerRecordFromInput(
          day: _startDay,
          laneId: _laneId!,
          barId: _selectedBarId,
          title: _titleCtrl.text,
          at: _isUntimedDid ? null : _range.range,
          amountText: _amountCtrl.text,
        );
        context.showAppSnackBar(
          overlap ? '기존 기록과 겹쳐요. 수정해야 하는 기록으로 표시했어요.' : '기록을 남겼어요.',
        );
      case 'reason':
        notifier.saveReasonAndConfirmNotDone(
          checkId: widget.spec.linkedCheck?.id,
          startDay: _startDay,
          endDay: _endDay,
          reasonText: _reasonCtrl.text,
        );
        context.showAppSnackBar(
          widget.spec.linkedCheck != null
              ? '사유를 남겼어요. 못 했음으로 확정됐어요.'
              : '사유 기록을 남겼어요.',
        );
      case 'template':
        notifier.addPeriodTemplate(
          name: _tplNameCtrl.text,
          startDay: _startDay,
          endDay: _endDay,
          days: [for (final d in _tplDayCtrls) d.text],
          note: _tplNoteCtrl.text,
        );
        context.showAppSnackBar('기간 템플릿을 추가했어요.');
    }
    widget.onClose();
  }

  Future<void> _pickDay({required bool isStart}) async {
    final idx = await pickAppDate(
      context,
      initialDay: isStart ? _startDay : _endDay,
      title: isStart ? '시작 날짜' : '끝 날짜',
    );
    if (idx == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDay = idx;
        if (_endDay < _startDay) _endDay = _startDay;
      } else {
        _endDay = idx;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final st = ref.watch(appStateProvider);

    if (widget.spec.type == 'reason') {
      final ck = widget.spec.linkedCheck;
      return CustomInputScaffold(
        title: '사유 기록',
        leadText: '그날 계획을 할 수 없었던 이유를 기간으로 남겨요. 지나간 날의 기록이라 계획은 바꾸지 않아요.',
        onExit: _handleExit,
        onSave: _handleSave,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (ck != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: c.surf,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '못 했음으로 고른 계획 · ${StudyDateUtils.formatMonthDayWeek(ck.day)}',
                      style: TextStyle(fontSize: 12, color: c.mute),
                    ),
                    Text(
                      ck.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                  ],
                ),
              ),
            TextField(
              controller: _reasonCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: '사유',
                hintText: '예: 학과 MT로 하루 비움',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickDay(isStart: true),
                    child: Text(
                      '시작: ${StudyDateUtils.isoFromDayIndex(_startDay)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickDay(isStart: false),
                    child: Text(
                      '끝날: ${StudyDateUtils.isoFromDayIndex(_endDay)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.surf,
                borderRadius: BorderRadius.circular(10),
              ),
              child: AllowWrap(
                child: Text(
                  '∞ 보기에서는 특이사항 열에 그 기간만큼 세로로 이어서 쓰여요. 사유가 있어도 달성률 분모에서는 빠지지 않아요.',
                  style: TextStyle(fontSize: 12.5, color: c.mute),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (widget.spec.type == 'plan') {
      return CustomInputScaffold(
        title: '계획 입력',
        saveEnabled: _laneId != null && _rangeError == null,
        leadText:
            '${StudyDateUtils.formatMonthDayWeek(_startDay)}부터 시작하는 계획이에요. 영역만 있어도 세울 수 있어요.',
        onExit: _handleExit,
        onSave: _handleSave,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _laneId,
              decoration: const InputDecoration(
                labelText: '영역 (1층)',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final l in st.lanes)
                  if (st.isPickableNode(l.id) || l.id == _laneId)
                    DropdownMenuItem(value: l.id, child: Text(l.path)),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _laneId = v);
              },
            ),
            const SizedBox(height: 14),
            ChipRow(
              spacing: 8,
              children: [
                for (final k in const ['투두', '시간식', '해야 하는 것', '일정식'])
                  ChoiceChip(
                    label: Text(k),
                    selected: _kind == k,
                    onSelected: (_) => setState(() => _kind = k),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: '무엇을 (2층 해야 할 일, 선택)',
                hintText: '예: 미적분 개념교재 4~5단원',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            // 투두·해야 하는 것: 시각을 정하면 기간 대신 시작·끝 일시
            if (_kind == '투두' || _kind == '해야 하는 것')
              SwitchListTile(
                key: const ValueKey('plan_timed'),
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  '시각 정하기',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                value: _timed,
                onChanged: (v) => setState(() => _timed = v),
              ),
            if (_planUsesRange)
              DateTimeRangeFields(
                controller: _range,
                keyPrefix: 'plan_range',
                error: _rangeError,
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _pickDay(isStart: true),
                      child: Text(
                        '시작: ${StudyDateUtils.isoFromDayIndex(_startDay)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _pickDay(isStart: false),
                      child: Text(
                        '기한: ${StudyDateUtils.isoFromDayIndex(_endDay)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            if (_kind == '시간식') ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('plan_hours'),
                      controller: _hoursCtrl,
                      maxLines: 1,
                      decoration: const InputDecoration(
                        labelText: '시간 양',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('plan_repeat'),
                      controller: _repeatCtrl,
                      maxLines: 1,
                      decoration: const InputDecoration(
                        labelText: '반복',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (_kind == '해야 하는 것') ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('plan_total'),
                      controller: _totalCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      maxLines: 1,
                      decoration: const InputDecoration(
                        labelText: '분량',
                        hintText: '예: 6',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('plan_unit'),
                      controller: _unitCtrl,
                      maxLines: 1,
                      decoration: const InputDecoration(
                        labelText: '단위',
                        hintText: '예: 단원',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  '복습 사이클 연결 (이해·암기 개념 계획)',
                  style: TextStyle(fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                value: _connectReviewCycle,
                onChanged: (v) => setState(() => _connectReviewCycle = v),
              ),
            ],
          ],
        ),
      );
    }

    if (widget.spec.type == 'record') {
      final candidateBars = st.bars
          .where(
            (b) =>
                _startDay >= b.startDay &&
                _startDay <= b.endDay &&
                st.isPickableNode(b.laneId),
          )
          .toList();
      return CustomInputScaffold(
        title: '기록 입력',
        saveEnabled: _laneId != null && _rangeError == null,
        leadText:
            '${StudyDateUtils.formatMonthDayWeek(_startDay)}에 한 일을 남겨요. 시간을 빼면 무시간 "한 일"로 남아요.',
        onExit: _handleExit,
        onSave: _handleSave,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: candidateBars.any((b) => b.id == _selectedBarId)
                  ? _selectedBarId
                  : null,
              decoration: const InputDecoration(
                labelText: '어떤 계획을 했나요',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('계획 없이 영역만')),
                for (final b in candidateBars)
                  DropdownMenuItem(value: b.id, child: Text(b.title)),
              ],
              onChanged: (v) => setState(() {
                _selectedBarId = v;
                if (v != null) {
                  final b = candidateBars.firstWhere((x) => x.id == v);
                  _laneId = b.laneId;
                }
              }),
            ),
            const SizedBox(height: 14),
            if (_selectedBarId == null) ...[
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _laneId,
                decoration: const InputDecoration(
                  labelText: '영역 (1층)',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final l in st.lanes)
                    if (st.isPickableNode(l.id) || l.id == _laneId)
                      DropdownMenuItem(value: l.id, child: Text(l.path)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _laneId = v);
                },
              ),
              const SizedBox(height: 14),
            ],
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: '내용',
                hintText: '예: 미적분 인강 34강',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                '시간 없이 "한 일"로만 남기기',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              value: _isUntimedDid,
              onChanged: (v) => setState(() => _isUntimedDid = v),
            ),
            if (!_isUntimedDid) ...[
              const SizedBox(height: 8),
              DateTimeRangeFields(
                controller: _range,
                keyPrefix: 'record_range',
                error: _rangeError,
                warning: _recordWarning,
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _amountCtrl,
              decoration: const InputDecoration(
                labelText: '진도 양 (선택)',
                hintText: '예: +2강',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      );
    }

    // template
    return CustomInputScaffold(
      title: '기간 템플릿 추가',
      leadText: '반복되는 한 주의 틀이에요. 미래에만 적용돼요.',
      onExit: _handleExit,
      onSave: _handleSave,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _tplNameCtrl,
            decoration: const InputDecoration(
              labelText: '이름',
              hintText: '예: 계절학기',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('tpl_start'),
                  onPressed: () => _pickDay(isStart: true),
                  child: Text(
                    '시작: ${StudyDateUtils.isoFromDayIndex(_startDay)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('tpl_end'),
                  onPressed: () => _pickDay(isStart: false),
                  child: Text(
                    '끝: ${StudyDateUtils.isoFromDayIndex(_endDay)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '한 주',
            maxLines: 1,
            style: TextStyle(fontSize: 13, color: c.mute),
          ),
          const SizedBox(height: 6),
          for (final (k, wd) in StudyDateUtils.weekdaysKo.indexed) ...[
            if (k > 0) const SizedBox(height: 6),
            TextField(
              key: ValueKey('tpl_day_$k'),
              controller: _tplDayCtrls[k],
              maxLines: 1,
              decoration: InputDecoration(
                labelText: '$wd요일',
                hintText: '없음 (예: 수업 9–13)',
                isDense: true,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            key: const ValueKey('tpl_note'),
            controller: _tplNoteCtrl,
            maxLines: 1,
            decoration: const InputDecoration(
              labelText: '메모',
              hintText: '예: 공휴일·개교기념일 반영',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}

/// 위젯 테스트용: 플래너 입력 화면(plan | record | reason | template)을 바로 띄운다.
@visibleForTesting
Widget debugPlannerInputScreen(String type, {int? day, String? kind}) =>
    _PlannerInputScreen(
      spec: _ActivePlannerInput(type: type, day: day, defaultKind: kind),
      onClose: () {},
    );
