# 앱을 Go 서버에 잇기 (2026-12-14)

서버는 `backend/`(Go)에 있다. 약속은 `backend/README.md`. 먼저 그 문서와 `CLAUDE.md`, `spec/decisions.md` 2026-12-14 [말씀]을 읽는다.

결정(사용자): 동기화는 uuid가 아니라 로그인 토큰으로 주인을 정한다. 앱 전용이라 쿠키는 쓰지 않는다. 토큰은 `Authorization: Bearer <token>` 헤더로만 보낸다.

## 1. 서버 주소
- `lib/app/config/api_host_url.dart`의 `host`를 `String.fromEnvironment('API_HOST', defaultValue: 'http://localhost:8080')`로 바꾼다. 화면은 바꾸지 않는다(주소 입력칸을 만들지 않는다).
- 빌드 예: `flutter build ... --dart-define=API_HOST=https://<기기>.<tailnet>.ts.net`

## 2. 토큰 받기·보관
- `AuthApiService.signup`/`login`이 서버 응답의 `token`을 읽어 돌려준다.
- 토큰은 로그인 계정 정보가 있는 곳에 둔다. 동기화로 서버에 올라가는 스냅샷(`exportFullSnapshot`)에 들어가면 안 된다. 들어가는지 먼저 확인하고, 어디에 둘지 보고한다.
- 서버에 연결하지 못해 오프라인으로 만든 계정은 토큰이 없다.
- 저장 형식이 바뀌면 `schemaVersion`을 올리고 `app_state_migration.dart`에 옮기는 함수를 둔다. 마이그레이션 테스트는 허락받았다(2026-12-14). 옛 판 상태(전제 조건을 expect로 먼저 확인) → 옮기기 → 새 판에 토큰 칸이 비어 있고 다른 값은 그대로인지(안쪽) 확인한다. 쓴 뒤 `spec/tests/logic_tests.md`에 의도·근거와 함께 적는다.

## 3. 동기화 요청
- `uploadSnapshot`/`downloadSnapshot`은 `Authorization: Bearer <token>` 헤더를 보내고, 본문·쿼리의 `uuid`는 보내지 않는다.
- 토큰이 없으면(오프라인 계정) 요청을 보내지 않고 실패로 돌려준다.
- 401이면 실패로 돌려준다. 이때와 토큰이 없을 때의 스낵바 문구는 "로그인이 필요해요. 다시 로그인해 주세요."(사용자 확인 2026-12-14).
- `auth_api_service.dart`의 약속 주석을 서버 README와 같게 고친다.

## 4. 끝
- `flutter analyze`, `flutter test`, `flutter build web`을 통과시킨다. 새 테스트는 허락 절차대로.
- `backend/`(사용자 지시로 Claude가 만든 서버, 문서 수정 포함 — `git status`의 backend/·spec·project_log·CLAUDE.md 변경)를 먼저 따로 커밋한다. 그다음 앱 변경을 커밋한다(메시지 한국어). push하지 않는다.
- 보고: 바꾼 파일, 토큰을 둔 곳, schemaVersion 변화, 실행 결과, 사용자 확인이 필요한 것.
