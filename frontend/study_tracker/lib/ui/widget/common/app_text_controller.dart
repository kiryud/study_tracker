import 'package:flutter/material.dart';

/// 앱의 모든 입력칸이 쓰는 글자 컨트롤러(issues_1208b AF).
///
/// 한글을 조합하는 동안(IME composing 구간) 기본 컨트롤러는 그 구간에
/// 밑줄을 그린다. 여기서는 그리기만 조합 표시 없이 하고, 조합 자체(IME
/// 입력·글자 확정·커서)는 그대로 둔다.
class AppTextEditingController extends TextEditingController {
  AppTextEditingController({super.text});

  AppTextEditingController.fromValue(super.value) : super.fromValue();

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) =>
      super.buildTextSpan(context: context, style: style, withComposing: false);
}

/// 처음 값만 받는 입력칸(예전 `initialValue`)이 [AppTextEditingController]를
/// 쓰도록 컨트롤러를 만들어 쥐고, 사라질 때 정리한다.
class AppTextControllerHost extends StatefulWidget {
  const AppTextControllerHost({
    super.key,
    required this.initialValue,
    required this.builder,
  });

  final String initialValue;
  final Widget Function(BuildContext context, TextEditingController controller)
  builder;

  @override
  State<AppTextControllerHost> createState() => _AppTextControllerHostState();
}

class _AppTextControllerHostState extends State<AppTextControllerHost> {
  late final _ctrl = AppTextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _ctrl);
}
