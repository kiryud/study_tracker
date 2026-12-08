// 공통 휠(issues_1208b AE·AS). 가운데 줄이 고른 값이고 위아래는 흐리다.
// 끝에서 처음으로 이어서 돌고(끌기·관성), 가운데를 누르면 숫자 키보드
// 입력칸이 떠 지금 값을 고쳐 쓴다. 값은 휠이 멈췄을 때 한 번 알린다(도는
// 동안 지나간 값마다 저장하지 않게).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/extensions/context_extensions.dart';
import 'app_text_controller.dart';

class AppWheelPicker extends StatefulWidget {
  const AppWheelPicker({
    super.key,
    required this.values,
    required this.value,
    required this.label,
    required this.onChanged,
    this.loop = true,
    this.typeable = true,
    this.itemExtent = 32,
  }) : assert(values.length > 0, '휠 값이 비어 있음');

  /// 휠에 놓이는 값(위에서 아래 순서)
  final List<int> values;

  /// 지금 값. [values]에 없으면 가장 가까운 값 자리에 놓인다.
  final int value;
  final String Function(int value) label;

  /// 휠이 멈췄을 때(또는 키보드로 고쳤을 때) 고른 값
  final ValueChanged<int> onChanged;

  /// 끝에서 처음으로 이어서 도는지
  final bool loop;

  /// 가운데를 눌러 숫자로 고쳐 쓸 수 있는지
  final bool typeable;
  final double itemExtent;

  /// 가운데 입력칸 키(테스트)
  static const editKey = ValueKey('wheel_edit');

  @override
  State<AppWheelPicker> createState() => _AppWheelPickerState();
}

class _AppWheelPickerState extends State<AppWheelPicker> {
  late final FixedExtentScrollController _ctrl = FixedExtentScrollController(
    initialItem: _indexOf(widget.value),
  );
  AppTextEditingController? _edit;
  final _editFocus = FocusNode();

  int get _n => widget.values.length;

  /// [v]가 놓이는 자리(없으면 가장 가까운 값)
  int _indexOf(int v) {
    var best = 0;
    for (var i = 1; i < _n; i++) {
      if ((widget.values[i] - v).abs() < (widget.values[best] - v).abs()) {
        best = i;
      }
    }
    return best;
  }

  /// 휠 자리(이어 돌면 범위 밖 번호도 나옴) → 값
  int _valueAt(int item) => widget.values[item % _n];

  /// 지금 자리에서 [v]까지 가장 가까운 자리로 옮긴다
  void _jumpTo(int v) {
    if (!_ctrl.hasClients) return;
    final cur = _ctrl.selectedItem;
    final target = _indexOf(v);
    if (!widget.loop) {
      _ctrl.jumpToItem(target);
      return;
    }
    var d = (target - cur % _n) % _n;
    if (d > _n / 2) d -= _n;
    _ctrl.jumpToItem(cur + d);
  }

