// 버튼이 있는 아래 시트의 공통 틀
import 'package:flutter/material.dart';

import '../../../core/extensions/context_extensions.dart';
import 'allow_wrap.dart';

/// [body]를 [ActionSheet]로 감싼 아래 시트를 연다. 키보드가 올라와도 버튼이
/// 보이도록 높이를 직접 다룬다.
Future<T?> showActionSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  backgroundColor: context.colors.bg,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: builder,
);

/// 제목·설명과 버튼 줄은 고정하고 [children]만 스크롤한다(CLAUDE.md: 내용이
/// 길어져도 버튼이 화면 밖으로 밀리지 않음).
class ActionSheet extends StatelessWidget {
  const ActionSheet({
    super.key,
    required this.title,
    this.description,
    required this.children,
    required this.actions,
  });

  final String title;

  /// 시트 설명(여러 줄 허용)
  final String? description;
  final List<Widget> children;

  /// 오른쪽 끝에 붙는 버튼들
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
              if (description != null) ...[
                const SizedBox(height: 4),
                AllowWrap(
                  child: Text(
                    description!,
                    style: TextStyle(fontSize: 13, color: c.mute, height: 1.45),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  for (final (k, a) in actions.indexed) ...[
                    if (k > 0) const SizedBox(width: 8),
                    Flexible(child: a),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
