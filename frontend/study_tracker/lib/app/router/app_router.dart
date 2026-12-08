import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../feature/local/provider/app_state_provider.dart';
import 'app_page.dart';

final appRouter = GoRouter(
  initialLocation: AppPage.home.path,
  // 트래커 밖으로 나갈 수 없으면(시험 중, issues_1208 J-5) 딥링크·브라우저
  // 뒤로가기로 다른 페이지에 가도 홈(트래커)으로 돌린다. 로그인 화면은 둔다.
  redirect: (context, state) {
    final block = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(appStateProvider).leaveBlock;
    if (block == null) return null;
    final page = AppPage.values
        .where((p) => p.path == state.matchedLocation)
        .firstOrNull;
    if (page == null || page == .home || page.isAuth) return null;
    return AppPage.home.path;
  },
  routes: AppPage.values.map((e) {
    return GoRoute(
      name: e.name,
      path: e.path,
      builder: (context, state) => e.page,
    );
  }).toList(),
);
