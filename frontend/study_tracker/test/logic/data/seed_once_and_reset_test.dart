// 기능: 예시 데이터는 한 번만, 데이터 초기화
// 근거: CLAUDE.md:59, CLAUDE.md:69, CLAUDE.md:60
// 옮기기 전: test/seed_and_reset_test.dart
//
// 옮기기 전 머리말:
// 예시 데이터는 프로필 DB를 처음 열 때 한 번만 넣고, 데이터 초기화는 지금 프로필
// DB의 앱 데이터를 지운다(계정은 남김, 예시는 다시 안 넣음).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_tracker/app/router/app_page.dart';
import 'package:study_tracker/app/router/app_router.dart';
import 'package:study_tracker/feature/local/provider/app_state_provider.dart';
import 'package:study_tracker/feature/local/service/sqlite_service.dart';
import 'package:study_tracker/main.dart';
import 'package:study_tracker/models/app_state.dart';
import 'package:study_tracker/models/domain_models.dart';

import '../../helpers/test_data.dart';

const _seed = {
  'nodes': [
    {'id': 'A:가', 'parentId': null, 'name': '가'},
  ],
};

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<AppState Function()> _launch(
  WidgetTester t, {
  bool resetStore = true,
}) async {
  if (resetStore) SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(1280, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const ProviderScope(child: StudyTrackerApp()));
  await _settle(t);
  final c = ProviderScope.containerOf(t.element(find.byType(StudyTrackerApp)));
  return () => c.read(appStateProvider);
}

Future<void> _teardown(WidgetTester t) async {
  appRouter.go(AppPage.home.path);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

extension on AppStateNotifier {
  // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
  void setForTest(AppState s) => state = s;
}

void main() {
  group('SqliteService: 예시 넣기·데이터 지우기', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('처음 열면 넣고 표시를 남김, 다시는 안 넣음', () async {
      final db = SqliteService();
      await db.openForUser(isGuest: true, uuid: 'guest');
      expect(await db.seedIfFresh(_seed), isTrue);
      expect(
        (await db.loadCollection(SqliteService.appStateCollection))['nodes'],
        hasLength(1),
      );
      expect(
        await db.loadCollection(SqliteService.seedMarkerCollection),
        isTrue,
      );
      await db.saveCollection(SqliteService.appStateCollection, {'nodes': []});
      expect(await db.seedIfFresh(_seed), isFalse);
      expect(
        (await db.loadCollection(SqliteService.appStateCollection))['nodes'],
        isEmpty,
      );
    });

    test('이미 앱 상태가 있으면(예전 설치) 안 넣고 표시만 남김', () async {
      final db = SqliteService();
      await db.openForUser(isGuest: true, uuid: 'guest');
      await db.saveCollection(SqliteService.appStateCollection, {'nodes': []});
      expect(await db.seedIfFresh(_seed), isFalse);
      expect(
        await db.loadCollection(SqliteService.seedMarkerCollection),
        isTrue,
      );
      expect(
        (await db.loadCollection(SqliteService.appStateCollection))['nodes'],
        isEmpty,
      );
    });

    test('예시가 비어 있으면(출시) 앱 상태 없이 표시만', () async {
      final db = SqliteService();
      await db.openForUser(isGuest: true, uuid: 'guest');
      expect(await db.seedIfFresh(const {}), isFalse);
      expect(await db.loadCollection(SqliteService.appStateCollection), isNull);
      expect(
        await db.loadCollection(SqliteService.seedMarkerCollection),
        isTrue,
      );
    });

    test('지우면 앱 데이터는 없어지고 표시는 남아 다시 안 넣음', () async {
      final db = SqliteService();
      await db.openForUser(isGuest: true, uuid: 'guest');
      await db.seedIfFresh(_seed);
      await db.saveCollection('other', {'x': 1});
      await db.clearAppData();
      expect(await db.loadCollection(SqliteService.appStateCollection), isNull);
      expect(await db.loadCollection('other'), isNull);
      expect(await db.seedIfFresh(_seed), isFalse);
      expect(await db.loadCollection(SqliteService.appStateCollection), isNull);
    });

    test('프로필 DB마다 따로: 게스트에 넣어도 계정 DB는 처음이면 넣음, 지우기도 지금 DB만', () async {
      final db = SqliteService();
      await db.openForUser(isGuest: true, uuid: 'guest');
      expect(await db.seedIfFresh(_seed), isTrue);
      await db.openForUser(isGuest: false, uuid: 'u1');
      expect(await db.seedIfFresh(_seed), isTrue);
      await db.clearAppData();
      expect(await db.loadCollection(SqliteService.appStateCollection), isNull);
      await db.openForUser(isGuest: true, uuid: 'guest');
      expect(
        await db.loadCollection(SqliteService.appStateCollection),
        isNotNull,
      );
    });
  });

  group('앱: 처음 실행·데이터 초기화', () {
    testWidgets('처음 실행하면 시드 파일 데이터가 들어감', (t) async {
      final st = await _launch(t);
      final seed = TestData.seedState();
      expect(st().nodes.length, seed.nodes.length);
      expect(st().bars.length, seed.bars.length);
      expect(st().goalEdges.length, seed.goalEdges.length);
      await _teardown(t);
    });

    testWidgets('프로필 메뉴 데이터 초기화: 확인 창, 취소하면 그대로, 지우면 빈 앱, 다시 켜도 예시 없음', (
      t,
    ) async {
      final st = await _launch(t);
      expect(st().nodes, isNotEmpty);
      appRouter.go(AppPage.profile.path);
      await _settle(t);

      final item = find.byKey(const ValueKey('profile_reset_data'));
      await t.ensureVisible(item);
      await t.tap(item);
      await _settle(t);
      expect(find.text('데이터를 모두 지울까요?'), findsOneWidget);
      await t.tap(find.text('취소'));
      await _settle(t);
      expect(st().nodes, isNotEmpty);

      await t.tap(item);
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('profile_reset_confirm')));
      await _settle(t);
      expect(st().nodes, isEmpty);
      expect(st().bars, isEmpty);
      expect(st().trackerLogs, isEmpty);
      expect(st().goalNodes, isEmpty);
      await _teardown(t);

      // 같은 저장소로 다시 켜도 예시를 다시 넣지 않음
      final again = await _launch(t, resetStore: false);
      expect(again().nodes, isEmpty);
      expect(again().bars, isEmpty);
      await _teardown(t);
    });

    testWidgets('로그인 상태에서 초기화해도 계정은 남음', (t) async {
      final st = await _launch(t);
      final n = ProviderScope.containerOf(
        t.element(find.byType(StudyTrackerApp)),
      ).read(appStateProvider.notifier);
      const user = UserAccount(
        uuid: 'u1',
        userId: 'tester',
        nickname: '테스터',
        isGuest: false,
      );
      n.setForTest(st().copyWith(user: user));
      await n.resetAppData();
      await _settle(t);
      expect(st().user.uuid, 'u1');
      expect(st().user.isGuest, isFalse);
      expect(st().nodes, isEmpty);
      await _teardown(t);
    });
  });
}