  @override
  void didUpdateWidget(AppWheelPicker old) {
    super.didUpdateWidget(old);
    if (!_ctrl.hasClients || _ctrl.position.isScrollingNotifier.value) return;
    if (_valueAt(_ctrl.selectedItem) != widget.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _jumpTo(widget.value);
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _edit?.dispose();
    _editFocus.dispose();
    super.dispose();
  }

  void _settled() {
    final v = _valueAt(_ctrl.selectedItem);
    if (v != widget.value) widget.onChanged(v);
  }

  void _startEdit() {
    final text = '${widget.value}';
    setState(() {
      _edit = AppTextEditingController.fromValue(
        TextEditingValue(
          text: text,
          selection: TextSelection(baseOffset: 0, extentOffset: text.length),
        ),
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _editFocus.requestFocus();
    });
  }

  /// 키보드로 적은 값: 휠 범위(가장 작은 값~가장 큰 값) 밖이면 끝 값으로
  void _commitEdit() {
    final e = _edit;
    if (e == null) return;
    final typed = int.tryParse(e.text.trim());
    setState(() => _edit = null);
    e.dispose();
    if (typed == null) return;
    final lo = widget.values.reduce((a, b) => a < b ? a : b);
    final hi = widget.values.reduce((a, b) => a > b ? a : b);
    final v = _valueAt(_indexOf(typed.clamp(lo, hi)));
    _jumpTo(v);
    if (v != widget.value) widget.onChanged(v);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ext = widget.itemExtent;
    final children = [
      for (final v in widget.values)
        Center(
          child: Text(
            widget.label(v),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 16, color: c.ink),
          ),
        ),
    ];
    return LayoutBuilder(
      builder: (context, cons) {
        final h = cons.maxHeight.isFinite ? cons.maxHeight : ext * 3;
        final band = Rect.fromLTWH(0, (h - ext) / 2, cons.maxWidth, ext);
        return SizedBox(
          height: h,
          child: Stack(
            children: [
              // 가운데 줄(고른 값) 바탕
              Positioned.fromRect(
                rect: band,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.surf2,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTapUp: widget.typeable && _edit == null
                    ? (d) {
                        if (band.contains(d.localPosition)) _startEdit();
                      }
                    : null,
                child: NotificationListener<ScrollEndNotification>(
                  onNotification: (_) {
                    _settled();
                    return false;
                  },
                  child: ListWheelScrollView.useDelegate(
                    controller: _ctrl,
                    itemExtent: ext,
                    physics: const FixedExtentScrollPhysics(),
                    diameterRatio: 1.6,
                    overAndUnderCenterOpacity: 0.35,
                    childDelegate: widget.loop
                        ? ListWheelChildLoopingListDelegate(children: children)
                        : ListWheelChildListDelegate(children: children),
                  ),
                ),
              ),
              if (_edit case final e?)
                Positioned.fromRect(
                  rect: band,
                  child: TextField(
                    key: AppWheelPicker.editKey,
                    controller: e,
                    focusNode: _editFocus,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textAlign: TextAlign.center,
                    textInputAction: TextInputAction.done,
                    style: TextStyle(fontSize: 16, color: c.ink),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: c.surf,
                      contentPadding: const EdgeInsets.symmetric(vertical: 6),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: c.pri),
                      ),
                    ),
                    onSubmitted: (_) => _commitEdit(),
                    onTapOutside: (_) => _commitEdit(),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// 설정 줄 오른쪽에 놓는 휠 크기(설정·플래너 설정·창이 같이 씀)
const double dayStartWheelWidth = 168;
const double dayStartWheelHeight = 96;
const double numberWheelWidth = 96;

/// 숫자 휠(issues_1208b AS): 0~999를 이어서 돈다. 칸마다 최소·최대는 저장할
/// 때 상태 쪽에서 되돌린다(휠은 범위를 모른다).
class AppNumberWheel extends StatelessWidget {
  const AppNumberWheel({
    super.key,
    required this.value,
    required this.onChanged,
    this.unit = '',
  });

  final int value;
  final ValueChanged<int> onChanged;

  /// 숫자 뒤 단위(분, 번, 일 …)
  final String unit;

  static const maxValue = 999;
  static final _values = [for (var i = 0; i <= maxValue; i++) i];

  @override
  Widget build(BuildContext context) => AppWheelPicker(
    values: _values,
    value: value.clamp(0, maxValue),
    label: (v) => '$v$unit',
    onChanged: onChanged,
  );
}

/// 시각 휠: [오전/오후 | 시(1~12) | 분(0~59)]. 분은 1분 단위.
/// [minuteOfDay]는 0~1439(자정부터 분).
class AppTimeWheel extends StatelessWidget {
  const AppTimeWheel({
    super.key,
    required this.minuteOfDay,
    required this.onChanged,
    this.keyPrefix = 'time',
  }) : assert(minuteOfDay >= 0 && minuteOfDay < 24 * 60, '하루 안의 분');

  final int minuteOfDay;
  final ValueChanged<int> onChanged;

  /// 칸 키: '앞부분_ampm', '앞부분_hour', '앞부분_minute'
  final String keyPrefix;

  static final _hours = [for (var h = 1; h <= 12; h++) h];
  static final _minutes = [for (var m = 0; m < 60; m++) m];

  @override
  Widget build(BuildContext context) {
    final pm = minuteOfDay >= 12 * 60 ? 1 : 0;
    final h12 = (minuteOfDay ~/ 60) % 12;
    final minute = minuteOfDay % 60;
    void emit({int? ampm, int? hour, int? min}) => onChanged(
      (ampm ?? pm) * 12 * 60 +
          ((hour ?? (h12 == 0 ? 12 : h12)) % 12) * 60 +
          (min ?? minute),
    );
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: AppWheelPicker(
            key: ValueKey('${keyPrefix}_ampm'),
            values: const [0, 1],
            value: pm,
            label: (v) => v == 0 ? '오전' : '오후',
            loop: false,
            typeable: false,
            onChanged: (v) => emit(ampm: v),
          ),
        ),
        Expanded(
          flex: 3,
          child: AppWheelPicker(
            key: ValueKey('${keyPrefix}_hour'),
            values: _hours,
            value: h12 == 0 ? 12 : h12,
            label: (v) => '$v',
            onChanged: (v) => emit(hour: v),
          ),
        ),
        Expanded(
          flex: 3,
          child: AppWheelPicker(
            key: ValueKey('${keyPrefix}_minute'),
            values: _minutes,
            value: minute,
            label: (v) => v.toString().padLeft(2, '0'),
            onChanged: (v) => emit(min: v),
          ),
        ),
      ],
    );
  }
}
