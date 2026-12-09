// 숫자 입력칸(issues_1208b BE, 숫자 휠 대신). 평소에는 값만 보이고, 누르면
// 지금 값이 든 숫자 키보드 입력이 된다. 입력칸 모양은 설정의 숫자 입력칸
// (테두리 OutlineInputBorder, isDense)과 같고, 고치지 않을 때는 테두리를
// 그리지 않는다. 적는 대로 값을 알린다(창·시트의 저장 버튼을 바로 눌러도
// 적은 값이 들어가게). 0~[maxValue] 밖은 끝 값으로, 칸마다 최소·최대는
// 저장할 때 상태 쪽에서 되돌린다(기존 규칙). 입력을 마치면(완료·포커스
// 잃음) 칸에 되돌린 값을 보이고, 비워 두었으면 원래 값으로 돌아간다.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_text_controller.dart';

/// 설정 줄 오른쪽에 놓는 숫자 입력칸 폭(설정·영역 관리 창·루틴 수량 시트)
const double numberFieldWidth = 96;

class AppNumberField extends StatefulWidget {
  const AppNumberField({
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

  @override
  State<AppNumberField> createState() => _AppNumberFieldState();
}

class _AppNumberFieldState extends State<AppNumberField> {
  late final _ctrl = AppTextEditingController(text: _shown);
  final _focus = FocusNode();

  String get _shown => '${widget.value.clamp(0, AppNumberField.maxValue)}';

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(AppNumberField old) {
    super.didUpdateWidget(old);
    // 고치는 중이 아니면 바깥 값(되돌린 값 포함)을 그대로 보인다
    if (!_focus.hasFocus && _ctrl.text != _shown) _ctrl.text = _shown;
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    _ctrl.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (_focus.hasFocus) {
      // 기존 값을 통째로 골라 두어 바로 덮어 쓸 수 있게
      _ctrl.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _ctrl.text.length,
      );
    } else if (_ctrl.text != _shown) {
      _ctrl.text = _shown;
    }
  }

  /// 적은 값을 알린다(비어 있으면 알리지 않음).
  void _typed(String text) {
    final typed = int.tryParse(text.trim());
    if (typed == null) return;
    final v = typed.clamp(0, AppNumberField.maxValue);
    if (v != widget.value) widget.onChanged(v);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: numberFieldWidth,
      child: TextField(
        controller: _ctrl,
        focusNode: _focus,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        textAlign: TextAlign.end,
        textInputAction: TextInputAction.done,
        maxLines: 1,
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          // 고치지 않을 때는 값만(테두리 자리는 그대로라 누를 때 흔들리지 않음)
          enabledBorder: const OutlineInputBorder(borderSide: BorderSide.none),
          isDense: true,
          suffixText: widget.unit.isEmpty ? null : widget.unit,
        ),
        onChanged: _typed,
        onSubmitted: (_) => _focus.unfocus(),
        onTapOutside: (_) => _focus.unfocus(),
      ),
    );
  }
}
