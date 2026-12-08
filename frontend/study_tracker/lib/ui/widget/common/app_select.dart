// 하나 고르기 펼침 목록(issues_1208b AJ). DropdownButton 대신 쓴다. 펼친
// 목록의 고른 항목만 프라임 바탕 + 흰 글자이고, 체크·굵은 글씨·회색 겹침은
// 없다([SelectionStyle.menuItem]).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/extensions/context_extensions.dart';
import '../../../app/theme/selection_style.dart';

class AppSelect<T> extends StatefulWidget {
  const AppSelect({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.label,
    this.expand = false,
    this.underline = true,
    this.alignEnd = false,
  });

  /// 지금 고른 값(목록에 없으면 빈 칸으로 보인다)
  final T value;

  /// (값, 보일 이름)
  final List<(T, String)> items;
  final ValueChanged<T> onChanged;

  /// 있으면 테두리 입력칸 모양(위에 이름), 없으면 글자 + 밑줄 모양
  final String? label;

  /// 받은 폭을 다 쓴다(입력칸 모양은 늘 다 씀)
  final bool expand;

  /// 글자 모양일 때 밑줄
  final bool underline;

  /// 글자 모양일 때 글자를 오른쪽 끝에
  final bool alignEnd;

  @override
  State<AppSelect<T>> createState() => _AppSelectState<T>();
}

class _AppSelectState<T> extends State<AppSelect<T>> {
  /// 펼칠 때 잰 누른 칸 폭(펼친 목록이 이보다 좁지 않게)
  double _anchorW = 0;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final value = w.value;
    final label = w.label;
    final expand = w.expand;
    final alignEnd = w.alignEnd;
    final current =
        w.items.where((e) => e.$1 == value).map((e) => e.$2).firstOrNull ?? '';
    final c = context.colors;
    final screenW = MediaQuery.sizeOf(context).width;
    final maxW = math.max(120.0, screenW - 24);
    return MenuAnchor(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(c.bg),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(vertical: 4),
        ),
        // 펼친 목록 폭: 누른 칸보다 좁지 않게, 화면보다 넓지 않게(긴 이름은 …)
        maximumSize: WidgetStatePropertyAll(Size(maxW, double.infinity)),
      ),
      menuChildren: [
        for (final (v, l) in w.items)
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: math.min(_anchorW, maxW)),
            child: MenuItemButton(
              onPressed: () => w.onChanged(v),
              style: SelectionStyle.menuItem(c, selected: v == value),
              child: Text(l, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
      ],
      builder: (context, menu, _) {
        void toggle() {
          if (menu.isOpen) return menu.close();
          final box = context.findRenderObject() as RenderBox?;
          setState(() => _anchorW = box?.size.width ?? 0);
          menu.open();
        }

        final text = Text(
          current,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: alignEnd ? TextAlign.end : null,
        );
        final arrow = Icon(Icons.arrow_drop_down, color: c.mute);
        if (label != null) {
          return InkWell(
            onTap: toggle,
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: label,
                border: const OutlineInputBorder(),
              ),
              child: Row(
                children: [
                  Expanded(child: text),
                  arrow,
                ],
              ),
            ),
          );
        }
        return InkWell(
          onTap: toggle,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: w.underline
                ? BoxDecoration(
                    border: Border(bottom: BorderSide(color: c.line)),
                  )
                : null,
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: alignEnd
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.start,
              children: [
                if (expand) Expanded(child: text) else Flexible(child: text),
                arrow,
              ],
            ),
          ),
        );
      },
    );
  }
}
