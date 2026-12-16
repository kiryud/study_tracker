// 기능: 화면 스크린샷 모음(CATALOG_SHOTS=1일 때만)
// 근거: 근거 못 찾음
// 옮기기 전: test/catalog/catalog_shots_test.dart
//
// 옮기기 전 머리말:
// 화면 전체 스크린샷 모음(spec/night_1210.md N1). 조사용이며 평소 `flutter test`
// 에서는 건너뛴다. 찍을 때:
//   flutter test test/catalog/catalog_shots_test.dart --dart-define=CATALOG_SHOTS=1
// 결과: spec/shots/catalog/<페이지>_<화면>_<크기>_<seed|empty>.png,
//       spec/shots/catalog/notes.jsonl(장면마다 한 줄: 찍힘·못 엶·예외)
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';

import '../../helpers/app_harness.dart';

const _on = bool.fromEnvironment('CATALOG_SHOTS');
const _outDir = String.fromEnvironment(
  'CATALOG_OUT',
  defaultValue: '../../spec/shots/catalog',
);

/// 일부 크기·데이터만 찍을 때(+로 잇는다): CATALOG_SIZES=phoneP+tabletL CATALOG_DATA=seed
const _onlySizes = String.fromEnvironment('CATALOG_SIZES');
const _onlyData = String.fromEnvironment('CATALOG_DATA');

/// 일부 장면만 다시 찍을 때 notes.jsonl을 지우지 않고 덧붙인다
const _keepNotes = bool.fromEnvironment('CATALOG_KEEP_NOTES');

const _sizes = <String, Size>{
  'phoneP': Size(390, 844),
  'phoneL': Size(844, 390),
  'tabletP': Size(820, 1180),
  'tabletL': Size(1280, 800),
};

typedef _Setup = Future<void> Function(AppHarness h, WidgetTester t);

class _Scene {
  const _Scene(this.page, this.screen, this.how, this.setup, {this.scroll = 0});
  final String page;
  final String screen;

  /// 앱에서 여는 방법(index.md에 그대로 적는다)
  final String how;
  final _Setup setup;

  /// 긴 화면: 첫 스크롤 영역을 내려 가며 더 찍을 장 수(끝에 닿으면 멈춤)
  final int scroll;
}

Future<void> _settle(WidgetTester t) => AppHarness.settle(t);

Future<void> _tap(WidgetTester t, Finder f) async {
  // 목록 아래쪽에 있어 아직 만들어지지 않은 것은 세로 스크롤 영역을 내리며 찾는다
  if (f.evaluate().isEmpty) {
    for (final s in t.stateList<ScrollableState>(find.byType(Scrollable))) {
      final p = s.position;
      if (p.axis != Axis.vertical || !p.hasContentDimensions) continue;
      for (var i = 0; i < 40 && f.evaluate().isEmpty; i++) {
        if (p.pixels >= p.maxScrollExtent) break;
        p.jumpTo((p.pixels + 200).clamp(0.0, p.maxScrollExtent));
        await t.pump(const Duration(milliseconds: 50));
      }
      if (f.evaluate().isNotEmpty) break;
    }
  }
  if (f.evaluate().isEmpty) throw StateError('누를 것이 화면에 없음: $f');
  await t.ensureVisible(f.first);
  await t.pump(const Duration(milliseconds: 100));
  await t.tap(f.first, warnIfMissed: false);
  await _settle(t);
}

Future<void> _key(WidgetTester t, String k) => _tap(t, find.byKey(ValueKey(k)));
Future<void> _tip(WidgetTester t, String s) => _tap(t, find.byTooltip(s));
Future<void> _text(WidgetTester t, String s) => _tap(t, find.text(s));

Future<void> _route(WidgetTester t, AppPage p) async {
  appRouter.go(p.path);
  await _settle(t);
}

_Setup _main(MainNavTab tab, [Future<void> Function(AppHarness h)? more]) =>
    (h, t) async {
      h.n.selectMainTab(tab);
      await more?.call(h);
      await _settle(t);
    };

_Setup _planner(CalendarViewMode mode, {PlannerUnit? infUnit}) => (h, t) async {
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(.planner);
  h.n.setCalendarViewMode(mode);
  if (infUnit != null) h.n.setInfiniteUnit(infUnit);
  await _settle(t);
};

