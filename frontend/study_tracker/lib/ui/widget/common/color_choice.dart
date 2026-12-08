import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../models/pomodoro_color_pair.dart';
import 'app_text_controller.dart';
import 'chip_row.dart';

/// 영역·노드 색 고르기 한 줄(issues_1208b AG-2): 팔레트([AppColors.areaPaletteHex])
/// 한 줄(넘치면 가로 스크롤) + 끝에 따로 자유 색 버튼. 고른 칸은 프라임 배경.
/// [onPick]이 null이면 누를 수 없다.
class ColorChoiceRow extends StatelessWidget {
  const ColorChoiceRow({
    super.key,
    required this.selectedHex,
    required this.onPick,
    this.keyPrefix = 'color',
  });

  /// 지금 색(#RRGGBB). 팔레트에 없으면 자유 색 버튼이 골라진 것으로 보인다.
  final String? selectedHex;
  final ValueChanged<String>? onPick;

  /// 칸 키 앞부분: 팔레트 칸은 '앞부분_번호', 자유 색 버튼은 '앞부분_free'
  final String keyPrefix;

  /// 누를 수 있는 칸 크기
  static const double cell = 40;

  bool _same(String a, String? b) => a.toUpperCase() == b?.toUpperCase();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const palette = AppColors.areaPaletteHex;
    final free =
        selectedHex != null && !palette.any((h) => _same(h, selectedHex));
    Widget box({
      required Key key,
      required bool selected,
      String? tooltip,
      required VoidCallback? onTap,
      required Widget child,
    }) {
      final cellBox = InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: cell,
          height: cell,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.pri : null,
            borderRadius: BorderRadius.circular(10),
          ),
          child: child,
        ),
      );
      return tooltip == null
          ? cellBox
          : Tooltip(message: tooltip, child: cellBox);
    }

    Widget dot(Color color, bool selected) => Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: selected ? Border.all(color: c.onPri, width: 2) : null,
      ),
    );
    return Row(
      children: [
        Expanded(
          child: ChipRow(
            spacing: 2,
            children: [
              for (final (i, h) in palette.indexed)
                box(
                  key: ValueKey('${keyPrefix}_$i'),
                  selected: _same(h, selectedHex),
                  onTap: onPick == null ? null : () => onPick!(h),
                  child: dot(AppColors.parseHex(h), _same(h, selectedHex)),
                ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        box(
          key: ValueKey('${keyPrefix}_free'),
          selected: free,
          tooltip: '색 직접 고르기',
          onTap: onPick == null
              ? null
              : () async {
                  final h = await showFreeColorDialog(
                    context,
                    initialHex: selectedHex,
                  );
                  if (h != null) onPick!(h);
                },
          child: Icon(
            LucideIcons.pipette,
            size: 18,
            color: free ? c.onPri : c.mute,
          ),
        ),
      ],
    );
  }
}

/// 자유 색: #RRGGBB를 적어 고른다. 취소하면 null.
Future<String?> showFreeColorDialog(
  BuildContext context, {
  String? initialHex,
}) => showDialog<String>(
  context: context,
  builder: (_) => _FreeColorDialog(initialHex: initialHex),
);

class _FreeColorDialog extends StatefulWidget {
  const _FreeColorDialog({this.initialHex});

  final String? initialHex;

  @override
  State<_FreeColorDialog> createState() => _FreeColorDialogState();
}

class _FreeColorDialogState extends State<_FreeColorDialog> {
  late final _ctrl = AppTextEditingController(text: widget.initialHex ?? '');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = hexToColor(_ctrl.text);
    return AlertDialog(
      title: const Text(
        '색 직접 고르기',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      content: SingleChildScrollView(
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: color ?? c.surf2,
                shape: BoxShape.circle,
                border: Border.all(color: c.line),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                key: const ValueKey('color_free_hex'),
                controller: _ctrl,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'HEX',
                  hintText: '#RRGGBB',
                  isDense: true,
                  border: const OutlineInputBorder(),
                  errorText: _ctrl.text.isEmpty || color != null
                      ? null
                      : '#RRGGBB 형식으로 적어 주세요.',
                  errorMaxLines: 1,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('취소', maxLines: 1),
        ),
        FilledButton(
          key: const ValueKey('color_free_ok'),
          onPressed: color == null
              ? null
              : () => Navigator.of(context).pop(colorToHex(color)),
          child: const Text('확인', maxLines: 1),
        ),
      ],
    );
  }
}

/// 색 고르기 창(하위 노드 색 점, 빨간 날 직접 고른 색). 칸을 누르면 그 색으로
/// 닫힌다.
Future<String?> showColorChoiceDialog(
  BuildContext context, {
  required String title,
  required String selectedHex,
  String keyPrefix = 'color_choice',
}) => showDialog<String>(
  context: context,
  builder: (ctx) => AlertDialog(
    title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
    content: SizedBox(
      width: 360,
      child: ColorChoiceRow(
        keyPrefix: keyPrefix,
        selectedHex: selectedHex,
        onPick: (h) => Navigator.of(ctx).pop(h),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(ctx).pop(),
        child: const Text('닫기', maxLines: 1),
      ),
    ],
  ),
);
