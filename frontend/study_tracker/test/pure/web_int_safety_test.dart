// 웹(JS)에서 정수가 VM과 달라지는 곳: 비트 연산은 32비트, 정수는 2^53까지만
// 정확하다. VM과 Chrome 양쪽에서 같은 결과를 내는지 본다.
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/core/utils/boot_id.dart';
import 'package:study_tracker/core/utils/fingerprint.dart';
import 'package:study_tracker/core/utils/monotonic_clock.dart';

void main() {
  test('단조 시계: 만들 때 터지지 않고, 실행 식별값은 16바이트 16진수', () {
    final boot = MonotonicClock.instance.boot;
    expect(boot, isA<ExactBootId>());
    expect((boot as ExactBootId).value, matches(RegExp(r'^run-[0-9a-f]{32}$')));
  });

  test('지문: 32비트 FNV-1a가 VM·웹에서 같은 값', () {
    expect(fingerprintOf(''), '0:811c9dc5');
    expect(fingerprintOf('a'), '1:e40c292c');
    expect(fingerprintOf('foobar'), '6:bf9cf968');
    // 여러 바이트 UTF-8: 곱셈이 2^32를 넘는 단계가 많다
    expect(fingerprintOf('수학 개념 — 12/1'), '22:2171a1ff');
  });
}
