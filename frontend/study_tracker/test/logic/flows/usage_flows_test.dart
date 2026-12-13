// 기능: 사용 흐름 F1~F10을 위젯 테스트 실행기로 돌리는 입구(선언은 integration_test/flows_1210.dart)
// 근거: 근거 못 찾음
// 옮기기 전: test/flows/flows_1210_test.dart
//
// 옮기기 전 머리말:
// integration_test/flows_1210.dart의 사용 흐름을 위젯 테스트 실행기로 돌린다
// (기기 없이, 테스트용 저장소로). 결과: spec/flow_test_1210.jsonl
import '../../../integration_test/flows_1210.dart';

void main() => flowsMain();
