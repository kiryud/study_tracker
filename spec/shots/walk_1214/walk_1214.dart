// 처음 쓰는 사람의 길 따라가기(spec/walk_1214.md). 테스트가 아니라 기록용 스크립트다.
// run.sh가 이 파일을 frontend/study_tracker/test/ 아래에 잠깐 복사해 돌리고 지운다
// (flutter_test_config.dart의 테스트 시계·글꼴 설정을 그대로 쓰려고).
//
// 빈 데이터(예시 데이터 없음)에서 W1~W10을 한 세션으로 이어서 따라간다. 처음 쓰는
// 사람이 실제로 겪는 대로 첫 실행 관문과 처음 사용 안내(코치마크)를 켠다.
// 단계마다 누르기 전 화면을 찍고, 누를 것이 스크롤 없이 화면 안에 있었는지,
// 누른 뒤 뜬 스낵바·예외를 notes_<크기>.jsonl에 남긴다. 막히면 그 흐름의 나머지를
// 건너뛰고 이유를 적는다. 앱 코드는 고치지 않는다.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/feature/local/provider/local_db_provider.dart';
import 'package:study_tracker/ui/widget/common/app_shell_scaffold.dart';
import 'package:study_tracker/ui/widget/common/coachmark.dart';
import 'package:study_tracker/ui/widget/common/nav_tab_bar.dart';

import 'helpers/app_harness.dart';

const _outDir = '../../spec/shots/walk_1214';
const _dayMs = 24 * 3600 * 1000;
const _server = String.fromEnvironment('WALK_SERVER');

const _sizes = <String, Size>{
  'phoneP': Size(390, 844),
  'tabletL': Size(1280, 800),
};

class _Blocked implements Exception {
  _Blocked(this.why);
  final String why;
  @override
  String toString() => why;
}

/// 한 크기의 걷기. 단계마다 (누르기 전) 스크린샷 한 장과 기록 한 줄.
class _Walk {
  _Walk(this.t, this.h, this.size);
  final WidgetTester t;
  AppHarness h;
  final String size;

  String flow = '';
  int no = 0;
  bool blocked = false;

  void begin(String id, String title) {
    flow = id;
    no = 0;
    blocked = false;
    _note({'flow': id, 'title': title, 'kind': 'flow'});
  }

  void end() => _note({'flow': flow, 'kind': 'end', 'steps': no, 'blocked': blocked});

  void _note(Map<String, Object?> row) => File(
    '$_outDir/notes_$size.jsonl',
  ).writeAsStringSync('${jsonEncode(row)}\n', mode: FileMode.append);

  /// 화면 준비(앱 밖에서 한 일: 시계 옮기기 등). 스크린샷 없이 기록만.
  Future<void> prep(String what, Future<void> Function() run) async {
    if (blocked) return;
    try {
      await run();
      _note({'flow': flow, 'kind': 'prep', 'what': what, 'errors': _drain(t)});
    } catch (e) {
      blocked = true;
      _note({
        'flow': flow,
        'kind': 'prep',
        'what': what,
        'blocked': e.toString().split('\n').first,
        'errors': _drain(t),
      });
    }
  }

  /// 단계 하나: 지금 화면을 찍고, [press]를 누르는 동작([run])을 한다.
  /// [target]이 있으면 누르기 전에 그것이 스크롤 없이 화면 안에 있었는지 적는다.
  Future<void> step(
    String press,
    Future<void> Function() run, {
    Finder? target,
  }) async {
    if (blocked) return;
    await _coach();
    no++;
    final file = '${flow}_${no.toString().padLeft(2, '0')}_$size.png';
    final before = _drain(t);
    await _shot(t, file);
    final row = <String, Object?>{
      'flow': flow,
      'kind': 'step',
      'no': no,
      'file': file,
      'press': press,
      'texts': _visibleTexts(t),
      if (before.isNotEmpty) 'errorsBefore': before,
    };
    if (target != null) {
      row['targetOnScreen'] = _onScreen(t, target);
      final cover = _coveredBy(t, target);
      if (cover != null) {
        row['targetCoveredBy'] = cover;
        if (cover == 'SnackBar') {
          // 사용자가 스낵바가 사라질 때까지 기다린 것으로 하고 이어 간다
          var waited = 0;
          while (waited < 15000 && find.byType(SnackBar).evaluate().isNotEmpty) {
            await t.pump(const Duration(milliseconds: 500));
            waited += 500;
          }
          await _settle(t);
          row['waitedSnackMs'] = waited;
          row['snackGone'] = find.byType(SnackBar).evaluate().isEmpty;
        }
      }
    }
    final snackBefore = _snacks(t);
    try {
      await run();
      row['ok'] = true;
    } catch (e) {
      blocked = true;
      row['blocked'] = e.toString().split('\n').first;
    }
    final snackAfter = _snacks(t);
    if (snackAfter.isNotEmpty && snackAfter.join() != snackBefore.join()) {
      row['snack'] = snackAfter;
    }
    final after = _drain(t);
    if (after.isNotEmpty) row['errors'] = after;
    _note(row);
  }

