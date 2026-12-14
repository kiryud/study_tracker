
# 개발환경 정의 및 설정

## convention

### directory structure

```
/ 
│
├─ frontend/
│   └─ flutter/
│
├─ backend/
│   ├─ .env.example
│   ├─ .env
│   ├─ init_env.py
│   ├─ docker-compose.yml
│   ├─ (optional) nginx/
│   ├─ spring boot/
│   └─ rdbms/
│
├─ .gitignore
└─ Makefile
```


### 환경변수

- 관리 방법
    - [Y] .env.example
    - [Y] .env
    - [Y] init_env.py
    - [?] github secrets
    - [N] 하드 코딩


### CICD

- CI
    - [Y] github actions

- CD
    - [?] 


## frontend

### flutter (for app)

- 특정 버전의 완성시 build 및 packaging을 거쳐 artifact를 만드는 구조
    - app의 경우 apk 혹은 aab형태로, 웹의 경우 정적 파일 기반의 directory로 만들어질 수 있다 (명령어를 통해 관리)

#### platform

- 지원 OS : android
    - [Y] [material app](https://docs.flutter.dev/ui/widgets/material)
    - [integration](https://docs.flutter.dev/platform-integration/android/setup)

- 미지원 OS : ios ipados
    - [N] [cupertino app](https://docs.flutter.dev/ui/widgets/cupertino)

- 추후 재고려 : web window linux macos

### tools

#### preview

- [android emulator](https://developer.android.com/studio/run/emulator?hl=ko)

- [hot reload](https://docs.flutter.dev/tools/hot-reload) : flutter는 개발중 실시간 UI 갱신이 가능하다

- [preview](https://docs.flutter.dev/tools/widget-previewer) : 특정 위젯의 미리보기

- [device_preview](https://pub.dev/packages/device_preview) : 애뮬레이터 없이 화면분할 확인해보기

#### test

- [testing at flutter](https://docs.flutter.dev/testing/overview)
    - flutter에서는 `unit` ⊂ `widget` ⊂ `integration`으로 구성되어있다
        - [unit test](https://docs.flutter.dev/cookbook/testing/unit/introduction)
        - [widget test](https://docs.flutter.dev/cookbook/testing/widget/introduction)
        - [integration test](https://docs.flutter.dev/cookbook/testing/integration/introduction)

- 어차피 위젯 단위로 프리뷰 활용하고 필요시 로컬 애뮬레이터, 브라우저, 윈도우 세가지 다 활용 가능해서 unit test만이라도 도입해볼 생각 하는중


#### module

- [flutter lints](https://pub.dev/packages/flutter_lints) : flutter의 linter
    - [lints](https://pub.dev/packages/lints) : dart linter

- [uuid](https://pub.dev/packages/uuid) : UUIDv7용

- [반응형 앱](https://docs.flutter.dev/ui/adaptive-responsive)

- [Material 3](https://m3.material.io/develop/flutter)

- [route](https://docs.flutter.dev/ui/navigation)
    - [go router](https://pub.dev/packages/go_router)

- [networking](https://docs.flutter.dev/data-and-backend/networking)
    - [http](https://pub.dev/packages/http)
        - [serialization](https://docs.flutter.dev/data-and-backend/serialization/json)
        - [Parse JSON in the background](https://docs.flutter.dev/cookbook/networking/background-parsing)

- [interactivity](https://docs.flutter.dev/ui/interactivity)

- [provider](https://pub.dev/packages/provider) : 기존 프로젝트 unitask에서 사용해 봄
    - [riverpod](https://pub.dev/packages/flutter_riverpod) : 빠른 적용 가능하다면 공부해보고 써보는걸 추천

- [알림 기능](https://pub.dev/packages/flutter_local_notifications) : 상단 바 푸시 알림

- [백그라운드 동작](https://pub.dev/packages/flutter_foreground_task) : 앱이 백그라운드에 가도 포그라운드에서 살릴 작업 관리하기

- [SQLite](https://docs.flutter.dev/cookbook/persistence/sqlite)
    - [flutter app의 dbms 선택 조언](https://docs.flutter.dev/data-and-backend/persistence/choose-a-database)
        - 놀랍게도 firebase는 rdbms로도 사용 가능하다고 한다 (postgresSQL을 내장시켰다고 한다)

- [home widget](https://pub.dev/packages/home_widget) : 스마트폰 화면에 위젯 만들기

#### local storage

-  secure storage
    - JWT 암호화 저장 (client side에서 OAuth2.0 OIDC 기반의 JWT를 다루진 않아 우리 서버의 access token 발급 저장소)

- local database (SQLite)
    - guest, users 등의 여러 주인이 존재할 수 있음 (학습용 기기 공유라니 다시 생각해봐도 아찔해지는 맹점이야)
        - guest.db, user_UUID.db 형태가 될 듯
    - guest로 쓰다가 다른 유저 로그인을 허용하는 경우가 있을것인가.....?
    - 일단 guest 연동시 데이터 이관 및 삭제 처리라는 정책이 어떤 의미이고 어떤 사용성을 가질지는 고민이 더 필요함


## backend

> 2026-12-14 결정: 서버는 Go 표준 라이브러리 단일 서버(`backend/`)로 만든다. 서버 규모상 역할(로그인·동기화)이 거의 없어서, 의존성 주입 같은 복잡한 프레임워크(아래 spring boot 안)가 아니라 간단한 Go를 골랐다.

1. BaaS인 supabase를 컨테이너로 간단한 백엔드로 사용하기
2. 제대로 된 백엔드 API서버 구축

### architecture

- [Y] monolithic architecture
    - user, backup service

- [N] modular monolithic architecture
    - no reason for using

- [N] micro service architecture
    - no reason for using

### Infra

- docker compose

```ascii
[monolithic 3tier backend api server]
┌───────────────────────┐                   ┌────────────────────────────────┐
│ docker network bridge │ <- RESTful API -> │ flutter app                    │
│ [80:80] [443:443]     │    (/api/*)       │                                │
│┌─────────────────────┐│                   │ [API: https://DOMAIN/api/v1/*] │
││ nginx               ││                   └────────────────────────────────┘
││ [:80 :443]          ││
│└──────────┬──────────┘│                   ┌────────────────────────────────┐
│           │           │ <- Web ---------- │ flutter web (opthinal)         │
│┌──────────┴──────────┐│    (/)            │ [URI: https://DOMAIN/PATH]     │
││ spring boot         ││ <- RESTful API -> │ [API: https://DOMAIN/api/v1/*] │
││ [:8080]             ││    (/api/*)       └────────────────────────────────┘
│└──────────┬──────────┘│
│           │           │
│┌──────────┴──────────┐│
││ postgresSQL         ││
││ [:5432]             ││
│└─────────────────────┘│
└───────────────────────┘
```

```mermaid
flowchart LR
    subgraph Client["Client"]
        direction TB
        FlutterApp["flutter app (API: https://DOMAIN/api/v1/*)"]
        FlutterWeb["flutter web (optional) (URI: https://DOMAIN/PATH)"]
    end

    subgraph Server["monolithic 3tier backend api server"]
        direction TB
        subgraph Docker["docker network bridge (80:80, 443:443)"]
            direction TB
            Nginx["nginx (:80, :443)"]
            SpringBoot["spring boot (:8080)"]
            Postgres["postgresSQL (:5432)"]
            database[("database")]

            Nginx <--> SpringBoot
            SpringBoot <--> Postgres
            Postgres <--> database
        end
    end

    FlutterApp <-->|"RESTful API (/api/*)"| Nginx
    FlutterWeb <-->|"Web (/)"| Nginx
    FlutterWeb <-->|"RESTful API (/api/*)"| Nginx
```

### web server

- [?] nginx
    - for multi spring boot container
        - 단일 스프링부트 서버면 톰캣과 스프링 시큐리티로 https 강제까지 다 대응 가능하다
    - for flutter web

- DNS, hosting
    - [duckdns.org](https://www.duckdns.org) : `kiryud.duckdns.org` letsencrypt 공식 지원이라 certbot 가능
    - [github student developer pack](https://education.github.com/pack) : `kiryud.me`
    - `cloudflare` : 도메인은 필요하지만 홍콩, 일본쪽 알아보면 온프레미스 기준 무료 호스팅 제한적으로 가능하다

### web application server

- [Y] spring boot
    - JAVA
    - Gradle

### DBMS

- [?] redis
    - no reason for using or not

- [Y] rdbms
    - user service
    - sync & backup data service
        - 정식 데이터 설계(`spec/data_structure.md` 10장)는 `device_id` 기반 행(Row) 단위 동기화 및 `sync_conflicts` 수동 해결 구조로 확정
        - 단, 1차 배포(MVP) 단계에서는 로컬 SQLite(`guest.db`, `user_{UUIDv7}.db`) 완전 동작을 우선하고 수동 스냅샷 백업/전체 동기화부터 단계적으로 적용
