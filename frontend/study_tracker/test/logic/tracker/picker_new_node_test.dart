import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_harness.dart';

void main() {
  group('고르기 창 새 노드', () {
    testWidgets('깊은 노드에서 + 로 만들면 그 노드 바로 아래', (t) async {
      final h = await AppHarness.launch(t);
      // 가장 깊은 노드
      final deep = h.st.tree.nodes.reduce(
        (a, b) =>
            h.st.tree.ancestors(a.id).length >= h.st.tree.ancestors(b.id).length
            ? a
            : b,
      );
      final id = h.n.addNode(parentId: deep.id, name: '오답 분석');
      final made = h.st.tree.nodeOf(id)!;
      expect(made.parentId, deep.id);
      expect(
        h.st.tree.ancestors(id).length,
        h.st.tree.ancestors(deep.id).length + 1,
      );
      expect(h.st.lanes.any((l) => l.id == id), isTrue);
      expect(h.n.addNode(parentId: deep.id, name: '오답 분석'), id);
      await h.dispose();
    });
  });
}