_Setup _plannerSub(PlannerSubTab sub, [String? thenKey]) => (h, t) async {
  h.n.selectMainTab(.planner);
  h.n.setPlannerSubTab(sub);
  await _settle(t);
  if (thenKey != null) await _key(t, thenKey);
};

_Setup _tracker(TrackerSubTab sub) => (h, t) async {
  h.n.selectMainTab(.tracker);
  h.n.setTrackerSubTab(sub);
  await _settle(t);
};

_Setup _reminder(ReminderBranch b, [ReviewKind? k]) => (h, t) async {
  h.n.selectMainTab(.reminder);
  h.n.setReminderBranch(b);
  if (k != null) h.n.setReminderReviewKind(k);
  await _settle(t);
};

_Setup _reminderInput(String label) => (h, t) async {
  h.n.selectMainTab(.reminder);
  h.n.setReminderBranch(.all);
  await _settle(t);
  await _tap(t, find.widgetWithText(TextButton, label));
};

_Setup _onboarding(int step) => (h, t) async {
  await _route(t, .onboarding);
  for (var i = 1; i < step; i++) {
    await _key(t, 'onb_next');
  }
};

final _scenes = <_Scene>[
  // 로그인·나에게 맞추기
  _Scene('auth', 'login', '로그아웃 상태 첫 화면', (h, t) => _route(t, .login)),
  _Scene('auth', 'signup', '로그인 화면 > 회원가입', (h, t) => _route(t, .signup)),
  _Scene(
    'auth',
    'find_account',
    '로그인 화면 > 계정 찾기',
    (h, t) => _route(t, .findAccount),
  ),
  // 1단계(둘러보기)가 여러 장이라 단계 번호가 아니라 '다음'을 누른 횟수로 센다
  for (var i = 1; i <= 12; i++)
    _Scene(
      'onboarding',
      'next${i - 1}',
      '나에게 맞추기에서 다음 버튼 ${i - 1}번',
      _onboarding(i),
    ),

  // 공통 틀
  _Scene('shell', 'full_menu', '앱 바 오른쪽 ≡(전체 메뉴)', (h, t) => _tip(t, '전체 메뉴')),
  _Scene('shell', 'help_sheet', '앱 바 ?(도움말)', (h, t) => _tip(t, '도움말')),
  _Scene('shell', 'inbox', '앱 바 종(알림)', (h, t) => _route(t, .notifications)),
  _Scene(
    'shell',
    'profile',
    '앱 바 프로필',
    (h, t) => _route(t, .profile),
    scroll: 2,
  ),
  _Scene('shell', 'profile_reset_confirm', '프로필 > 데이터 초기화', (h, t) async {
    await _route(t, .profile);
    await _key(t, 'profile_reset_data');
  }),
  _Scene('shell', 'sync', '프로필 > 동기화', (h, t) => _route(t, .syncPage)),
  _Scene(
    'settings',
    'main',
    '전체 메뉴 > 설정',
    (h, t) => _route(t, .settings),
    scroll: 8,
  ),

  // 대시보드
  _Scene('dashboard', 'main', '하단 내비 대시보드', _main(.dash), scroll: 4),
  _Scene(
    'dashboard',
    'widget_settings',
    '대시보드 > 위젯 설정',
    (h, t) => _route(t, .dashboardSettings),
    scroll: 3,
  ),

  _Scene('dashboard', 'all_widgets', '대시보드 > 위젯 설정에서 모든 위젯 추가', (h, t) async {
    h.n.setDashboardWidgets(const [
      'study',
      'study_bar',
      'study_donut',
      'study_axis',
      'move',
      'today',
      'week',
      'check',
      'plan',
      'rev',
      'miss',
      'routine',
      'stat',
      'todo',
      'areas',
      'a_time',
      'a_plan',
      'a_area',
    ]);
    h.n.selectMainTab(.dash);
    await _settle(t);
  }, scroll: 8),

  // 트래커
  _Scene('tracker', 'pomo_disc', '트래커 > 포모도로(원판)', _tracker(.pomo)),
  _Scene('tracker', 'pomo_countdown', '포모도로 > 보기 캡슐 카운트다운', (h, t) async {
    await _tracker(.pomo)(h, t);
    h.n.setPomoView(.countdown);
    await _settle(t);
  }),
  _Scene('tracker', 'pomo_running', '포모도로 > 시작', (h, t) async {
    await _tracker(.pomo)(h, t);
    h.n.startOrTogglePauseTimer();
    await h.advance(90 * 1000, stepMs: 5000);
  }),
  _Scene('tracker', 'pomo_fullscreen', '포모도로 측정 중 > 전체 화면', (h, t) async {
    await _tracker(.pomo)(h, t);
    h.n.startOrTogglePauseTimer();
    await h.advance(60 * 1000, stepMs: 5000);
    h.n.setTimerFullscreen(true);
    await _settle(t);
  }),
  _Scene('tracker', 'stop_result', '측정 중 > 정지(결과 창)', (h, t) async {
    await _tracker(.pomo)(h, t);
    h.n.startOrTogglePauseTimer();
    await h.advance(10 * 60 * 1000, stepMs: 30000);
    h.n.stopActiveTimer();
    await _settle(t);
  }),
  _Scene('tracker', 'discard_confirm', '측정 중 > 취소(확인 창)', (h, t) async {
    await _tracker(.pomo)(h, t);
    h.n.startOrTogglePauseTimer();
    await h.advance(60 * 1000, stepMs: 5000);
    await _tip(t, '취소');
  }),
  _Scene('tracker', 'target_picker', '트래커 대상 칸 누르기(노드 고르기)', (h, t) async {
    await _tracker(.pomo)(h, t);
    await _key(t, 'tracker_target_slot');
  }),
  _Scene('tracker', 'timer_settings', '트래커 > 타이머 설정 버튼', (h, t) async {
    await _tracker(.pomo)(h, t);
    await _tip(t, '타이머 설정');
  }),
  _Scene('tracker', 'stopwatch', '트래커 > 스톱워치', _tracker(.stopwatch)),
  _Scene('tracker', 'stopwatch_laps', '스톱워치 > 시작 > 구간 기록 3번', (h, t) async {
    await _tracker(.stopwatch)(h, t);
    h.n.startOrTogglePauseTimer();
    for (var i = 0; i < 3; i++) {
      await h.advance(60 * 1000, stepMs: 5000);
      h.n.recordStopwatchLap();
    }
    await _settle(t);
  }),
  _Scene('tracker', 'exam', '트래커 > 시험', _tracker(.exam)),
  _Scene('tracker', 'exam_running', '시험 > 템플릿 고르고 시작', (h, t) async {
    await _tracker(.exam)(h, t);
    h.n.startExam(h.st.examTemplates.first);
    await h.advance(5 * 60 * 1000, stepMs: 30000);
  }),
  _Scene('tracker', 'log', '트래커 > 기록', _tracker(.log), scroll: 3),

  // 플래너
  for (final u in PlannerUnit.values)
    _Scene(
      'planner',
      'infinite_${u.name}',
      '플래너 > ∞ > ${u.name} 단위',
      _planner(.infinite, infUnit: u),
    ),
  _Scene('planner', 'infinite_cells1', '∞ > 1·3·7 버튼으로 1칸', (h, t) async {
    await _planner(.infinite, infUnit: .week)(h, t);
    for (var i = 0; i < 3 && h.st.infiniteLaneCells != 1; i++) {
      await _key(t, 'inf_lane_cells');
    }
  }),
  _Scene('planner', 'infinite_cells7', '∞ > 1·3·7 버튼으로 7칸', (h, t) async {
    await _planner(.infinite, infUnit: .week)(h, t);
    for (var i = 0; i < 3 && h.st.infiniteLaneCells != 7; i++) {
      await _key(t, 'inf_lane_cells');
    }
  }),
  _Scene('planner', 'infinite_cal_unfolded', '∞ > 달력 펴기(>)', (h, t) async {
    await _planner(.infinite, infUnit: .week)(h, t);
    await _key(t, 'inf_cal_fold');
  }),
  for (final m in [
    CalendarViewMode.year,
    CalendarViewMode.month,
    CalendarViewMode.week,
    CalendarViewMode.day,
    CalendarViewMode.gantt,
  ])
    _Scene('planner', 'view_${m.name}', '플래너 > 보기 ${m.label}', _planner(m)),
  _Scene('planner', 'view_menu', '플래너 툴바 보기 버튼', (h, t) async {
    await _planner(.month)(h, t);
    await _key(t, 'planner_view_button');
  }),
  _Scene('planner', 'design', '플래너 툴바 > 디자인 설정', (h, t) async {
    h.n.selectMainTab(.planner);
    await _route(t, .plannerDesign);
  }, scroll: 4),
  _Scene('planner', 'special_list', '∞ 머리 특이사항 아이콘(특이사항 목록)', (h, t) async {
    h.n.selectMainTab(.planner);
    await _route(t, .specialList);
  }, scroll: 2),
  _Scene('planner', 'mode_plan_edit', '플래너 툴바 모드 > 계획 편집', (h, t) async {
    h.n.navigateTo(
      mainTab: .planner,
      plannerSub: .planner,
      plannerMode: .planEdit,
    );
    await _settle(t);
  }),
  _Scene('planner', 'mode_record_add', '플래너 툴바 모드 > 기록 추가', (h, t) async {
    h.n.navigateTo(
      mainTab: .planner,
      plannerSub: .planner,
      plannerMode: .recordAdd,
    );
    await _settle(t);
  }),
  _Scene('planner', 'plan_input', '대시보드 내 영역 > 계획 추가(계획 입력 화면)', (h, t) async {
    h.n.setDashboardWidgets(const ['areas']);
    h.n.selectMainTab(.dash);
    await _settle(t);
    await _key(t, 'dash_plan_add');
  }, scroll: 2),
  _Scene(
    'planner',
    'areas',
    '플래너 > 영역 관리(목표 그래프)',
    _plannerSub(.areas),
    scroll: 2,
  ),
  _Scene('planner', 'areas_tree', '영역 관리 > 구조 편집', (h, t) async {
    await _plannerSub(.areas)(h, t);
    await _text(t, '구조 편집');
  }, scroll: 3),
  _Scene('planner', 'areas_add', '영역 관리 > 구조 편집 > 영역 추가', (h, t) async {
    await _plannerSub(.areas)(h, t);
    await _text(t, '구조 편집');
    await _key(t, 'tree_add_area');
  }),
  _Scene('planner', 'areas_node_detail', '구조 편집 > 첫 영역 줄 누르기', (h, t) async {
    await _plannerSub(.areas)(h, t);
    await _text(t, '구조 편집');
    await _text(t, h.st.tree.roots.first.name);
  }, scroll: 2),
  _Scene(
    'planner',
    'templates',
    '플래너 > 템플릿',
    _plannerSub(.templates),
    scroll: 3,
  ),
  _Scene(
    'planner',
    'template_add',
    '템플릿 > 기간 템플릿 추가',
    _plannerSub(.templates, 'tpl_add'),
    scroll: 2,
  ),
  _Scene(
    'planner',
    'date_item_add',
    '템플릿 > 날짜 항목 추가',
    _plannerSub(.templates, 'item_add'),
  ),
  _Scene(
    'planner',
    'dday_add',
    '템플릿 > D-day 추가',
    _plannerSub(.templates, 'dday_add'),
  ),

  // 리마인더
  _Scene('reminder', 'all', '리마인더 > 전체', _reminder(.all), scroll: 3),
  _Scene('reminder', 'todo', '리마인더 > 투두', _reminder(.todo), scroll: 1),
  _Scene('reminder', 'routine', '리마인더 > 루틴', _reminder(.routine), scroll: 1),
  for (final k in ReviewKind.values)
    _Scene(
      'reminder',
      'review_${k.name}',
      '리마인더 > 복습 > ${k.label}',
      _reminder(.review, k),
      scroll: 2,
    ),
  _Scene('reminder', 'input_todo', '리마인더 > 투두 구역 + 투두', _reminderInput('투두')),
  _Scene(
    'reminder',
    'input_routine',
    '리마인더 > 루틴 구역 + 루틴',
    _reminderInput('루틴'),
  ),
  _Scene('reminder', 'input_review', '리마인더 > 복습 구역 + 복습', _reminderInput('복습')),
  _Scene('reminder', 'todo_plan_sheet', '투두 줄 > 기한 정하기', (h, t) async {
    await _reminder(.todo)(h, t);
    await _text(t, '기한 정하기');
  }),

  // 분석
  _Scene(
    'analysis',
    'views',
    '분석 > 기본 보기',
    _main(.analysis, (h) async => h.n.setAnalysisSubTab(.views)),
    scroll: 5,
  ),
  _Scene(
    'analysis',
    'graph',
    '분석 > 그래프 뷰',
    _main(.analysis, (h) async => h.n.setAnalysisSubTab(.graph)),
  ),
  _Scene(
    'analysis',
    'retro',
    '분석 > 회고',
    _main(.analysis, (h) async => h.n.setAnalysisSubTab(.retro)),
    scroll: 3,
  ),
];

