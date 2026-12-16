import 'package:flutter/widgets.dart';

/// I/O(서버 요청, 파일 읽기·쓰기, 내보내기·가져오기, DB 교체 등)를 기다리는
/// 동안 그 화면의 실행 버튼을 잠그는 공통 패턴(decisions.md 2026-12-16 버튼:
/// "모든 버튼은 I/O 중에 잠겨야 한다").
///
/// 쓰는 법: 화면의 State에 섞고, I/O를 기다리는 처리 함수는 [runLocked]로
/// 감싸고, 그 화면의 실행 버튼은 모두 `onPressed: unlessBusy(처리)`로 단다.
/// 잠긴 동안 버튼은 비활성(null)이 되고, 다시 불려도 아무 일도 하지 않는다.
mixin IoLock<T extends StatefulWidget> on State<T> {
  bool _ioBusy = false;

  /// 지금 I/O를 기다리는 중
  bool get ioBusy => _ioBusy;

  /// [run]이 끝날 때까지 잠근다. 이미 잠겨 있으면 [run]을 부르지 않는다.
  /// [run]이 예외로 끝나도 잠금은 풀린다.
  Future<void> runLocked(Future<void> Function() run) async {
    if (_ioBusy) return;
    setState(() => _ioBusy = true);
    try {
      await run();
    } finally {
      if (mounted) setState(() => _ioBusy = false);
    }
  }

  /// 버튼의 onPressed·onTap에 넣는다: 잠긴 동안은 null(비활성)
  VoidCallback? unlessBusy(VoidCallback? action) => _ioBusy ? null : action;
}