  /// 흐름 끝 화면(누를 것 없음)
  Future<void> look(String what) => step('(확인) $what', () async {});

  /// 처음 사용 안내가 떠 있으면 한 장씩 찍고 "다음"으로 끝까지 본다
  Future<void> _coach() async {
    for (var i = 0; i < 12; i++) {
      if (find.byKey(const ValueKey('coach_overlay')).evaluate().isEmpty) {
        return;
      }
      no++;
      final file = '${flow}_${no.toString().padLeft(2, '0')}_$size.png';
      await _shot(t, file);
      final title = t
          .widgetList<Text>(find.byKey(const ValueKey('coach_title')))
          .map((x) => x.data)
          .join();
      _note({
        'flow': flow,
        'kind': 'step',
        'no': no,
        'file': file,
        'press': '처음 사용 안내 "$title" → 다음',
        'texts': _visibleTexts(t),
        'coach': true,
        'ok': true,
      });
      await _tapRaw(t, find.byKey(const ValueKey('coach_next')));
    }
  }
}

// ───────────────────────── 화면 다루기 ─────────────────────────

Future<void> _settle(WidgetTester t) => AppHarness.settle(t);

Future<void> _tapRaw(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pump(const Duration(milliseconds: 100));
  await t.tap(f.first, warnIfMissed: false);
  await _settle(t);
}

/// 누르기. 만들어져 있으면 그 자리까지 스크롤해서 누른다(스크롤이 필요했는지는
/// 단계 기록의 targetOnScreen으로 남는다). 만들어지지 않았으면 막힘.
Future<void> _tap(WidgetTester t, Finder f, String what) async {
  if (f.evaluate().isEmpty) throw _Blocked('화면에 없음: $what');
  await _tapRaw(t, f);
}

Future<void> _key(WidgetTester t, String k) =>
    _tap(t, find.byKey(ValueKey(k)), '키 $k');
Future<void> _text(WidgetTester t, String s) =>
    _tap(t, find.text(s), '글자 "$s"');
Future<void> _tip(WidgetTester t, String s) =>
    _tap(t, find.byTooltip(s), '툴팁 "$s"');

Finder _navFinder(String label) {
  final bar = find.byType(NavTabBar);
  final side = find.byKey(const ValueKey('side_nav'));
  final scope = bar.evaluate().isNotEmpty ? bar : side;
  return find.descendant(of: scope, matching: find.text(label)).first;
}

Future<void> _nav(WidgetTester t, String label) =>
    _tap(t, _navFinder(label), '내비 "$label"');

/// 페이지 안 미니 탭: 폰은 본문 위 캡슐, 태블릿은 왼쪽 메뉴의 아래 항목(같은
/// 이름의 위 항목이 있으면 아래 것).
Finder _capsule(String label) {
  final bar = find.byType(NavCapsuleBar);
  if (bar.evaluate().isNotEmpty) {
    return find.descendant(of: bar, matching: find.text(label));
  }
  return find
      .descendant(of: find.byKey(const ValueKey('side_nav')), matching: find.text(label))
      .last;
}

Future<void> _mini(WidgetTester t, String label) =>
    _tap(t, _capsule(label), '미니 탭 "$label"');

Future<void> _type(WidgetTester t, Finder f, String text, String what) async {
  if (f.evaluate().isEmpty) throw _Blocked('입력칸이 화면에 없음: $what');
  await t.ensureVisible(f.first);
  await t.enterText(f.first, text);
  await _settle(t);
}

Finder _field(String label) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.labelText == label,
);

void _expect(bool ok, String what) {
  if (!ok) throw _Blocked('기대와 다름: $what');
}

/// 서버 요청이 끝나도록 실제 시간을 흘린다
Future<void> _waitNet(WidgetTester t, bool Function() done) async {
  for (var i = 0; i < 40 && !done(); i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await t.pump(const Duration(milliseconds: 100));
  }
  await _settle(t);
}

Finder _sheetFilled() => find.descendant(
  of: find.byType(BottomSheet),
  matching: find.byType(FilledButton),
);

/// [f]의 가운데를 누르면 다른 것이 먼저 받는지. 받는 것의 종류(스낵바 등) 또는 null.
String? _coveredBy(WidgetTester t, Finder f) {
  final els = f.evaluate().toList();
  if (els.isEmpty) return null;
  final r = els.first.renderObject;
  if (r is! RenderBox || !r.hasSize || !r.attached) return null;
  final center = r.localToGlobal(r.size.center(Offset.zero));
  final screen = Offset.zero & t.view.physicalSize / t.view.devicePixelRatio;
  if (!screen.contains(center)) return null;
  final result = HitTestResult();
  t.binding.hitTestInView(result, center, t.view.viewId);
  if (result.path.any((e) => e.target == r)) return null;
  if (find.byType(SnackBar).evaluate().any((e) {
    final sr = e.renderObject;
    return sr is RenderBox &&
        sr.attached &&
        (sr.localToGlobal(Offset.zero) & sr.size).contains(center);
  })) {
    return 'SnackBar';
  }
  return '다른 요소';
}

