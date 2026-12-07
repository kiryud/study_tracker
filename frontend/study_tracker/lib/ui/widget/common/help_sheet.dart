import 'package:flutter/material.dart';
import '../../../core/extensions/context_extensions.dart';
import 'allow_wrap.dart';
import 'help_texts.dart';

Future<void> showScreenHelpSheet(BuildContext context, String helpKey) {
  final lines =
      screenHelpTexts[helpKey] ?? const ['도움말', '현재 보고 있는 화면의 사용 방법을 안내해요.'];
  final title = lines.first;
  final paragraphs = lines.skip(1).toList();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final c = ctx.colors;
      // 글이 길거나 글자 배율이 크면 시트 안에서 스크롤한다.
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: c.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 10),
              for (final p in paragraphs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AllowWrap(
                    child: Text(
                      p,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.55,
                        color: c.mute,
                      ),
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('닫기'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
