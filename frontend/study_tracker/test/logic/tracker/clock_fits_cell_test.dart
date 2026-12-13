// 기능: 시험 원·포모도로 원판: 칸 안에 그림
// 근거: CLAUDE.md:24
// 옮기기 전: test/clock_fit_ac_test.dart
//
// 옮기기 전 머리말:
// issues_1208 AC: 시험 원·포모도로 원판은 선 두께·눈금·아우라까지 칸 안에
// 그린다(칸 밖으로 나가면 쪽 넘기기 칸에 평평하게 잘린다).
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/enum/app_enums.dart';
import 'package:study_tracker/models/pomodoro_color_pair.dart';
import 'package:study_tracker/ui/pages/tracker/tracker_page.dart';
import 'package:study_tracker/ui/pages/tracker/widgets/tracker_visuals.dart';

/// 칸 [cell] 하나에 [clock]을 그리고, 칸에 들어가는 가장 큰 원(칸 가운데,
/// 지름 = 짧은 변) 밖에 칠해진 픽셀 수와 칸 안 가장자리 근처 칠해진 수
Future<({int outside, int nearEdge})> _paintedOutside(
  WidgetTester t,
  Size cell,
  Widget clock,
) async {
  const margin = 30.0;
  final key = GlobalKey();
  await t.binding.setSurfaceSize(
    Size(cell.width + 2 * margin, cell.height + 2 * margin),
  );
  addTearDown(() => t.binding.setSurfaceSize(null));
  await t.pumpWidget(
    MaterialApp(
      home: ColoredBox(
        color: const Color(0x00000000),
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: Padding(
              padding: const EdgeInsets.all(margin),
              child: SizedBox.fromSize(size: cell, child: clock),
            ),
          ),
        ),
      ),
    ),
  );
  await t.pump(const Duration(milliseconds: 100));
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final data = await t.runAsync(() async {
    final img = await boundary.toImage();
    final bytes = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    return (bytes!, img.width, img.height);
  });
  final (bytes, w, h) = data!;
  final cx = w / 2, cy = h / 2;
  final r = math.min(cell.width, cell.height) / 2;
  var outside = 0, nearEdge = 0;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final a = bytes.getUint8((y * w + x) * 4 + 3);
      if (a == 0) continue;
      final d = math.sqrt(
        math.pow(x + 0.5 - cx, 2) + math.pow(y + 0.5 - cy, 2),
      );
      // 안티에일리어싱 1px 허용
      if (d > r + 1) outside++;
      if (d > r - 3 && d <= r + 1) nearEdge++;
    }
  }
  return (outside: outside, nearEdge: nearEdge);
}

const _cells = [Size(300, 300), Size(420, 260), Size(240, 380), Size(800, 500)];

void main() {
  for (final cell in _cells) {
    testWidgets('시험 원(선 두께 포함)은 칸 안: $cell', (t) async {
      final r = await _paintedOutside(
        t,
        cell,
        const ExamRingClock(
          text: '01:23:45',
          skin: NumberSkin.plain,
          fraction: 0.6,
          color: Color(0xFF3355FF),
          track: Color(0xFFDDDDDD),
        ),
      );
      expect(r.outside, 0, reason: '원 밖으로 칠해진 픽셀');
      expect(r.nearEdge, greaterThan(0), reason: '원은 칸 짧은 변에 꽉 차게');
    });

    testWidgets('포모도로 원판(눈금·아우라 포함)은 칸 안: $cell', (t) async {
      final side = math.min(cell.width, cell.height);
      final r = await _paintedOutside(
        t,
        cell,
        Center(
          child: PomodoroDiscWidget(
            fraction: 0.3,
            lap: 1,
            isBreak: false,
            stars: 24,
            size: side,
            pair: PomodoroColorPair.builtIns.first,
            auraEnabled: true,
            fitTicks: true,
          ),
        ),
      );
      expect(r.outside, 0, reason: '눈금·아우라가 칸 밖으로');
      expect(r.nearEdge, greaterThan(0), reason: '눈금 바깥 끝이 칸에 닿음');
    });
  }
}