bool _onScreen(WidgetTester t, Finder f) {
  final els = f.evaluate().toList();
  if (els.isEmpty) return false;
  final screen = Offset.zero & t.view.physicalSize / t.view.devicePixelRatio;
  for (final e in els) {
    final r = e.renderObject;
    if (r is! RenderBox || !r.hasSize || !r.attached) continue;
    final rect = r.localToGlobal(Offset.zero) & r.size;
    if (screen.contains(rect.center)) return true;
  }
  return false;
}

List<String> _visibleTexts(WidgetTester t) {
  final screen = Offset.zero & t.view.physicalSize / t.view.devicePixelRatio;
  final out = <String>[];
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim();
    if (s.isEmpty || out.contains(s)) continue;
    final r = e.renderObject;
    if (r is! RenderBox || !r.hasSize || !r.attached) continue;
    final rect = r.localToGlobal(Offset.zero) & r.size;
    if (!screen.overlaps(rect) || rect.isEmpty) continue;
    out.add(s.length > 60 ? '${s.substring(0, 60)}…' : s);
    if (out.length >= 40) break;
  }
  return out;
}

List<String> _snacks(WidgetTester t) => t
    .widgetList<Text>(
      find.descendant(of: find.byType(SnackBar), matching: find.byType(Text)),
    )
    .map((x) => x.data ?? '')
    .where((x) => x.isNotEmpty)
    .toList();

List<String> _drain(WidgetTester t) {
  final out = <String>[];
  for (var e = t.takeException(); e != null; e = t.takeException()) {
    out.add(e.toString().split('\n').first);
  }
  return out;
}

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

/// ∞ 보기에서 "수학" 열과 오늘(동그라미) 줄이 만나는 칸
Future<void> _tapTodayCell(WidgetTester t, AppHarness h, [String col = '수학']) async {
  final head = find.text(col);
  if (head.evaluate().isEmpty) throw _Blocked('∞ 보기 머리에 "$col" 열이 없음');
  final ring = find.byKey(ValueKey('inf_today_ring_${h.st.todayIndex}'));
  if (ring.evaluate().isEmpty) throw _Blocked('∞ 보기에 오늘 표시가 없음');
  await t.tapAt(Offset(t.getCenter(head.first).dx, t.getCenter(ring).dy));
  await _settle(t);
}

/// 로그인 뒤 다시 뜬 나에게 맞추기: 사용자가 할 수 있는 대로 "다음"을 끝까지
/// 누른다(입력은 그대로). 누른 횟수를 기록에 남긴다.
Future<void> _finishOnboarding(_Walk w) async {
  final t = w.t;
  if (find.byKey(const ValueKey('onb_next')).evaluate().isEmpty) return;
  var n = 0;
  await w.step('(나에게 맞추기가 다시 뜸) "다음"을 끝까지', () async {
    for (var i = 0; i < 14 && find.byKey(const ValueKey('onb_next')).evaluate().isNotEmpty; i++) {
      await _key(t, 'onb_next');
      n++;
    }
  }, target: find.byKey(const ValueKey('onb_next')));
  await w.prep('"다음"을 $n번 누름', () async {});
  await w.look('맞추기 뒤 화면');
}

/// 열린 창·시트를 닫고 대시보드로(막힌 흐름 다음에만)
Future<void> _recover(_Walk w) async {
  final t = w.t;
  for (var i = 0; i < 5; i++) {
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    if (!nav.canPop()) break;
    nav.pop();
    await _settle(t);
  }
  appRouter.go(AppPage.home.path);
  await _settle(t);
  _drain(t);
}

// ───────────────────────── 길 W1~W10 ─────────────────────────

