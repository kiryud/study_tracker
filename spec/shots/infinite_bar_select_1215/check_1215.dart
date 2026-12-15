// ∞ 보기 막대 선택 확인(spec/infinite_bar_select_1215.md). 테스트가 아니라 확인용
// 스크립트다. run.sh가 앱 test/ 아래에 잠깐 복사해 돌리고 지운다.
//
// 예시 데이터로 ∞ 보기(주 단위)를 열고 보기 모드로 둔 뒤, 화면에 보이는 계획
// 막대를 스크롤하지 않고 그 자리에서 누른다(막대 제목 글자 위, 막대 안 제목 아래 칸).
// 누르기 전·후를 찍고, 고른 막대(selectedBarId)·그 자리의 맨 위 위젯을 notes에 남긴다.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';

import 'helpers/app_harness.dart';

const _outDir = '../../spec/shots/infinite_bar_select_1215';

const _sizes = <String, Size>{
  'phoneP': Size(390, 844),
  'tabletL': Size(1280, 800),
};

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

/// [p]에서 누르기를 받는 쪽: 맨 위부터 위젯(렌더 객체를 만든 위젯) 이름 몇 개
List<String> _hitPath(WidgetTester t, Offset p) {
  final r = HitTestResult();
  t.binding.hitTestInView(r, p, t.view.viewId);
  final out = <String>[];
  for (final e in r.path) {
    final ro = e.target;
    if (ro is RenderObject) {
      final w = (ro.debugCreator as DebugCreator?)?.element.widget;
      final name = w?.runtimeType.toString() ?? ro.runtimeType.toString();
      if (out.isEmpty || out.last != name) out.add(name);
    }
    if (out.length >= 8) break;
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

/// 막대를 그린 위젯(제목 글자 또는 1칸 열의 세로 글자)
Finder _barLabel(String id, String title) {
  final stacked = find.byKey(ValueKey('inf_bar_stacked_$id'));
  return stacked.evaluate().isNotEmpty ? stacked : find.text(title);
}

void main() {
  setUpAll(_loadFonts);
  for (final MapEntry(key: size, value: dim) in _sizes.entries) {
    testWidgets('bar select $size', (t) async {
      final notes = File('$_outDir/notes_$size.jsonl')..writeAsStringSync('');
      void note(Map<String, Object?> m) =>
          notes.writeAsStringSync('${jsonEncode(m)}\n', mode: FileMode.append);

      final h = await AppHarness.launch(t, size: dim);
      h.n.selectMainTab(.planner);
      h.n.setPlannerSubTab(.planner);
      h.n.setCalendarViewMode(.infinite);
      h.n.setInfiniteUnit(PlannerUnit.week);
      for (var i = 0; i < 3 && h.st.plannerInputMode != .view; i++) {
        h.n.cyclePlannerInputMode();
      }
      await AppHarness.settle(t);
      // 폰 390폭은 계획 열이 화면 오른쪽 밖이다: 사용자처럼 열 영역을 왼쪽으로 민다
      if (dim.width < 600) {
        await t.dragFrom(Offset(dim.width - 20, 160), const Offset(-200, 0));
        await AppHarness.settle(t);
        note({'kind': 'prep', 'what': '열 머리를 왼쪽으로 200 밀기'});
      }
      // 모드 스낵바 등은 없음(상태로 바꿈). 막대가 보이는 화면 그대로 쓴다.
      final screen = Offset.zero & dim;
      final visible = [
        for (final b in h.st.bars)
          if (_barLabel(b.id, b.title).evaluate().isNotEmpty &&
              screen.contains(t.getCenter(_barLabel(b.id, b.title).first)))
            b,
      ];
      note({
        'kind': 'start',
        'mode': h.st.plannerInputMode.name,
        'selectedBarId': h.st.selectedBarId,
        'visibleBars': [for (final b in visible) b.title],
      });
      await _shot(t, '00_before_$size.png');

      var n = 0;
      for (final b in visible.take(3)) {
        final label = _barLabel(b.id, b.title).first;
        // 막대 누르기 영역(막대를 감싼 GestureDetector)
        final area = t.getRect(
          find.ancestor(of: label, matching: find.byType(GestureDetector)).first,
        );
        // 1) 막대 글자 가운데(걷기 W6처럼)
        // 2) 막대 안에서 막대 그림이 맨 위에 있는 첫 자리(위에서부터 10px씩 내려가며)
        Offset? inside;
        for (var y = area.top + 4; y < area.bottom && y < dim.height; y += 10) {
          final p = Offset(area.left + area.width / 2, y);
          if (_hitPath(t, p).first == 'CustomPaint') {
            inside = p;
            break;
          }
        }
        for (final (where, p) in [
          ('막대 글자 가운데', t.getCenter(label)),
          if (inside != null) ('막대 그림 안(머리줄 아래)', inside),
        ]) {
          if (!screen.contains(p)) continue;
          h.n.selectPlanBar(null);
          await AppHarness.settle(t);
          final path = _hitPath(t, p);
          await t.tapAt(p);
          await AppHarness.settle(t);
          n++;
          final file = '${n.toString().padLeft(2, '0')}_after_$size.png';
          await _shot(t, file);
          note({
            'kind': 'tap',
            'bar': b.title,
            'barDays': [b.startDay, b.endDay],
            'where': where,
            'at': [p.dx.round(), p.dy.round()],
            'hitPath': path,
            'selectedBarId': h.st.selectedBarId,
            'selectedIsThisBar': h.st.selectedBarId == b.id,
            'selectedDayIndex': h.st.selectedDayIndex,
            'file': file,
            'exception': t.takeException()?.toString(),
          });
        }
      }
      await h.dispose();
    });
  }
}
