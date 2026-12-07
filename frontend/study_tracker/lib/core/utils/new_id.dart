import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// 새 데이터 id: `[prefix]_(uuid v4)`. 시각으로 만들면 같은 밀리초에 둘을
/// 만들 때 겹치므로 모든 새 id는 여기서 만든다.
String newId(String prefix) => '${prefix}_${_uuid.v4()}';
