import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../../core/extensions/context_extensions.dart';
import 'allow_wrap.dart';
import 'input_host.dart';
import 'preview_frame.dart';

/// 입력 화면 공통 틀: 내용 스크롤과 아래에 고정한 [취소][저장] 줄.
/// 셸 안에서 열리면 셸의 입력 화면 자리([InputHost])에 자기를 올려,
/// 셸 앱 바 제목이 [title]이 되고 하위 탭 줄이 숨고, 내비로 나갈 때 손댄
/// 내용이 있으면 확인한다(issues_1208 Y). 그때 본문에는 큰 제목을 다시 쓰지
/// 않는다.
class CustomInputScaffold extends StatefulWidget {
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
  State<CustomInputScaffold> createState() => _CustomInputScaffoldState();
}

class _CustomInputScaffoldState extends State<CustomInputScaffold> {
  /// 셸의 입력 화면 자리와 거기 올린 이 화면(셸 밖·미리보기면 null)
  InputHost? _host;
  OpenInput? _open;

  /// 누르기와 끌기(스크롤)를 가르는 눌린 자리
  Offset? _downAt;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_host != null || PreviewScope.of(context)) return;
    final host = InputHostScope.maybeOf(context);
    if (host == null) return;
    final open = OpenInput(title: widget.title, discard: widget.onExit);
    host.register(open);
    _host = host;
    _open = open;
  }

  @override
  void didUpdateWidget(CustomInputScaffold old) {
    super.didUpdateWidget(old);
    final open = _open;
    if (open == null) return;
    open.discard = widget.onExit;
    _host!.update(open, widget.title);
  }

  @override
  void dispose() {
    if (_open case final open?) _host!.unregister(open);
    super.dispose();
  }

  void _touch() {
    if (_open case final open?) _host!.touch(open);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final widget = this.widget;
    // 셸 안이면 제목은 앱 바에 한 번만(본문 큰 제목 없음)
    final hosted = _open != null;
    // 안전 영역: 위만 비우고, 본문 스크롤은 좌우 화면 끝까지 그린다.
    // 인셋은 누르는 요소(아래 버튼 줄)와 내용의 안쪽 여백으로만 피한다.
    final inset = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: c.bg,
      // 셸 안이면 셸이 이미 키보드만큼 줄였다(두 번 줄이지 않게)
      resizeToAvoidBottomInset: !hosted,
      body: SafeArea(
        left: false,
        right: false,
        bottom: false,
        child: Column(
          children: [
            Expanded(
              // 입력 칸을 누르거나 글자를 치면 '손댐'(나갈 때 확인). 끌기
              // (스크롤)는 손댐이 아니다.
              child: Listener(
                onPointerDown: (e) => _downAt = e.position,
                onPointerUp: (e) {
                  final down = _downAt;
                  _downAt = null;
                  if (down != null &&
                      (e.position - down).distance < kTouchSlop) {
                    _touch();
                  }
                },
                child: Focus(
                  canRequestFocus: false,
                  skipTraversal: true,
                  onKeyEvent: (_, _) {
                    _touch();
                    return KeyEventResult.ignored;
                  },
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      22 + inset.left,
                      20,
                      22 + inset.right,
                      24,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 596),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!hosted)
                              Text(
                                widget.title,
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: c.ink,
                                  letterSpacing: -0.4,
                                ),
                              ),
                            if (widget.leadText case final lead?) ...[
                              if (!hosted) const SizedBox(height: 6),
                              AllowWrap(
                                child: Text(
                                  lead,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: c.mute,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                            if (!hosted || widget.leadText != null)
                              const SizedBox(height: 20),
                            widget.child,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // 버튼은 아래에 고정(내용만 스크롤). 키보드가 올라오면 키보드 위,
            // 아래 제스처 바(인셋)는 피한다.
            Container(
              key: const ValueKey('input_buttons'),
              padding: EdgeInsets.fromLTRB(
                16 + inset.left,
                10,
                16 + inset.right,
                10 + inset.bottom,
              ),
              decoration: BoxDecoration(
                color: c.bg,
                border: Border(top: BorderSide(color: c.line)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    key: const ValueKey('input_cancel'),
                    onPressed: widget.onExit,
                    child: Text(
                      '취소',
                      maxLines: 1,
                      style: TextStyle(color: c.priText),
                    ),
                  ),
                  const SizedBox(width: 6),
                  FilledButton(
                    key: const ValueKey('input_save'),
                    onPressed: widget.saveEnabled ? widget.onSave : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: c.pri,
                      foregroundColor: c.onPri,
                    ),
                    child: const Text('저장', maxLines: 1),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
