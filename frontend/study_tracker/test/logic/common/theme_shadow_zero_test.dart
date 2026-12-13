// 기능: 테마: 떠 있는 버튼·대화상자·메뉴·시트·스낵바·카드 그림자 0
// 근거: CLAUDE.md:17, spec/decisions.md:35, spec/decisions.md:37
// 옮기기 전: test/bh_no_shadow_test.dart
//
// 옮기기 전 머리말:
// issues_1208b BH: 회색 그림자 없애기. 상자 선 밖으로 번지는 그림자(Material elevation,
// BoxDecoration.boxShadow)가 화면에 없어야 한다. 남기는 것: 시험 화면 지금 과목 점
// 둘레 번짐, 포모도로 원판 아우라(이 테스트는 그 화면을 보지 않는다).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tracker/app/theme/app_theme.dart';

void main() {
  test('테마: 떠 있는 버튼·대화상자·메뉴·시트·스낵바·카드 그림자 0', () {
    for (final th in [AppTheme.light, AppTheme.dark]) {
      final fab = th.floatingActionButtonTheme;
      expect([
        fab.elevation,
        fab.focusElevation,
        fab.hoverElevation,
        fab.highlightElevation,
        fab.disabledElevation,
      ], everyElement(0));
      expect(th.dialogTheme.elevation, 0);
      expect(th.dialogTheme.shadowColor, Colors.transparent);
      expect(th.dialogTheme.surfaceTintColor, Colors.transparent);
      expect(th.popupMenuTheme.elevation, 0);
      expect(th.popupMenuTheme.shadowColor, Colors.transparent);
      expect(th.menuTheme.style!.elevation!.resolve({}), 0);
      expect(th.menuTheme.style!.shadowColor!.resolve({}), Colors.transparent);
      expect(th.dropdownMenuTheme.menuStyle!.elevation!.resolve({}), 0);
      expect(th.bottomSheetTheme.elevation, 0);
      expect(th.bottomSheetTheme.modalElevation, 0);
      expect(th.bottomSheetTheme.shadowColor, Colors.transparent);
      expect(th.snackBarTheme.elevation, 0);
      expect(th.cardTheme.elevation, 0);
      expect(th.cardTheme.shadowColor, Colors.transparent);
      expect(th.cardTheme.surfaceTintColor, Colors.transparent);
    }
  });
}