Future<void> _loadFonts() async {
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final f in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(f['family'] as String);
    for (final a in (f['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(a['asset'] as String));
    }
    await loader.load();
  }
}

Future<void> _shot(WidgetTester t, String file) async {
  await t.runAsync(() async {
    final view = t.binding.renderViews.first;
    final layer = view.debugLayer! as OffsetLayer;
    final image = await layer.toImage(Offset.zero & view.size);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    File('$_outDir/$file').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void _note(Map<String, Object?> row) => File(
  '$_outDir/notes.jsonl',
).writeAsStringSync('${jsonEncode(row)}\n', mode: FileMode.append);

/// 쌓인 그리기·배치 예외를 모두 꺼내 한 줄씩으로
List<String> _drain(WidgetTester t) {
  final out = <String>[];
  for (var e = t.takeException(); e != null; e = t.takeException()) {
    out.add(e.toString().split('\n').first);
  }
  return out;
}

void main() {
  if (!_on) {
    test('catalog shots (CATALOG_SHOTS=1일 때만)', () {}, skip: true);
    return;
  }
  setUpAll(() async {
    Directory(_outDir).createSync(recursive: true);
    final notes = File('$_outDir/notes.jsonl');
    if (notes.existsSync() && !_keepNotes) notes.deleteSync();
    await _loadFonts();
  });

  for (final data in ['seed', 'empty']) {
    if (_onlyData.isNotEmpty && !_onlyData.split('+').contains(data)) continue;
    for (final MapEntry(key: sizeName, value: size) in _sizes.entries) {
      if (_onlySizes.isNotEmpty && !_onlySizes.split('+').contains(sizeName)) {
        continue;
      }
      for (final s in _scenes) {
        final base = '${s.page}_${s.screen}_${sizeName}_$data';
        testWidgets(base, (t) async {
          final h = await AppHarness.launch(
            t,
            size: size,
            overrides: [
              ...AppHarness.offlineServer,
              if (data == 'empty')
                appSeedLoaderProvider.overrideWithValue(
                  () async => <String, dynamic>{},
                ),
            ],
          );
          final row = <String, Object?>{
            'page': s.page,
            'screen': s.screen,
            'size': sizeName,
            'data': data,
            'how': s.how,
            'files': <String>[],
          };
          try {
            await s.setup(h, t);
            final files = row['files']! as List<String>;
            final errors = _drain(t);
            await _shot(t, '$base.png');
            files.add('$base.png');
            // 긴 화면: 가장 큰 세로 스크롤 영역을 내려 가며 더 찍는다
            for (var i = 1; i <= s.scroll; i++) {
              final scrollables = t
                  .stateList<ScrollableState>(find.byType(Scrollable))
                  .where(
                    (x) =>
                        x.position.axis == Axis.vertical &&
                        x.position.hasContentDimensions &&
                        x.position.maxScrollExtent > x.position.pixels + 1,
                  )
                  .toList();
              if (scrollables.isEmpty) break;
              final p =
                  (scrollables..sort(
                        (a, b) => b.position.viewportDimension.compareTo(
                          a.position.viewportDimension,
                        ),
                      ))
                      .first
                      .position;
              p.jumpTo(
                (p.pixels + p.viewportDimension * 0.85).clamp(
                  0.0,
                  p.maxScrollExtent,
                ),
              );
              await _settle(t);
              errors.addAll(_drain(t));
              await _shot(t, '${base}_s$i.png');
              files.add('${base}_s$i.png');
            }
            row['errors'] = errors;
          } catch (e) {
            row['blocked'] = e.toString().split('\n').first;
            row['errors'] = _drain(t);
          }
          _note(row);
          // 열린 창·시트·측정을 그대로 두고 앱을 내린다
          try {
            await h.dispose();
          } catch (_) {}
          _drain(t);
        });
      }
    }
  }
}
