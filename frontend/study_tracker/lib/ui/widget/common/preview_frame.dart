import 'package:flutter/material.dart';

import '../../../core/extensions/context_extensions.dart';

/// 미리보기 안에서 그려지고 있음을 아래 위젯에 알린다. 처음 사용 안내처럼
/// 실제 화면에서만 떠야 하는 것은 이 안에서 뜨지 않는다.
class PreviewScope extends InheritedWidget {
  const PreviewScope({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PreviewScope>() != null;

  @override
  bool updateShouldNotify(PreviewScope oldWidget) => false;
}

/// 실제 위젯을 [width] × [height] 창에 그린 뒤 칸에 맞춰 줄여 보여 주는 장식 틀
/// (나에게 맞추기 미리보기, issues_1208 O-7). 누를 수 없고(포인터·접근성
/// 제외) 움직임도 멈춘다. 안의 위젯은 이 크기를 창 크기로 알고 배치한다.
/// [height]가 없으면 높이는 안의 위젯 높이(목록처럼 줄 수만큼 자라는 것).
class PreviewFrame extends StatelessWidget {
  const PreviewFrame({
    super.key,
    required this.width,
    this.height,
    required this.child,
    this.background,
  });

  final double width;
  final double? height;
  final Widget child;

  /// 미리보기 바탕색(없으면 앱 바탕색)
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: FittedBox(
        child: SizedBox(
          width: width,
          height: height,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: TickerMode(
                enabled: false,
                child: PreviewScope(
                  child: MediaQuery(
                    data: mq.copyWith(
                      // 높이를 안 정했으면 창 높이는 폭과 같다고 알린다
                      size: Size(width, height ?? width),
                      padding: EdgeInsets.zero,
                      viewPadding: EdgeInsets.zero,
                      viewInsets: EdgeInsets.zero,
                    ),
                    child: BodyWidthScope(
                      width: width,
                      child: Material(
                        color: background ?? context.colors.bg,
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
