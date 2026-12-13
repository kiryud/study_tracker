// 기능: 앱 띄우기와 메인 페이지 전환
// 근거: 근거 못 찾음
// 옮기기 전: test/widget_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/main.dart';

void main() {
  testWidgets('대시보드 렌더링 및 5대 메인 페이지 전환 검증 (태블릿 레이아웃)', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
    await tester.pump(const Duration(milliseconds: 100));

    // 1) 초기 진입: 대시보드
    expect(find.text('오늘 공부 시간'), findsOneWidget);
    expect(find.text('일주일 기록'), findsOneWidget);

    // 2) 트래커 이동 (포모도로 휴식 토글 확인)
    await tester.tap(find.text('트래커').first);
    await tester.pump(const Duration(milliseconds: 100));
    // 왼쪽 메뉴의 포모도로 칸(보기 캡슐은 아이콘만)
    expect(find.text('포모도로'), findsOneWidget);
    expect(find.byKey(const ValueKey('pomo_break_toggle')), findsOneWidget);

    // 3) 플래너 이동 (수직 ∞ 보기 및 보기 전환 툴바 확인)
    await tester.tap(find.text('플래너').first);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('∞'), findsOneWidget);
    // 연도 범위는 무한이라 제목에 기간을 적지 않는다(issues_1208 B-1)
    expect(find.textContaining(' ~ 20'), findsNothing);

    // 4) 리마인더 이동 (루틴·복습·투두 확인)
    await tester.tap(find.text('리마인더').first);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('물 2L'), findsOneWidget);

    // 5) 분석 이동 (이번 주 요약 카드 확인)
    await tester.tap(find.text('분석').first);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('우선순위와 실제 노력'), findsOneWidget);
  });
}
