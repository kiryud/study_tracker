import 'package:flutter/widgets.dart';

/// 줄바꿈 허용 구역 표시.
///
/// 앱의 글자는 한 줄 + 말줄임이 원칙이다. 이 위젯 안의 글자만 여러 줄을
/// 허용한다(CLAUDE.md 규칙):
/// - 도움말·확인 창의 본문 문장
/// - 사용자가 쓴 긴 글(explain, 메모, 사유)을 보여 주는 칸
/// - 높이가 고정되지 않은 구역의 안내 문장(입력 화면 위 설명, 시트 설명,
///   나에게 맞추기 설명 상자)
/// 여러 줄 입력칸은 글자 위젯이 아니라서 따로 감쌀 필요가 없다.
///
/// overflow 테스트는 이 위젯 밖에서 두 줄 이상 그려진 글자를 실패로 잡는다.
class AllowWrap extends StatelessWidget {
  const AllowWrap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
