import 'dart:ui' show Color;

import '../../../app/theme/app_theme.dart';
import '../../../models/app_state.dart';

/// 노드 점 색: 줄(말단)이면 줄 색, 중간 노드·루트면 영역 색. 노드가 없으면 null.
Color? nodeDotColor(AppState st, String? nodeId) {
  if (nodeId == null) return null;
  final hex = st.nodeColorHex(nodeId);
  if (hex != null) return AppColors.parseHex(hex);
  final area = st.nodeArea(nodeId);
  return area == null ? null : AppColors.areaColor(area);
}