Future<void> _walkAll(_Walk w) async {
  final t = w.t;
  final h = w.h;

  // W1 첫 실행
  w.begin('W1', '첫 실행: 로그인 화면 → 게스트로 시작하기 → 나에게 맞추기 끝까지 → 대시보드');
  await w.step(
    '게스트로 시작하기',
    () => _text(t, '게스트로 시작하기'),
    target: find.text('게스트로 시작하기'),
  );
  var typed = false;
  for (var i = 0; i < 14; i++) {
    if (w.blocked || find.byKey(const ValueKey('onb_next')).evaluate().isEmpty) {
      break;
    }
    if (!typed &&
        find.byKey(const ValueKey('onb_area_name')).evaluate().isNotEmpty) {
      typed = true;
      await w.step('첫 영역 이름 "공부" 입력', () async {
        await _type(t, find.byKey(const ValueKey('onb_area_name')), '공부', '영역 이름');
      }, target: find.byKey(const ValueKey('onb_area_name')));
      continue;
    }
    await w.step(
      '다음',
      () => _key(t, 'onb_next'),
      target: find.byKey(const ValueKey('onb_next')),
    );
  }
  await w.look('대시보드');
  w.end();
  if (w.blocked) await _recover(w);

  // W2 첫 영역·노드 만들기
  w.begin('W2', '첫 영역·노드 만들기(대시보드에서 출발)');
  await w.step('내비 플래너', () => _nav(t, '플래너'), target: _navFinder('플래너'));
  await w.step('미니 탭 영역 관리', () => _mini(t, '영역 관리'), target: _capsule('영역 관리'));
  await w.step('구조 편집', () => _text(t, '구조 편집'), target: find.text('구조 편집'));
  if (h.st.tree.roots.isEmpty) {
    await w.step('영역 추가', () => _key(t, 'tree_add_area'),
        target: find.byKey(const ValueKey('tree_add_area')));
    await w.step('영역 이름 "공부" 입력 후 추가', () async {
      await _type(t, find.byKey(const ValueKey('tree_add_input')), '공부', '영역 이름');
      await _key(t, 'tree_add_ok');
    });
  }
  await w.step('"공부" 줄의 하위 추가', () => _tip(t, '하위 추가'),
      target: find.byTooltip('하위 추가'));
  await w.step('하위 이름 "수학" 입력 후 추가', () async {
    await _type(t, find.byKey(const ValueKey('tree_add_input')), '수학', '하위 이름');
    await _key(t, 'tree_add_ok');
    _expect(h.st.tree.nodes.any((n) => n.name == '수학'), '노드 "수학"이 생김');
  }, target: find.byKey(const ValueKey('tree_add_input')));
  await w.step('"공부" 줄의 하위 추가(한 번 더)', () => _tip(t, '하위 추가'),
      target: find.byTooltip('하위 추가'));
  await w.step('하위 이름 "영어" 입력 후 추가', () async {
    await _type(t, find.byKey(const ValueKey('tree_add_input')), '영어', '하위 이름');
    await _key(t, 'tree_add_ok');
    _expect(h.st.tree.nodes.any((n) => n.name == '영어'), '노드 "영어"가 생김');
  }, target: find.byKey(const ValueKey('tree_add_input')));
  await w.look('노드가 생긴 영역 관리');
  w.end();
  if (w.blocked) await _recover(w);

  // W3 첫 계획
  w.begin('W3', '첫 계획 세우기');
  if (h.st.mainTab != .planner) {
    await w.step('내비 플래너', () => _nav(t, '플래너'), target: _navFinder('플래너'));
  }
  await w.step('미니 탭 플래너', () => _mini(t, '플래너'), target: _capsule('플래너'));
  for (var i = 0; i < 3 && !w.blocked && h.st.plannerInputMode != .planEdit; i++) {
    await w.step('툴바 모드 버튼(계획 편집이 될 때까지)', () => _key(t, 'planner_mode'),
        target: find.byKey(const ValueKey('planner_mode')));
  }
  await w.step('"수학" 열의 오늘 줄 칸 누르기', () async {
    await _tapTodayCell(t, h);
    await _settle(t);
    _expect(find.byKey(const ValueKey('input_save')).evaluate().isNotEmpty,
        '계획 입력 화면(저장 버튼)이 열림');
  }, target: find.text('수학'));
  await w.step('제목 "수학 1단원" 입력', () async {
    await _type(t, find.byType(TextField), '수학 1단원', '계획 제목(첫 입력칸)');
  });
  await w.step('저장', () async {
    await _key(t, 'input_save');
    _expect(h.st.bars.isNotEmpty, '계획이 생김');
  }, target: find.byKey(const ValueKey('input_save')));
  await w.look('계획이 생긴 ∞ 보기');
  w.end();
  if (w.blocked) await _recover(w);

  // W4 측정 → 플래너에 등록
  w.begin('W4', '측정하고 결과를 플래너에 등록');
  await w.step('내비 트래커', () => _nav(t, '트래커'), target: _navFinder('트래커'));
  await w.step('대상 칸', () => _key(t, 'tracker_target_slot'),
      target: find.byKey(const ValueKey('tracker_target_slot')));
  await w.step('영역 "공부"', () => _text(t, '공부'), target: find.text('공부'));
  await w.step('노드 "수학"', () => _text(t, '수학'), target: find.text('수학'));
  await w.step('이 노드로 재기', () => _text(t, '이 노드로 재기'),
      target: find.text('이 노드로 재기'));
  final linkPlan = find.descendant(
    of: find.byType(BottomSheet),
    matching: find.text('수학 1단원'),
  );
  if (h.st.trackerTarget?.nodeId == null && linkPlan.evaluate().isNotEmpty) {
    await w.step('계획 연결: "수학 1단원"', () async {
      await _tap(t, linkPlan, '계획 "수학 1단원"');
      _expect(h.st.trackerTarget?.nodeId != null, '대상에 노드가 들어감');
    }, target: linkPlan);
  }
  await w.step('시작', () => _tip(t, '시작'), target: find.byTooltip('시작'));
  await w.prep('25분 흐름(측정 중)', () async {
    await h.advance(25 * 60 * 1000, stepMs: 30000);
    _expect(h.st.activeRun != null, '측정 중');
  });
  await w.step('정지', () async {
    await _tip(t, '정지');
    _expect(find.byKey(const ValueKey('stop_result_dialog')).evaluate().isNotEmpty,
        '결과 창이 뜸');
  }, target: find.byTooltip('정지'));
  await w.step('플래너에 등록', () async {
    await _text(t, '플래너에 등록');
    _expect(h.st.trackerLogs.isNotEmpty, '트래커 기록이 남음');
  }, target: find.text('플래너에 등록'));
  await w.look('등록 뒤 트래커');
  w.end();
  if (w.blocked) await _recover(w);

  // W5 나중에 기록 추가
  w.begin('W5', '나중에 기록 추가(실시간이 아닌 기록)');
  await w.step('내비 플래너', () => _nav(t, '플래너'), target: _navFinder('플래너'));
  await w.step('미니 탭 플래너', () => _mini(t, '플래너'), target: _capsule('플래너'));
  for (var i = 0; i < 3 && !w.blocked && h.st.plannerInputMode != .recordAdd; i++) {
    await w.step('툴바 모드 버튼(기록 추가가 될 때까지)', () => _key(t, 'planner_mode'),
        target: find.byKey(const ValueKey('planner_mode')));
  }
  await w.step('"수학" 열의 오늘 줄 칸 누르기', () async {
    await _tapTodayCell(t, h);
    await _settle(t);
    _expect(find.byKey(const ValueKey('input_save')).evaluate().isNotEmpty,
        '기록 입력 화면(저장 버튼)이 열림');
  }, target: find.text('수학'));
  await w.step('내용 "문제집 10쪽" 입력', () async {
    await _type(t, find.byType(TextField), '문제집 10쪽', '기록 내용(첫 입력칸)');
  });
  final hhmm = find.byWidgetPredicate(
    (x) => x is TextField && x.decoration?.hintText == 'HH:MM',
  );
  await w.step('시작 08:00, 끝 09:00 입력', () async {
    if (hhmm.evaluate().length < 2) throw _Blocked('시각 입력칸이 둘이 아님');
    await _type(t, hhmm.at(0), '08:00', '시작 시각');
    await _type(t, hhmm.at(1), '09:00', '끝 시각');
  }, target: hhmm);
  final before = h.st.plannerRecords.length;
  await w.step('저장', () async {
    await _key(t, 'input_save');
    _expect(h.st.plannerRecords.length > before, '한 일이 1건 늚');
  }, target: find.byKey(const ValueKey('input_save')));
  if (w.blocked) {
    // 저장이 막혔으면 그때 화면을 한 장 더 남긴다
    w.blocked = false;
    await w.look('저장이 막힌 입력 화면');
    w.blocked = true;
  }
  w.end();
  if (w.blocked) await _recover(w);

  // W6 ∞ 보기에서 확인
  w.begin('W6', '∞ 보기에서 기록·계획 확인');
  if (h.st.mainTab != .planner) {
    await w.step('내비 플래너', () => _nav(t, '플래너'), target: _navFinder('플래너'));
    await w.step('미니 탭 플래너', () => _mini(t, '플래너'), target: _capsule('플래너'));
  }
  for (var i = 0; i < 3 && !w.blocked && h.st.plannerInputMode != .view; i++) {
    await w.step('툴바 모드 버튼(보기가 될 때까지)', () => _key(t, 'planner_mode'),
        target: find.byKey(const ValueKey('planner_mode')));
  }
  await w.step('계획 "수학 1단원" 누르기', () async {
    await _tap(t, find.textContaining('수학 1단원'), '계획 막대');
  }, target: find.textContaining('수학 1단원'));
  await w.look('계획을 누른 뒤');
  w.end();
  await _recover(w);

  // W7 확인 필요와 사유
  w.begin('W7', '확인 필요 처리와 사유(날짜를 넘겨서)');
  await w.step('내비 플래너', () => _nav(t, '플래너'), target: _navFinder('플래너'));
  if (h.st.plannerSubTab != .planner) {
    await w.step('미니 탭 플래너', () => _mini(t, '플래너'), target: _capsule('플래너'));
  }
  for (var i = 0; i < 3 && !w.blocked && h.st.plannerInputMode != .planEdit; i++) {
    await w.step('툴바 모드 버튼(계획 편집이 될 때까지)', () => _key(t, 'planner_mode'),
        target: find.byKey(const ValueKey('planner_mode')));
  }
  if (find.byKey(ValueKey('inf_today_ring_${h.st.todayIndex}')).evaluate().isEmpty) {
    await w.step('툴바 오늘 버튼', () => _key(t, 'planner_today'),
        target: find.byKey(const ValueKey('planner_today')));
  }
  if (!_onScreen(t, find.text('영어'))) {
    await w.step('열 영역을 왼쪽으로 밀어 "영어" 열 찾기', () async {
      for (var i = 0; i < 4 && !_onScreen(t, find.text('영어')); i++) {
        await t.drag(find.text('수학').first, const Offset(-120, 0));
        await _settle(t);
      }
      _expect(_onScreen(t, find.text('영어')), '"영어" 열이 화면에 들어옴');
    }, target: find.text('수학'));
  }
  await w.step('"영어" 열의 오늘 줄 칸 누르기', () async {
    await _tapTodayCell(t, h, '영어');
    _expect(find.byKey(const ValueKey('input_save')).evaluate().isNotEmpty,
        '계획 입력 화면이 열림');
  }, target: find.text('영어'));
  await w.step('제목 "영어 단어" 입력', () async {
    await _type(t, find.byType(TextField), '영어 단어', '계획 제목');
  });
  await w.step('저장', () async {
    await _key(t, 'input_save');
    _expect(h.st.bars.any((b) => b.title == '영어 단어'), '계획이 생김');
  }, target: find.byKey(const ValueKey('input_save')));
  final plan = h.st.bars.where((b) => b.title == '영어 단어').firstOrNull;
  final days = plan == null ? 2 : (plan.endDay - h.st.todayIndex + 1).clamp(1, 60);
  await w.prep('계획 끝날(${plan?.endDay}) 다음 날까지 $days일 시계를 옮김(앱은 켜진 채)', () async {
    h.jumpWallClock(days * _dayMs);
    h.n.refreshClock();
    await _settle(t);
  });
  await w.look('$days일 뒤 화면');
  await w.step('내비 대시보드', () => _nav(t, '대시보드'), target: _navFinder('대시보드'));
  final checkCard = find.text('확인 필요');
  if (checkCard.evaluate().isNotEmpty) {
    await w.step('대시보드 "확인 필요" 카드', () => _tap(t, checkCard, '확인 필요 카드'),
        target: checkCard);
  } else {
    await w.step('내비 플래너', () => _nav(t, '플래너'), target: _navFinder('플래너'));
    await w.step('∞ 보기 특이사항 머리(목록)', () => _tip(t, '특이사항 목록'),
        target: find.byTooltip('특이사항 목록'));
  }
  await w.step('항목 "영어 단어" 누르기', () => _tap(t, find.textContaining('영어 단어'), '항목'),
      target: find.textContaining('영어 단어'));
  await w.step('못 했음', () => _text(t, '못 했음'), target: find.text('못 했음'));
  await w.step('사유 "아파서 못 함" 입력', () async {
    await _type(t, find.byType(TextField), '아파서 못 함', '사유');
  });
  await w.step('저장', () async {
    await _tap(t, find.widgetWithText(FilledButton, '저장'), '버튼 "저장"');
    _expect(h.st.reasons.isNotEmpty, '사유가 남음');
  }, target: find.widgetWithText(FilledButton, '저장'));
  await w.look('처리 뒤');
  w.end();
  await _recover(w);

  // W8 분석·회고
  w.begin('W8', '분석·회고');
  await w.step('내비 분석', () => _nav(t, '분석'), target: _navFinder('분석'));
  await w.step('미니 탭 그래프 뷰', () => _mini(t, '그래프 뷰'), target: _capsule('그래프 뷰'));
  await w.step('미니 탭 회고', () => _mini(t, '회고'), target: _capsule('회고'));
  await w.step('새 회고', () => _text(t, '새 회고'), target: find.text('새 회고'));
  await w.step('근거 + 생각 더하기', () => _text(t, '근거 + 생각 더하기'),
      target: find.text('근거 + 생각 더하기'));
  await w.step('근거 종류 칩 중 첫 번째', () async {
    final chips = find.byType(ActionChip);
    if (chips.evaluate().isEmpty) throw _Blocked('근거 종류 칩이 없음');
    await _tapRaw(t, chips.first);
  }, target: find.byType(ActionChip));
  await w.step('생각 "이번 주는 수학만 했다" 입력(마지막 입력칸)', () async {
    final fields = find.byType(TextField);
    if (fields.evaluate().length < 2) throw _Blocked('생각 입력칸이 없음');
    await _type(t, fields.last, '이번 주는 수학만 했다', '생각');
  }, target: find.byType(TextField).last);
  await w.step('저장', () async {
    await _tap(t, find.widgetWithText(FilledButton, '저장'), '버튼 "저장"');
    _expect(h.st.retros.isNotEmpty, '회고가 남음');
  }, target: find.widgetWithText(FilledButton, '저장'));
  await w.look('회고 저장 뒤');
  w.end();
  await _recover(w);

  // W9 리마인더
  w.begin('W9', '리마인더: 루틴, 복습, 투두');
  await w.step('내비 리마인더', () => _nav(t, '리마인더'), target: _navFinder('리마인더'));
  Finder plus(String s) => find.widgetWithText(TextButton, s);
  await w.step('+ 루틴', () => _tap(t, plus('루틴'), '+ 루틴'), target: plus('루틴'));
  await w.step('제목 "물 2L" 입력', () => _type(t, find.byType(TextField), '물 2L', '루틴 제목'));
  await w.step('저장', () async {
    await _key(t, 'input_save');
    _expect(h.st.routines.any((r) => r.title == '물 2L'), '루틴이 생김');
  }, target: find.byKey(const ValueKey('input_save')));
  await w.step('루틴 체크', () async {
    await _tap(t, find.byType(Checkbox), '체크 상자');
    _expect(h.st.routines.first.doneOn(h.st.todayIndex), '오늘 한 것으로');
  }, target: find.byType(Checkbox));
  await w.step('+ 복습', () => _tap(t, plus('복습'), '+ 복습'), target: plus('복습'));
  await w.step('제목 "미적분 1강" 입력',
      () => _type(t, find.byType(TextField), '미적분 1강', '복습 제목'));
  await w.step('저장', () async {
    await _key(t, 'input_save');
    _expect(h.st.reviews.any((r) => r.title == '미적분 1강'), '복습이 생김');
  }, target: find.byKey(const ValueKey('input_save')));
  await w.step('+ 투두', () => _tap(t, plus('투두'), '+ 투두'), target: plus('투두'));
  await w.step('제목 "원서 사진 찍기" 입력',
      () => _type(t, find.byType(TextField), '원서 사진 찍기', '투두 제목'));
  await w.step('저장', () async {
    await _key(t, 'input_save');
    _expect(h.st.todos.any((x) => x.title == '원서 사진 찍기'), '투두가 생김');
  }, target: find.byKey(const ValueKey('input_save')));
  await w.step('기한 정하기', () => _text(t, '기한 정하기'), target: find.text('기한 정하기'));
  await w.step('노드 칸', () => _key(t, 'todo_plan_node'),
      target: find.byKey(const ValueKey('todo_plan_node')));
  await w.step('영역 "공부"', () => _text(t, '공부'), target: find.text('공부'));
  await w.step('노드 "수학"', () => _text(t, '수학'), target: find.text('수학'));
  await w.step('이 노드로', () => _text(t, '이 노드로'), target: find.text('이 노드로'));
  await w.step('기한 저장', () async {
    await _key(t, 'todo_plan_save');
    _expect(h.st.bars.any((b) => b.todoId != null), '투두 계획이 생김');
  }, target: find.byKey(const ValueKey('todo_plan_save')));
  await w.look('리마인더 끝');
  w.end();
  await _recover(w);

  // W10 계정과 동기화
  w.begin('W10', '가입 → 로그인 → 올리기 → 데이터 지우고 내려받기');
  if (_server.isEmpty) {
    await w.prep('서버 없음(WALK_SERVER 미지정)', () async => throw _Blocked('서버 없음'));
  }
  await w.step('앱 바 프로필', () => _tip(t, '프로필'), target: find.byTooltip('프로필'));
  await w.step('로그인', () => _tap(t, find.widgetWithText(FilledButton, '로그인'), '로그인'),
      target: find.widgetWithText(FilledButton, '로그인'));
  await w.step('회원가입', () => _text(t, '회원가입'), target: find.text('회원가입'));
  await w.step('아이디·비밀번호 입력', () async {
    await _type(t, _field('아이디'), 'walker_${w.size}', '아이디');
    await _type(t, _field('비밀번호'), 'pw-1214', '비밀번호');
    await _type(t, _field('비밀번호 확인'), 'pw-1214', '비밀번호 확인');
  }, target: _field('아이디'));
  await w.step('가입하고 시작하기', () async {
    await t.runAsync(() async {
      await t.tap(find.text('가입하고 시작하기'), warnIfMissed: false);
    });
    await _waitNet(t, () => !h.st.user.isGuest);
    _expect(!h.st.user.isGuest, '계정으로 들어감');
  }, target: find.text('가입하고 시작하기'));
  await w.look('가입 직후 화면');
  await _finishOnboarding(w);
  await w.step('앱 바 프로필', () => _tip(t, '프로필'), target: find.byTooltip('프로필'));
  await w.step('로그아웃', () async {
    await _text(t, '로그아웃');
    final ok = find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton));
    if (ok.evaluate().isNotEmpty) await _tapRaw(t, ok);
    _expect(h.st.user.isGuest, '게스트로 돌아옴');
  }, target: find.text('로그아웃'));
  await w.step('아이디·비밀번호 입력', () async {
    await _type(t, _field('아이디'), 'walker_${w.size}', '아이디');
    await _type(t, _field('비밀번호'), 'pw-1214', '비밀번호');
  }, target: _field('아이디'));
  await w.step('로그인', () async {
    await t.runAsync(() async {
      await t.tap(find.widgetWithText(FilledButton, '로그인'), warnIfMissed: false);
    });
    await _waitNet(t, () => !h.st.user.isGuest);
    _expect(!h.st.user.isGuest, '로그인됨');
  }, target: find.widgetWithText(FilledButton, '로그인'));
  await w.look('로그인 직후 화면');
  await _finishOnboarding(w);
  final nodesBefore = h.st.nodes.length;
  final barsBefore = h.st.bars.length;
  await w.step('앱 바 프로필', () => _tip(t, '프로필'), target: find.byTooltip('프로필'));
  await w.step('동기화', () => _text(t, '동기화'), target: find.text('동기화'));
  await w.step('올리기', () async {
    await t.runAsync(() async {
      await t.tap(find.text('올리기'), warnIfMissed: false);
    });
    await _waitNet(t, () => h.st.user.syncRevision != null);
    _expect(h.st.user.syncRevision != null, '서버 판이 생김');
  }, target: find.text('올리기'));
  final back = find.descendant(of: find.byType(AppBar), matching: find.byType(IconButton)).first;
  await w.step('뒤로(<)', () => _tap(t, back, '뒤로 버튼'), target: back);
  await w.step('데이터 초기화', () => _key(t, 'profile_reset_data'),
      target: find.byKey(const ValueKey('profile_reset_data')));
  await w.step('지우기', () async {
    await _key(t, 'profile_reset_confirm');
    _expect(h.st.nodes.isEmpty, '데이터가 비었음');
  }, target: find.byKey(const ValueKey('profile_reset_confirm')));
  if (find.byTooltip('프로필').evaluate().isNotEmpty &&
      find.text('동기화').evaluate().isEmpty) {
    await w.step('앱 바 프로필', () => _tip(t, '프로필'), target: find.byTooltip('프로필'));
  }
  await w.step('동기화', () => _text(t, '동기화'), target: find.text('동기화'));
  await w.step('내려받기', () async {
    await t.runAsync(() async {
      await t.tap(find.text('내려받기'), warnIfMissed: false);
    });
    await _waitNet(t, () => h.st.nodes.isNotEmpty || find.byType(AlertDialog).evaluate().isNotEmpty);
  }, target: find.text('내려받기'));
  if (find.byType(AlertDialog).evaluate().isNotEmpty) {
    await w.step('창에서 서버 것 쓰기', () async {
      await _text(t, '서버 것 쓰기');
      await _waitNet(t, () => h.st.nodes.isNotEmpty);
    });
  }
  await w.step('(확인) 데이터가 돌아왔는지', () async {
    _expect(h.st.nodes.length == nodesBefore && h.st.bars.length == barsBefore,
        '노드 $nodesBefore·계획 $barsBefore개로 돌아옴(지금 ${h.st.nodes.length}·${h.st.bars.length})');
  });
  w.end();

  // W10b 다른 기기(저장소가 빈 새 기기)에서 로그인 → 내려받기
  w.begin('W10b', '다른 기기(빈 저장소)에서 로그인 → 내려받기');
  final elapsed = h.wallNow;
  await w.prep('새 기기: 저장소를 비우고 앱을 처음부터 켬(시계는 그대로)', () async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
    final h2 = await AppHarness.launch(t, size: t.view.physicalSize, overrides: [
      appSeedLoaderProvider.overrideWithValue(() async => <String, dynamic>{}),
    ]);
    h2.jumpWallClock(elapsed - h2.wallNow);
    h2.n.refreshClock();
    await _settle(t);
    w.h = h2;
  });
  final h2 = () => w.h;
  await w.step('아이디·비밀번호 입력', () async {
    await _type(t, _field('아이디'), 'walker_${w.size}', '아이디');
    await _type(t, _field('비밀번호'), 'pw-1214', '비밀번호');
  }, target: _field('아이디'));
  await w.step('로그인', () async {
    await t.runAsync(() async {
      await t.tap(find.widgetWithText(FilledButton, '로그인'), warnIfMissed: false);
    });
    await _waitNet(t, () => !h2().st.user.isGuest);
    _expect(!h2().st.user.isGuest, '로그인됨');
  }, target: find.widgetWithText(FilledButton, '로그인'));
  await w.look('로그인 직후 화면');
  await _finishOnboarding(w);
  await w.step('앱 바 프로필', () => _tip(t, '프로필'), target: find.byTooltip('프로필'));
  await w.step('동기화', () => _text(t, '동기화'), target: find.text('동기화'));
  await w.step('내려받기', () async {
    await t.runAsync(() async {
      await t.tap(find.text('내려받기'), warnIfMissed: false);
    });
    await _waitNet(t, () => h2().st.bars.isNotEmpty || find.byType(AlertDialog).evaluate().isNotEmpty);
  }, target: find.text('내려받기'));
  if (find.byType(AlertDialog).evaluate().isNotEmpty) {
    await w.step('창에서 서버 것 쓰기', () async {
      await _text(t, '서버 것 쓰기');
      await _waitNet(t, () => h2().st.bars.isNotEmpty);
    });
  }
  await w.step('(확인) 데이터가 왔는지', () async {
    _expect(h2().st.nodes.length == nodesBefore && h2().st.bars.length == barsBefore,
        '노드 $nodesBefore·계획 $barsBefore개(지금 ${h2().st.nodes.length}·${h2().st.bars.length})');
  });
  w.end();
}

void main() {
  setUpAll(() async {
    Directory(_outDir).createSync(recursive: true);
    for (final s in _sizes.keys) {
      final f = File('$_outDir/notes_$s.jsonl');
      if (f.existsSync()) f.deleteSync();
    }
    await _loadFonts();
  });

  for (final MapEntry(key: name, value: size) in _sizes.entries) {
    testWidgets('walk $name', (t) async {
      FirstRunGate.enabled = true;
      CoachmarkAutoStart.enabled = true;
      addTearDown(() {
        FirstRunGate.enabled = false;
        CoachmarkAutoStart.enabled = false;
      });
      if (_server.isNotEmpty) HttpOverrides.global = null;
      final h = await AppHarness.launch(
        t,
        size: size,
        overrides: [
          if (_server.isEmpty) ...AppHarness.offlineServer,
          appSeedLoaderProvider.overrideWithValue(() async => <String, dynamic>{}),
        ],
      );
      final w = _Walk(t, h, name);
      try {
        await _walkAll(w);
      } finally {
        try {
          await w.h.dispose();
        } catch (_) {}
        _drain(t);
      }
    }, timeout: const Timeout(Duration(minutes: 10)));
  }
}
