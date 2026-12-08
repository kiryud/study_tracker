// 입력 화면 자리(issues_1208 Y). 셸(HomePage)이 하나 갖고, 그 안에서 열린
// 입력 화면([CustomInputScaffold])이 여기에 자기를 올린다. 셸은 이것을 보고
// 앱 바 제목을 입력 화면 이름으로, 하위 탭 줄을 숨기고, 내비로 나갈 때
// 작성 중인 내용을 버릴지 묻는다. 나가기 판단은 [InputHost.leave] 한 곳에서.
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'allow_wrap.dart';

/// 열린 입력 화면 하나
class OpenInput {
  OpenInput({required this.title, required this.discard});

  String title;

  /// 입력을 버리고 닫기(입력 화면의 나가기와 같음)
  VoidCallback discard;

  /// 사용자가 입력 칸을 눌렀거나 글자를 쳤는가. 아무것도 안 했으면 확인
  /// 없이 나간다.
  bool touched = false;
}

class InputHost extends ChangeNotifier {
  OpenInput? _open;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// 지금 열린 입력 화면(없으면 null)
  OpenInput? get open => _open;

  void register(OpenInput input) {
    _open = input;
    _notifyLater();
  }

  void unregister(OpenInput input) {
    if (!identical(_open, input)) return;
    _open = null;
    _notifyLater();
  }

  void update(OpenInput input, String title) {
    if (!identical(_open, input) || input.title == title) return;
    input.title = title;
    _notifyLater();
  }

  void touch(OpenInput input) => input.touched = true;

  /// 위젯을 만들고 버리는 도중에 알리면 셸을 그 프레임 안에서 다시 그리게
  /// 되므로, 프레임이 끝난 뒤 알린다.
  void _notifyLater() {
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.idle ||
        phase == SchedulerPhase.postFrameCallbacks) {
      notifyListeners();
    } else {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) notifyListeners();
      });
    }
  }

  /// 입력 화면이 열린 채 내비 등으로 나가려 할 때. 열린 것이 없거나 손대지
  /// 않았으면 버리고 바로 true, 손댔으면 확인 창에서 [나가기]일 때만 버리고
  /// true. [계속 작성]이면 false(입력 화면 그대로).
  Future<bool> leave(BuildContext context) async {
    final input = _open;
    if (input == null) return true;
    if (input.touched) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: const AllowWrap(child: Text('작성 중인 내용이 저장되지 않아요. 나갈까요?')),
          actions: [
            TextButton(
              key: const ValueKey('input_leave_stay'),
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('계속 작성', maxLines: 1),
            ),
            FilledButton(
              key: const ValueKey('input_leave_go'),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('나가기', maxLines: 1),
            ),
          ],
        ),
      );
      if (ok != true) return false;
    }
    // 확인 창이 떠 있는 동안 입력 화면이 스스로 닫혔으면 버릴 것이 없다
    if (identical(_open, input)) input.discard();
    return true;
  }
}

/// 셸이 아래에 내려 주는 [InputHost]
class InputHostScope extends InheritedNotifier<InputHost> {
  const InputHostScope({
    super.key,
    required InputHost host,
    required super.child,
  }) : super(notifier: host);

  /// 듣지 않고 찾기(입력 화면이 자기를 올릴 때)
  static InputHost? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<InputHostScope>()?.notifier;
}
