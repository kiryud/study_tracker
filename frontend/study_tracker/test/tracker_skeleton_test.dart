// 트래커 정리 묶음(2026-12-07 지시)
// - 기록 노드별 합계·시간순: 기록 0/1/30개 × 정렬, 마우스 이동에도 오류 없음
// - 셸: 본문은 화면 끝까지, 인셋은 누르는 요소만 피함
// - 공통 골격: 세 칸의 대상 칸·옵션 줄·조작 버튼 위치·크기 같음, 시계가 본문 높이를 채움
// - 결과 창: 가운데 팝업, 버튼 고정(과목 6개·구간 50개), 시험 취소는 기록 없이
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/core/utils/app_clock.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/domain_models.dart';
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_skeleton.dart';
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_visuals.dart';
import 'package:study_tracker/ui/widget/common/nav_tab_bar.dart';

import 'flutter_test_config.dart';

extension on AppStateNotifier {
  // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
  void setForTest(AppState s) => state = s;
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<(AppStateNotifier, AppState Function())> _launch(
  WidgetTester t, {
  Size size = const Size(390, 844),
  FakeViewPadding padding = FakeViewPadding.zero,
  TrackerSubTab sub = TrackerSubTab.pomo,
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.view.padding = padding;
  t.view.viewPadding = padding;
  addTearDown(t.view.reset);
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  await _settle(t);
  final c = ProviderScope.containerOf(t.element(find.byType(StudyTrackerApp)));
  final n = c.read(appStateProvider.notifier);
  n.selectMainTab(.tracker);
  n.setTrackerSubTab(sub);
  n.setPomoView(.dial);
  await _settle(t);
  return (n, () => c.read(appStateProvider));
}

Future<void> _teardown(WidgetTester t) async {
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

/// 기록 [count]개: 시드 트리의 노드를 돌아가며, 길이를 다르게
List<TrackerLogEntry> _logs(AppState st, int count) {
  final ids = [for (final n in st.nodes) n.id];
  final now = st.nowEpochMs;
  return [
    for (var i = 0; i < count; i++)
      TrackerLogEntry(
        id: 'test_log_$i',
        startMs: now - (i + 1) * 3600000,
        endMs: now - (i + 1) * 3600000 + (i % 7 + 1) * 600000,
        nodeId: ids.isEmpty ? null : ids[i % ids.length],
        isExam: i % 5 == 4,
      ),
  ];
}

/// 마우스를 화면 위로 격자 모양으로 지나가게 한다
Future<void> _sweepMouse(WidgetTester t, Size size) async {
  final g = await t.createGesture(kind: PointerDeviceKind.mouse);
  await g.addPointer(location: Offset.zero);
  for (var y = 8.0; y < size.height; y += 37) {
    for (var x = 8.0; x < size.width; x += 53) {
      await g.moveTo(Offset(x, y));
    }
    await t.pump();
  }
  await g.removePointer();
}

Rect _rect(WidgetTester t, Key key) => t.getRect(find.byKey(key));

void main() {
  group('트래커 기록: 노드별 합계·시간순, 기록 0/1/30개, 정렬, 마우스 이동', () {
    const timeSorts = ['최근 순', '오래된 순', '긴 순'];
    for (final count in [0, 1, 30]) {
      for (final sort in timeSorts) {
        testWidgets('기록 $count개 · 시간순 $sort → 노드별 합계(많은 순·적은 순)', (t) async {
          const size = Size(1280, 800);
          final (n, st) = await _launch(t, size: size, sub: TrackerSubTab.log);
          n.setForTest(st().copyWith(trackerLogs: _logs(st(), count)));
          await _settle(t);

          // 시간순 정렬 고르기
          await t.tap(find.byKey(const ValueKey('log_sort')));
          await _settle(t);
          await t.tap(find.text(sort).last);
          await _settle(t);
          await _sweepMouse(t, size);

          // 노드별 합계로(긴 순은 많은 순이 됨)
          await t.tap(find.text('노드별 합계'));
          await _settle(t);
          await _sweepMouse(t, size);
          for (final nodeSort in ['적은 순', '많은 순']) {
            await t.tap(find.byKey(const ValueKey('log_sort')));
            await _settle(t);
            await t.tap(find.text(nodeSort).last);
            await _settle(t);
            await _sweepMouse(t, size);
          }
          expect(t.takeException(), isNull);
          await _teardown(t);
        });
      }
    }
  });

  group('안전 영역: 아래 인셋 21·왼쪽 인셋 47', () {
    const size = Size(780, 360);
    const pad = FakeViewPadding(bottom: 21, left: 47);

    testWidgets('780x360: 시계 칸 위·아래 여백 같고 본문은 화면 아래 끝까지, 레일은 왼쪽 인셋 밖', (
      t,
    ) async {
      await _launch(t, size: size, padding: pad);
      final body = t.getRect(find.byType(TrackerSkeleton));
      expect(body.bottom, size.height, reason: '본문은 화면 아래 끝까지');
      final disc = t.getRect(find.byType(PomodoroDiscWidget));
      final top = disc.top - body.top;
      final bottom = body.bottom - disc.bottom;
      expect((top - bottom).abs(), lessThanOrEqualTo(1));
      expect(
        t.getRect(find.byKey(const ValueKey('side_nav'))).left,
        greaterThanOrEqualTo(47),
      );
      await _teardown(t);
    });

    testWidgets('780x360: 결과 창 버튼은 아래 인셋 밖', (t) async {
      final (n, _) = await _launch(t, size: size, padding: pad);
      n.startOrTogglePauseTimer();
      n.stopActiveTimer();
      await _settle(t);
      final buttons = _rect(t, const ValueKey('stop_result_buttons'));
      expect(buttons.bottom, lessThanOrEqualTo(size.height - 21));
      await _teardown(t);
    });

    testWidgets('390x844(아래 인셋 34): 하단 내비는 인셋 밖, 배경은 끝까지', (t) async {
      await _launch(
        t,
        size: const Size(390, 844),
        padding: const FakeViewPadding(bottom: 34),
      );
      final nav = t.getRect(find.byType(NavTabBar));
      expect(nav.bottom, lessThanOrEqualTo(844 - 34));
      await _teardown(t);
    });
  });

  group('공통 골격: 세 칸의 자리 같음', () {
    const slots = [
      TrackerSkeleton.targetKey,
      TrackerSkeleton.optionsKey,
      TrackerSkeleton.controlsKey,
      TrackerSkeleton.clockCellKey,
    ];
    for (final size in const [Size(780, 360), Size(844, 390), Size(390, 844)]) {
      final landscape = size.width > size.height;
      testWidgets(
        '${size.width.toInt()}x${size.height.toInt()}: 대상·옵션·조작·시계 칸 위치·크기 같음',
        (t) async {
          final (n, st) = await _launch(t, size: size);
          Map<Key, Rect> rects() => {for (final k in slots) k: _rect(t, k)};
          final pomo = rects();
          for (final sub in [TrackerSubTab.stopwatch, TrackerSubTab.exam]) {
            n.setTrackerSubTab(sub);
            await _settle(t);
            expect(rects(), pomo, reason: '$sub');
          }
          // 시험 진행 중에도 같은 자리, 버튼은 화면 안
          n.startExam(st().selectedExamTemplate!);
          await _settle(t);
          expect(rects(), pomo, reason: '시험 진행 중');
          final screen = Offset.zero & size;
          for (final tip in ['취소', '이 과목 끝내기', '정지']) {
            final r = t.getRect(find.byTooltip(tip));
            expect(
              screen.contains(r.topLeft) && screen.contains(r.bottomRight),
              isTrue,
              reason: tip,
            );
          }
          expect(t.takeException(), isNull);
          await _teardown(t);
        },
      );

      if (landscape) {
        testWidgets(
          '${size.width.toInt()}x${size.height.toInt()}: 눈금 바깥 지름 ≥ 본문 높이 - 16',
          (t) async {
            await _launch(t, size: size);
            final body = t.getRect(find.byType(TrackerSkeleton));
            final disc = t.getRect(find.byType(PomodoroDiscWidget));
            final tick = PomodoroDiscWidget.tickDiameter(
              disc.width,
              fitTicks: true,
            );
            expect(tick, greaterThanOrEqualTo(body.height - 16));
            await _teardown(t);
          },
        );
      }
    }
  });

  group('결과 창: 버튼이 보이고 overflow 없음', () {
    for (final size in const [
      Size(780, 360),
      Size(844, 390),
      Size(390, 844),
      Size(320, 640),
    ]) {
      final name = '${size.width.toInt()}x${size.height.toInt()}';
      void expectButtonsVisible(WidgetTester t) {
        final screen = Offset.zero & size;
        for (final label in ['등록 없이 넘기기', '플래너에 등록']) {
          final r = t.getRect(find.text(label));
          expect(screen.contains(r.center), isTrue, reason: label);
          // 버튼 위에 다른 것이 덮이지 않음
          expect(
            t
                .hitTestOnBinding(r.center)
                .path
                .any((e) => e.target == t.renderObject(find.text(label))),
            isTrue,
            reason: '$label 눌림',
          );
        }
      }

      for (final full in [false, true]) {
        testWidgets('$name: 시험 과목 6개${full ? '(모두 끝까지 씀)' : '(바로 멈춤)'}', (
          t,
        ) async {
          final (n, st) = await _launch(t, size: size, sub: TrackerSubTab.exam);
          final tpl = st().examTemplates.firstWhere(
            (x) => x.testOnlyItems.length >= 6,
          );
          n.startExam(tpl);
          if (full) {
            // 시험 시간이 다 지남: 과목마다 쓴 시간이 다 채워진 결과 창
            final total = tpl.items.fold<int>(0, (a, i) => a + i.durationMs);
            final end = AppClock.nowMs() + total;
            AppClock.nowMs = () => end;
            addTearDown(() => resetTestClock());
            n.refreshClock();
          } else {
            n.stopEntireExam();
          }
          await _settle(t);
          expect(
            find.byKey(const ValueKey('stop_result_dialog')),
            findsOneWidget,
          );
          expectButtonsVisible(t);
          expect(t.takeException(), isNull);
          await _teardown(t);
        });
      }

      testWidgets('$name: 스톱워치 구간 50개', (t) async {
        final (n, _) = await _launch(
          t,
          size: size,
          sub: TrackerSubTab.stopwatch,
        );
        n.startOrTogglePauseTimer();
        for (var i = 0; i < 50; i++) {
          n.recordStopwatchLap();
        }
        n.stopActiveTimer();
        await _settle(t);
        expectButtonsVisible(t);
        // 끝까지 스크롤해도 버튼 자리 그대로
        final before = _rect(t, const ValueKey('stop_result_buttons'));
        await t.drag(
          find.byKey(const ValueKey('stop_result_scroll')),
          const Offset(0, -5000),
        );
        await _settle(t);
        expect(_rect(t, const ValueKey('stop_result_buttons')), before);
        expectButtonsVisible(t);
        expect(t.takeException(), isNull);
        await _teardown(t);
      });
    }
  });

  group('시험 칸', () {
    testWidgets('취소: 확인 창에서 버리면 기록·결과 창 없이 끝', (t) async {
      final (n, st) = await _launch(t, sub: TrackerSubTab.exam);
      final logsBefore = st().trackerLogs.length;
      // 시작 버튼은 바로 시작하지 않고 시험 고르기 창을 연다
      await t.tap(find.byTooltip('시험 고르기'));
      await _settle(t);
      expect(st().activeExamRun, isNull);
      final first = st().examTemplates.first;
      await t.tap(find.byKey(ValueKey('exam_tpl_${first.id}')));
      await _settle(t);
      expect(st().activeExamRun?.templateId, first.id);
      await t.tap(find.byTooltip('취소'));
      await _settle(t);
      expect(find.text('측정을 버릴까요?'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('discard_confirm')));
      await _settle(t);
      expect(st().activeExamRun, isNull);
      expect(st().pendingStopResult, isNull);
      expect(st().trackerLogs.length, logsBefore);
      await _teardown(t);
    });

    testWidgets('시험 중에도 앱 바는 트래커, 뒤로가기 없음', (t) async {
      final (n, st) = await _launch(t, sub: TrackerSubTab.exam);
      n.startExam(st().selectedExamTemplate!);
      await _settle(t);
      expect(find.text('트래커'), findsWidgets);
      expect(find.text('시험 타이머'), findsNothing);
      expect(find.byTooltip('뒤로'), findsNothing);
      await _teardown(t);
    });

    testWidgets('템플릿 고르기: 종합과 과목별 사이에 구분선과 제목, 고르면 시작', (t) async {
      final (_, st) = await _launch(t, sub: TrackerSubTab.exam);
      await t.tap(find.text('시험 고르기').first);
      await _settle(t);
      final combined = t.getRect(find.text('종합'));
      final divider = t.getRect(find.byKey(const ValueKey('exam_tpl_divider')));
      final single = t.getRect(find.text('과목별'));
      expect(combined.top, lessThan(divider.top));
      expect(divider.bottom, lessThanOrEqualTo(single.top));
      // 과목별 템플릿을 고르면 그 시험이 시작되고 대상 칸이 바뀜
      final pick = st().examTemplates.firstWhere(
        (x) => x.kind == ExamKind.single,
      );
      await t.tap(find.byKey(ValueKey('exam_tpl_${pick.id}')));
      await _settle(t);
      expect(st().activeExamRun?.templateId, pick.id);
      expect(find.text(pick.name), findsWidgets);
      // 단일 시험: 타임라인·전체 진행 막대 없음
      expect(find.byKey(const ValueKey('exam_timeline')), findsNothing);
      expect(find.byKey(const ValueKey('exam_overall_progress')), findsNothing);
      await _teardown(t);
    });
  });

  group('2026-12-08 트래커', () {
    for (final (size, factor) in const [
      (Size(390, 844), 1.0),
      (Size(780, 360), 1.0),
      (Size(1024, 768), TrackerSkeleton.roomyClockFactor),
      (Size(768, 1024), TrackerSkeleton.roomyClockFactor),
    ]) {
      testWidgets(
        '${size.width.toInt()}x${size.height.toInt()}: 시계는 칸의 $factor',
        (t) async {
          await _launch(t, size: size);
          final cell = _rect(t, TrackerSkeleton.clockCellKey);
          final disc = t.getRect(find.byType(PomodoroDiscWidget));
          // 세로는 좌우 16, 가로는 사방 8 여백 안의 짧은 변
          final pad = size.width > size.height ? 16.0 : 32.0;
          final side = size.width > size.height
              ? (cell.width - pad < cell.height - pad
                    ? cell.width - pad
                    : cell.height - pad)
              : (cell.width - pad < cell.height
                    ? cell.width - pad
                    : cell.height);
          expect(disc.width, closeTo(side * factor, 1));
          await _teardown(t);
        },
      );
    }

    testWidgets('목차줄(대상 칸)은 세로·가로 모두 맨 위', (t) async {
      for (final size in const [Size(390, 844), Size(844, 390)]) {
        await _launch(t, size: size);
        final body = t.getRect(find.byType(TrackerSkeleton));
        final target = _rect(t, TrackerSkeleton.targetKey);
        final clock = _rect(t, TrackerSkeleton.clockCellKey);
        expect(target.top - body.top, lessThanOrEqualTo(TrackerSkeleton.pad));
        if (size.width < size.height) {
          expect(target.bottom, lessThanOrEqualTo(clock.top));
        }
        await _teardown(t);
      }
    });

    testWidgets('포모도로 휴식 토글: 켬·끔, 측정 중에는 안 바뀜', (t) async {
      final (n, st) = await _launch(t);
      expect(st().pomoBreak, isTrue);
      // 글자 없이 불 하나: 보기 캡슐이 본문 가운데, 불은 그 바로 왼쪽
      final toggle = find.byKey(const ValueKey('pomo_break_toggle'));
      final capsule = t.getRect(
        find.descendant(
          of: find.byKey(TrackerSkeleton.belowKey),
          matching: find.byType(NavCapsuleBar),
        ),
      );
      final below = t.getRect(find.byKey(TrackerSkeleton.belowKey));
      expect(find.text('휴식'), findsNothing);
      expect(find.byType(Switch), findsNothing);
      expect(
        capsule.center.dx,
        moreOrLessEquals(below.center.dx, epsilon: 0.5),
      );
      expect(t.getRect(toggle).right, lessThan(capsule.left));
      expect(t.getRect(toggle).center.dy, moreOrLessEquals(capsule.center.dy));
      await t.tap(find.byKey(const ValueKey('pomo_break_toggle')));
      await _settle(t);
      expect(st().pomoBreak, isFalse);
      n.startOrTogglePauseTimer();
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('pomo_break_toggle')));
      await _settle(t);
      expect(st().pomoBreak, isFalse);
      await _teardown(t);
    });

    testWidgets('취소 버튼은 뒤로가기 아이콘', (t) async {
      await _launch(t);
      final icon = find.descendant(
        of: find.byTooltip('취소'),
        matching: find.byType(Icon),
      );
      expect(t.widget<Icon>(icon).icon, LucideIcons.arrowLeft);
      await _teardown(t);
    });

    testWidgets('복합 시험: 타임라인(지금 단계 강조)·전체 진행, 막대 = 숫자 폭, 원으로 넘김', (t) async {
      final (n, st) = await _launch(t, sub: TrackerSubTab.exam);
      final tpl = st().examTemplates.firstWhere(
        (x) => x.kind == ExamKind.combined,
      );
      n.startExam(tpl);
      await _settle(t);
      expect(find.byKey(const ValueKey('exam_timeline')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('exam_overall_progress')),
        findsOneWidget,
      );
      for (final (i, item) in tpl.items.indexed) {
        final label = item.isTest
            ? item.subjectName!
            : (item.breakLabel ?? '쉬는 시간');
        expect(
          find.descendant(
            of: find.byKey(ValueKey('exam_timeline_$i')),
            matching: find.text(label),
          ),
          findsOneWidget,
          reason: label,
        );
      }
      final digits = t.getRect(find.byType(DigitalClockDisplay));
      final bar = t.getRect(find.byKey(const ValueKey('exam_progress')));
      expect(bar.width, closeTo(digits.width, 0.5));
      // 다음 단계로 넘어가면 강조가 따라감
      n.advanceExamStep(skipCurrentTest: false);
      await _settle(t);
      expect(st().activeExamRun!.stepIndex, 1);
      n.setExamView(ExamView.ring);
      await _settle(t);
      expect(find.byKey(const ValueKey('exam_ring')), findsOneWidget);
      expect(t.takeException(), isNull);
      await _teardown(t);
    });
  });
}
