# study_tracker 서버

계정(가입·로그인)과 동기화(앱 상태를 통째로 올리기·내려받기)만 맡는 서버다.
서버 규모상 역할이 거의 없어서 의존성 주입 같은 복잡한 프레임워크 없이 **Go 표준 라이브러리만** 쓴다(2026-12-14 결정).
외부 패키지는 없다.

## 앱과의 약속

`frontend/study_tracker/lib/feature/remote/service/auth_api_service.dart` 를 그대로 따른다.

| 요청 | 보내는 것 | 받는 것 |
|---|---|---|
| `POST /api/v1/auth/signup` | `{id, nick, pw}` | 201 `{uuid, nick, token}` · 이미 있으면 409 |
| `POST /api/v1/auth/login` | `{id, pw}` | 200 `{uuid, nick, token}` · 틀리면 401 |
| `POST /api/v1/sync/upload` | 헤더 `Authorization: Bearer <token>`, 본문 `{baseRevision, force, snapshot}` | 200 `{revision}` · 서버 판이 앞서면 409 |
| `GET /api/v1/sync/download` | 헤더 `Authorization: Bearer <token>` | 200 `{revision, snapshot}` · 없으면 404 |
| `GET /api/v1/health` | | 200 `{status: "ok"}` (터널 확인용) |

- `uuid` 는 앱의 `offlineUuid('id', 아이디)` 와 같은 값(UUIDv5)이다. 서버 없이 만든 계정과 같은 프로필 DB를 연다.
- 동기화의 주인은 로그인 토큰으로 정한다(2026-12-14 결정). 토큰이 없거나 틀리거나 만료되면 401. 요청에 `uuid`를 따로 보내면 토큰 주인과 같아야 하고, 다르면 403.
- `baseRevision` 이 null이면 서버 판 0으로 본다. `force` 면 판을 무시하고 덮어쓴다.
- 비밀번호는 PBKDF2-SHA256(60만 번)으로 저장한다. 토큰은 HS256 JWT(30일).

## 실행

```sh
# 맥미니가 Apple 실리콘이면 arm64, 인텔이면 amd64
./bin/study-tracker-server-darwin-arm64            # 127.0.0.1:8080, 데이터는 ./data
# 또는 Go 1.24 이상이 있으면
go run .
```

옵션: `-addr 127.0.0.1:8080`, `-data ./data`. 환경 변수 `ADDR`, `DATA_DIR` 로도 같다.

`data/` 에 `users.json`, `secret.key`, `snapshots/<uuid>.json` 이 생긴다. 이 폴더가 서버의 전부이니 백업은 이 폴더만 하면 된다. git에 올리지 않는다.

## 밖으로 열기 (Tailscale Funnel)

```sh
tailscale funnel 8080
```

나오는 `https://<기기>.<tailnet>.ts.net` 주소를 앱 빌드 때 서버 주소로 넣는다.
서버는 127.0.0.1에서만 들으므로 같은 와이파이의 다른 기기에서 직접 붙지 않고, Funnel을 거쳐서만 들어온다.
