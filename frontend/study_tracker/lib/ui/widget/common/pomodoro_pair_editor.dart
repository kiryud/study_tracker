import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/extensions/context_extensions.dart';
import '../../../feature/local/provider/app_state_provider.dart';
import '../../../models/pomodoro_color_pair.dart';
import 'app_text_controller.dart';

/// 색 쌍 미리보기 원판: 집중(메인) [mainFraction] + 휴식(서브) 나머지
/// 부채꼴(기본 5/6 : 1/6).
class PomodoroPairPreview extends StatelessWidget {
  const PomodoroPairPreview({
    super.key,
    required this.main,
    required this.sub,
    this.size = 40,
    this.mainFraction = 5 / 6,
  }) : assert(mainFraction >= 0 && mainFraction <= 1);

  final Color main;
  final Color sub;
  final double size;

  /// 원판에서 집중(메인 색)이 차지하는 몫(0~1)
  final double mainFraction;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _PairPreviewPainter(
        main: main,
        sub: sub,
        mainFraction: mainFraction,
      ),
    ),
  );
}

class _PairPreviewPainter extends CustomPainter {
  const _PairPreviewPainter({
    required this.main,
    required this.sub,
    required this.mainFraction,
  });

  final Color main;
  final Color sub;
  final double mainFraction;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    const start = -math.pi / 2;
    final mainSweep = 2 * math.pi * mainFraction;
    canvas.drawArc(rect, start, mainSweep, true, Paint()..color = main);
    canvas.drawArc(
      rect,
      start + mainSweep,
      2 * math.pi - mainSweep,
      true,
      Paint()..color = sub,
    );
  }

  @override
  bool shouldRepaint(_PairPreviewPainter old) =>
      old.main != main || old.sub != sub || old.mainFraction != mainFraction;
}

/// 새 색 쌍 만들기([editing]이 null) 또는 직접 만든 쌍 고치기 창.
/// 저장하면 새 쌍은 바로 선택된다.
Future<void> showPomodoroPairEditor(
  BuildContext context, {
  PomodoroColorPair? editing,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _PomodoroPairEditor(editing: editing),
  );
}

/// 견본 16색
const pomodoroSwatches = <Color>[
  Color(0xFFE53935),
  Color(0xFFD81B60),
  Color(0xFF8E24AA),
  Color(0xFF5E35B1),
  Color(0xFF3949AB),
  Color(0xFF1E88E5),
  Color(0xFF4FC3F7),
  Color(0xFF00ACC1),
  Color(0xFF00897B),
  Color(0xFF43A047),
  Color(0xFF7CB342),
  Color(0xFFC0CA33),
  Color(0xFFF6BF26),
  Color(0xFFFB8C00),
  Color(0xFF6D4C41),
  Color(0xFF546E7A),
];

class _PomodoroPairEditor extends ConsumerStatefulWidget {
  const _PomodoroPairEditor({this.editing});

  final PomodoroColorPair? editing;

  @override
  ConsumerState<_PomodoroPairEditor> createState() =>
      _PomodoroPairEditorState();
}

class _PomodoroPairEditorState extends ConsumerState<_PomodoroPairEditor> {
  late final _nameCtrl = AppTextEditingController(text: widget.editing?.name);
  late final _mainCtrl = AppTextEditingController(
    text: colorToHex(widget.editing?.main ?? pomodoroSwatches[0]),
  );
  late final _subCtrl = AppTextEditingController(
    text: colorToHex(widget.editing?.sub ?? pomodoroSwatches[9]),
  );
  String? _nameError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mainCtrl.dispose();
    _subCtrl.dispose();
    super.dispose();
  }

  Color? get _main => hexToColor(_mainCtrl.text);
  Color? get _sub => hexToColor(_subCtrl.text);

  void _save() {
    final name = _nameCtrl.text.trim();
    final main = _main;
    final sub = _sub;
    if (name.isEmpty) {
      setState(() => _nameError = '이름을 적어 주세요.');
      return;
    }
    if (main == null || sub == null) {
      setState(() {});
      return;
    }
    final n = ref.read(appStateProvider.notifier);
    final editing = widget.editing;
    if (editing == null) {
      n.addPomoPair(name: name, main: main, sub: sub);
    } else {
      n.updatePomoPair(editing.id, name: name, main: main, sub: sub);
    }
    Navigator.of(context).pop();
  }

  Widget _swatch(
    String label,
    TextEditingController ctrl,
    Color sw,
    Color? current,
  ) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: '$label ${colorToHex(sw)}',
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () => setState(() => ctrl.text = colorToHex(sw)),
        child: Container(
          decoration: BoxDecoration(
            color: sw,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: current == sw ? c.ink : Colors.transparent,
              width: 2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _colorSection(String label, TextEditingController ctrl) {
    final c = context.colors;
    final current = hexToColor(ctrl.text);
    final valid = current != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13, color: c.mute),
        ),
        const SizedBox(height: 6),
        // 견본은 8칸 × 2줄 고정 격자. 칸 크기는 폭에 맞춰 줄어든다(최대 26).
        for (var row = 0; row < 2; row++)
          Padding(
            padding: EdgeInsets.only(top: row == 0 ? 0 : 6),
            child: Row(
              children: [
                for (var col = 0; col < 8; col++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: col == 0 ? 0 : 6),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 26),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: _swatch(
                              label,
                              ctrl,
                              pomodoroSwatches[row * 8 + col],
                              current,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
          decoration: InputDecoration(
            labelText: '$label HEX',
            hintText: '#RRGGBB',
            isDense: true,
            border: const OutlineInputBorder(),
            errorText: valid ? null : '#RRGGBB 형식으로 적어 주세요.',
            errorMaxLines: 1,
          ),
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final main = _main;
    final sub = _sub;
    return AlertDialog(
      title: Text(widget.editing == null ? '새 색 쌍' : '색 쌍 고치기'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: '이름',
                isDense: true,
                border: const OutlineInputBorder(),
                errorText: _nameError,
              ),
              onChanged: (_) {
                if (_nameError != null) setState(() => _nameError = null);
              },
            ),
            const SizedBox(height: 14),
            _colorSection('메인 (집중)', _mainCtrl),
            const SizedBox(height: 14),
            _colorSection('서브 (휴식)', _subCtrl),
            const SizedBox(height: 14),
            if (main != null && sub != null)
              Center(
                child: PomodoroPairPreview(main: main, sub: sub, size: 72),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: main != null && sub != null ? _save : null,
          child: const Text('저장'),
        ),
      ],
    );
  }
}
