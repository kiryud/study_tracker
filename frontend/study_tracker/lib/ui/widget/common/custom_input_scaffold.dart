import 'package:flutter/material.dart';
import '../../../core/extensions/context_extensions.dart';
import 'allow_wrap.dart';

/// ver.1.0.1 입력 화면 전용 틀:
/// 메인 앱바와 하단 내비게이션을 숨기고 오른쪽 위에 '나가기'와 '저장'만 있는 작은 커스텀 바 제공
class CustomInputScaffold extends StatelessWidget {
  const CustomInputScaffold({
    super.key,
    required this.title,
    this.leadText,
    required this.onExit,
    required this.onSave,
    this.saveEnabled = true,
    required this.child,
  });

  final String title;
  final String? leadText;
  final VoidCallback onExit;
  final VoidCallback onSave;
  final bool saveEnabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // 안전 영역: 위만 비우고, 본문 스크롤은 좌우·아래 화면 끝까지 그린다.
    // 인셋은 누르는 요소(위 바의 버튼)와 내용의 안쪽 여백으로만 피한다.
    final inset = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        left: false,
        right: false,
        bottom: false,
        child: Column(
          children: [
            Container(
              height: 52,
              padding: EdgeInsets.only(
                left: 12 + inset.left,
                right: 12 + inset.right,
              ),
              decoration: BoxDecoration(
                color: c.bg,
                border: Border(bottom: BorderSide(color: c.line)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: onExit,
                    child: Text('나가기', style: TextStyle(color: c.priText)),
                  ),
                  const SizedBox(width: 6),
                  FilledButton(
                    onPressed: saveEnabled ? onSave : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: c.pri,
                      foregroundColor: c.onPri,
                    ),
                    child: const Text('저장'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  22 + inset.left,
                  20,
                  22 + inset.right,
                  40 + inset.bottom,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 596),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                            letterSpacing: -0.4,
                          ),
                        ),
                        if (leadText != null) ...[
                          const SizedBox(height: 6),
                          AllowWrap(
                            child: Text(
                              leadText!,
                              style: TextStyle(
                                fontSize: 14,
                                color: c.mute,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        child,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
