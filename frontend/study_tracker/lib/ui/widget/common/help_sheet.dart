import 'package:flutter/material.dart';
import '../../../core/extensions/context_extensions.dart';
import 'action_sheet.dart';
import 'allow_wrap.dart';
import 'help_texts.dart';

Future<void> showScreenHelpSheet(BuildContext context, String helpKey) {
  final lines =
      screenHelpTexts[helpKey] ?? const ['도움말', '현재 보고 있는 화면의 사용 방법을 안내해요.'];
  final title = lines.first;
  final paragraphs = lines.skip(1).toList();

  return showActionSheet<void>(
    context,
    builder: (ctx) {
      final c = ctx.colors;
      return ActionSheet(
        title: title,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('닫기', maxLines: 1),
          ),
        ],
        children: [
          for (final p in paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AllowWrap(
                child: Text(
                  p,
                  style: TextStyle(fontSize: 14, height: 1.55, color: c.mute),
                ),
              ),
            ),
        ],
      );
    },
  );
}
