# data structure

> (from planning strategy & application structure · 2026-11-26 검증 및 확정 반영)
>
> - 엑셀 기반으로 해오던 주·일 단위 `계획 → 실행·기록 → 회고` 플래너에, 엑셀로는 자동화할 수 없던 **시간 측정**을 더한 기록 앱
> - 의도와 형태, 그리고 이를 뒷받침하는 데이터/화면 기준을 명확하게 서술한 전략 및 데이터 설계 문서

---

## 0. 변경 및 확정 요약

| 구분 | 이전 / 초안 | 현재 (검증 확정) |
| --- | --- | --- |
| 트리 | 단일 트리 (`nodes.parent_id`, `path`) | **공유 가능한 트리**: 노드는 하나(`nodes`), 계획 축 / 기록 축 위치는 각각 배치(`node_placements`) |
| 세부 계획 노드 | 영구 노드와 계획 구분 모호 | 과목·주제 노드 밑에 **날짜별 일회용 하위 계획 노드** 생성. 트래커 드릴에선 **영구 노드 + 오늘/미완료(`TODO`) 계획만 노출**해 목록 오염 방지 |
| 트리 깊이·색상 | 대분류 3축 프리셋 | 프리셋 없음(초기 설정에서 직접 정의), 깊이 제한 없음, 상위 노드 `color` 자동 상속, `is_dday` 목표일 플래그 통합 |
| 기록 | `time_logs` 하나 | **측정 기록**(`time_logs`, 초 단위) + **한 일**(`activity_records`, 날짜 단위) 병행. 합산하지 않음 |
| 트래커·중첩 | "말단 노드에만 측정"과 중첩 로그 모순 | 상위 분류(`GROUP`) 진입 시점부터 부모 로그 시작·하위 중첩 허용. **트리 없이 잰 기록만** 종료 시 대상 노드에 지정 |
| 시험 모드 | `exam_plans`와 `time_logs` 연결 누락 | 시험 전체를 **부모 `time_logs` 1개**(`exam_plan_id`)로 묶고 과목별 **자식 `time_logs`**(`exam_plan_item_id`) 중첩. 쉬는 시간은 부모-자식 간 **Gap**으로 처리 |
| 측정 ↔ 한 일 | 없음 | 측정 기록 1개는 한 일 최대 1개에 연결 (`time_logs.activity_record_id`) |
| 계획 이동 | 불렛저널 이주(`>`, `<`), `migration_count` | **계획 미루기 없음.** 상태는 `TODO | DONE | DROPPED` |
| 일정(상층) | 반복만 존재, 상층 변경 충돌 미정의 | `routines`에 단발(`ONCE`) 및 취미(`HOBBY`) 추가 + `routine_exceptions`. 상층 변경으로 기존 하층 계획과 시각 겹침 시 삭제하지 않고 **`확인 필요`로 경고** |
| 복습 | 예정일 덮어쓰기만 존재(이력 증발), 미루기 한도 후 미정 | 일일·주간 반복 갱신 + **`review_logs` 완료 이력 분리** + **얕은 복습(`SHALLOW`, 원탭 완료) / 깊은 복습(`DEEP`, 기록하기·트래커 연결 완료)**. 일일 복습 3회 미루기 후엔 버튼 비활성화 및 빨간 지연 유지 |
| 회고 | 설문형 고정 질문(`answers` JSON) | 고정 질문 제거. **일자/기간 기반 입력·기록**(`created_at` 생성일시·`updated_at` 저장일시 보유) + 대상 선택(**사건 직접 입력 / 계획 기반 기록 / 무계획 기록**) + 자유 서술 |
| 확인 필요 | 소속 불명확 공용 페이지, 이름 미정 | 이름 **`확인 필요`** 확정. 정규 소속은 **`Planner` 하위 페이지**, **대시보드 위젯**과 **상단 앱 바 종 모양 알림 아이콘**에서 바로가기 진입 |
| 대시보드·문구 | 화면만 있고 ERD 누락 | `dashboard_widgets`(위젯 배치·설정), `motivation_quotes`(기본 명언 + 내 문구) 테이블 추가. 역할 중복인 `Planner > History page`는 제거 |
| 서버·동기화 | `.db` 파일 통째 백업 vs 행 단위 동기화 혼재 | 정식 스펙은 **행(Row) 단위 동기화 + `sync_conflicts` 수동 선택**. 단, **1차 배포(MVP)는 로컬 SQLite 우선 + 수동 백업/전체 동기화**부터 단계적 적용 |

---

## 1. 핵심 루프 및 도메인 철학

### 1-0. 목적 → 동작 → 데이터 → 확인할 것
- 목적: 미리 세운 계획대로 움직였는지를 기록하고 검증하는 도구. 여기에 세부 시간을 직접 측정해, 하기로 한 큰 시간 안에서 실제로 얼마나 붙어 있었는지를 덧붙여 확인할 수 있게 데이터를 쌓는다.

| 시점 | 사용자 동작 | 쌓이는 데이터 |
| --- | --- | --- |
| 미리 | 고정 일정 설정 (업무, 수강, 단발 약속 등) | `routines` (`ONCE` 포함) + 회차 예외 `routine_exceptions` |
| 미리 | 내가 추가하는 계획 (무엇을, 언제) | 과목 밑 하위 계획 노드: 기간 + 선택적 시각 + 횟수·시간 목표 (+ 선택적 `is_dday`) |
| 실행 중 | 트래커로 시간 측정 (일반 드릴 / 무선택 / 시험 모드) | `time_logs` (초 단위, 중첩), `time_splits` |
| 끝나고 | 계획대로 했음 → 계획 값이 채워진 틀을 고쳐 저장 | `activity_records` (`source = PLAN`, 계획 노드) + 계획 상태 `DONE` |
| 끝나고 | 다르게 했음 → 측정 기록 또는 직접 입력 | `activity_records` (`source = TRACKER / MANUAL`, 계획에 연결 안 함) |
| 복습 | 얕은 복습은 원탭 체크 / 깊은 복습은 트래커·기록하기로 수행 | `review_items` (다음 주기로 `due_date` 갱신) + `review_logs` |
| 언제든 | 고정 일정을 안 지킴 (연차, 휴강, 결근) | `routine_exceptions` (사후 등록 허용) |
| 일/주말 | 사건·계획기반 기록·무계획 기록을 골라 일자 기반 회고 작성 | `retrospectives` (`created_at`, `updated_at` 기록, 통계 합계는 파생) |

- 확인할 것 (분석·회고가 보여주는 것)
    1. 계획대로 했나: 계획 노드별 `DONE` (계획 기반 기록 있음) / `TODO` 그대로 / `DROPPED`
    2. 실제로 한 일: 계획 기반 기록과 따로 남긴 기록 전부. 계획과의 비교는 회고·분석에서 날짜·노드로 나란히 보여줄 뿐 연결로 묶지 않는다
    3. 얼마나 붙어 있었나: 노드별 측정 시간 (참고 정보, 판정에 쓰지 않음. `routine_id` 유무로 수업 시간과 순공 시간 분리)
    4. 고정 일정 예외: 연차·휴강·결근 목록
- 원칙
    - 계획한 시간대로 하는 것이 바람직한 기준이다. 실제로 어긋났다면(대개 다른 공부가 아니라 놀아서) 그 어긋남 자체가 다음 계획의 포석이자 회고 거리다. 데이터상 이상하게 보여야 맞고, 앱은 그 차이를 덮지 않는다.
    - 계획끼리는 시각이 겹치면 안 된다. 기록끼리도 겹치면 오류다(4-8). 계획과 기록이 다른 것은 오류가 아니다.
    - 고정 일정은 기본적으로 진행된 것으로 본다. 안 했으면 회차 예외를 붙인다(미리든 나중이든). 예외는 일정 쪽 데이터이고 한 일 기록과 같은 것이 아니다.
    - 계획을 위해 만드는 데이터와 실제 기록은 다를 수밖에 없다. 둘은 따로 쌓이고, 비교는 나중에 회고·분석에서 한다.

```text
[계획 (Planner · 계획 축)] ──> [측정 (Time Tracker · 순수 시간)]
        ▲                              │
        │                              ▼
[회고 (일자·주간 입력)] <── [한 일 기록 (Planner 기록하기 · 기록 축)] ── 측정 기록 연결
        ▲                              │
        └──── [오늘 챙기기 (Reminder · 위젯)] ◀── [확인 필요 (Planner 하위 · 알림 아이콘 · 위젯)]
```

- `계획과 기록은 다른 구조`: 계획은 계층 소유 규칙(3장)을 따르고, 기록은 사실이라 제약이 없다.
- `기록은 두 종류가 나란히`: **측정 기록**(트래커, 시작·종료 시각)과 **한 일**(플래너 기록하기, 날짜 + 선택적 대략 소요). 같은 날 둘 다 있을 수 있다. 단, **같은 시간에 서로 다른 두 가지를 했다는 기록은 오류**다(4-8 겹침 규칙).
- `트래커는 순수 시간`: 무엇을 했는지는 플래너(한 일)가 다룬다. 측정 기록은 한 일에 골라서 이어 붙인다.
- `무계획 실행 허용`: 계획 없이 바로 측정하거나 한 일을 적어도 같은 트리에 매달려 통계·회고로 이어진다.
- `회고가 목적`: 있었던 사건이나 계획 기반 기록, 무계획 기록을 돌아보며 남기는 일자·주간 회고가 핵심이다.
- `플래너의 주인공은 기간`: 간트는 보조 뷰이고, 메인은 1행 = 1주로 아래로 흐르는 수직 그리드다.

---

## 2. 공유 가능한 트리 (Nodes & Placements)

### 2-1. 원칙
- 계층은 자유롭게 설정할 수 있어야 하고, 같은 트리를 **플래너와 트래커 양쪽에서 사용 가능**해야 한다. 특정 기능 전용 트리면 기록이 제대로 남지 않는다.
- 트리는 항상 공유되는 것이 아니라 **공유 가능한** 것이다. 노드는 하나(`nodes`)이고, 어느 축에 어디 밑으로 놓일지는 축마다 정한다(`node_placements`).
    - `계획 축 (PLAN)`: 계획 세우기에서 만드는 트리. 기간·분류·대상.
    - `기록 축 (RECORD)`: 트래커 드릴과 기록하기가 함께 쓰는 트리. 실제로 한 일.
    - 배치가 하나면 한쪽 전용, 둘이면 공유. 부모가 축마다 달라도 된다(예: `OS`가 계획 축에선 `3학년 2학기` 밑, 기록 축에선 `학습 › 전공` 밑).
- 깊이 제한은 없다. 초기 대분류 프리셋도 없다. 초기 설정에서 **관심사 → 최상위 주제**를 사용자가 정하고, 쓰면서 채운다.
- 분류(예: 전공/교양)는 태그가 아니라 **노드**다.
- 상위 노드의 색상(`color`)은 별도 지정이 없는 하위 노드에 자동 상속된다. `origin_axis`로 처음 생성된 축(`PLAN | RECORD`)을 남긴다.

### 2-2. 노드 기록 타입 (`record_type`)과 일회용 세부 계획 노드
- `GROUP` : 하위 노드를 묶는 분류. 자기 고유 계획 기간 없이 하위의 합으로 표시되지만, 트래커에서 상위 노드로 진입할 때 중첩 측정의 부모 로그가 열릴 수 있다.
- `CHECK` : 완료 여부(`is_done`)로 관리하는 진도/할 일.
- `TIME` : 시간을 측정·투입하는 구체 대상.
- `METRIC` : 날짜별 수치(`unit`, `target_value`).
- **세부 계획의 생성과 트래커 드릴 노출 규칙**:
    - 같은 과목/단원을 여러 날 반복해서 계획하더라도 과거 계획 이력이 덮어써지지 않도록, 세부 계획은 기존 영구 과목·단원 노드 밑에 **날짜별 일회용 하위 계획 노드**(예: `11/26 미적분 2단원`)를 매번 새로 만들어 붙인다(`is_plan_item = true`).
    - 이 하위 계획 노드는 기록 축(`RECORD`)에도 공유되지만, **타임 트래커의 2줄 드릴 목록에서는 '영구 분류·주제 노드(`is_plan_item = false`)'와 '오늘 날짜이거나 미완료(`TODO`)인 계획 노드'만 노출**하고 기간이 지났거나 완료(`DONE`)·폐기(`DROPPED`)된 과거 일회용 계획 노드는 숨긴다(상위 과목 기준 시간 롤업·통계에는 그대로 합산됨).
- 기간을 가진 노드는 `planned_start_date ~ planned_end_date`를 갖는다. 목표일 카운트가 필요한 노드는 `is_dday = true`를 켜서 대시보드·플래너 D-day로 노출한다.
- 계획에는 선택적으로 시각(`planned_start_time`, `planned_end_time`)을 둘 수 있다. **계획끼리 시각이 겹치면 안 된다**(고정 일정과도 마찬가지).

### 2-3. 트리 조작 권한
- **화면 수 최소화 원칙:** 별도의 `프로필 › 관심사·주제 관리` 화면으로 분리하지 않고, **플래너와 트래커 양쪽에서 노드의 추가 및 구조 관리(이름 변경, 이동, 합치기, 삭제, 축 배치)를 바로 수행**할 수 있게 한다.
- 그리드 머리의 접기·펼치기(`is_collapsed`)는 보기 상태이며 구조 변경이 아니다. 축마다 따로 저장된다.

### 2-4. 계획 상태
- 계획 노드는 `TODO`, `DONE`, `DROPPED` 상태를 가진다(영구 분류 노드는 `NULL`).
- `계획대로 했음`으로 기록하면 `DONE`이 된다. `다르게 했음`으로 남긴 기록은 계획 상태를 바꾸지 않는다(계획은 `TODO`로 남고, 사용자가 `DROPPED` 처리하거나 그대로 둔다).
- **계획 미루기(이주)는 없다.** 미루기는 일일 복습에만 있다(5-2).

---

## 3. 계층 소유와 일정 (Layers & Schedules)

### 3-1. 4계층과 카테고리 대응
- 순서:
    1. `일정` (`FIXED_WORK` — 수업, 근무, 알바, 단발성 약속·병원 등 남과 약속한 고정 시간)
    2. `생활 패턴` (`SLEEP`, `LIFE` — 수면, 식사, 씻기·개인정비)
    3. `기본 관리` (`EXERCISE`, `HOBBY` — 운동, 취미)
    4. `세부 계획` (`STUDY` 루틴 및 계획 `nodes`)
- **하층을 작성하는 중에는 상층을 바꿀 수 없다.** 예: 수업 10–17 위에 공부 11–18을 놓을 수 없다.
- 상층 일정 자체는 사후에도 바꿀 수 있다(연차·휴강·시간 변경·단발 일정 추가). 만약 **상층 일정을 변경·추가하여 이미 작성해 둔 하층 세부 계획과 시각이 겹치게 되면**, 기존 하층 계획을 임의로 삭제하거나 저장을 막지 않고 **`확인 필요` 페이지에 겹침 경고로 올려** 사용자가 직접 조정하게 한다.

### 3-2. 일괄 설정, 단발 일정, 개별 회차 예외
- 일정은 **반복 일괄 설정**, **비반복 단발 설정**, **개별 회차 예외**를 모두 지원한다.
    - 일괄 및 단발: `routines` (`cycle_type`: `ONCE | DAILY | WEEKLY | MONTHLY | YEARLY`, 요일/일자 규칙, 시작 시각, 소요, 유효 기간)
    - 개별 회차 예외: `routine_exceptions` (특정 회차 `CANCEL | MOVE | ADD`). 회차가 지난 뒤에도 등록할 수 있다(결근, 사후 휴강 등). 예외는 일정 쪽 사실이며 한 일 기록을 대신하지 않는다.
- 24시간 계획표는 일 단위와 주 단위 모두에서 일정 설정을 지원한다.

### 3-3. 가용 시간
- `최대 가용 시간 = 24h − 고정 일정 시간`. 표시용 기준값이다.
- 일정 사이의 짧은 틈을 가용 시간으로 칠지는 **사람이 판단**한다. 앱은 실제 가용 시간을 계산하지 않는다. 그 틈에 한 일은 계획 없이 바로 측정해 기록으로 남기는 것이 목적이다.

---

## 4. 측정과 기록 (Time Tracker & Activity Records)

### 4-1. 측정 기록 (`time_logs`)
- 트래커는 **순수 시간**만 다룬다. `node_id`는 nullable이다.
    - 트리를 고르지 않아도 시작 버튼은 항상 보인다.
    - 트리 없이 측정을 끝내면 **결과 창**에서 대상 노드를 지정하거나 새로 추가한다.
    - 결과 창에서 지정하지 않으면 `확인 필요`(7장)로 간다.
- 일시정지/재개: 직전 로그의 `ended_at`을 닫고 같은 `node_id`·`parent_log_id`로 새 로그를 연다.
- 통계는 구간 교집합(`MIN(ended_at, 조회종료) − MAX(started_at, 조회시작)`)으로 계산한다. 하루 경계는 사용자 설정(8장)을 따른다.
- 수업·근무 같은 고정 일정 시간도 측정으로 남길 수 있으며, `time_logs.routine_id` 연결 여부로 분석에서 **수업(일정) 시간과 순수 공부 시간을 분리 집계**한다.

### 4-2. 트리 드릴과 중첩 세션
- 상위 분류(`GROUP`) 노드에 진입하는 순간부터 그 노드의 부모 로그가 시작되며, 하위 노드로 파고들면 자식 로그가 상위 로그 안에 중첩으로 시작된다(`parent_log_id`).
- 부모-자식 로그의 겹침은 겹침이 아니다. 단, **자식 로그의 노드는 반드시 부모 로그 노드의 하위**(기록 축)여야 한다. 다른 가지의 노드로 옮기면 현재 가지를 끝내고 그 노드의 조상부터 다시 쌓는다.
- 화면의 드릴 영역은 2줄: 윗줄은 경로가 쌓이고, 아랫줄은 하위 노드(영구 노드 + 오늘/미완료 계획 노드) 나열 + 오른쪽 끝에 고정된 `+`(즉석 추가).
- 중첩 계층·시간 UI는 **대안 A(경로 칩 내 시간 통합)**와 **대안 B(접이식 바텀시트 분리)**를 목업으로 비교한 뒤 최종 선택한다.
- `계층 빈 시간(Gap) = 부모 로그 시간 − 직속 자식 로그 합`. 저장하지 않고 매번 계산한다.
- 부모가 끝나면 자식도 같은 `ended_at`으로 연쇄 종료된다.
- 비정상 종료: 실행 중 `updated_at`을 하트비트로 갱신하고, 재기동 시 미완료 로그를 **마지막 하트비트 시각으로 정지**시킨다.
- 실수는 로그 삭제로 정정한다. Gap은 파생값이라 자동으로 다시 계산된다.

### 4-3. 표시 모드
- `LED`: 경과 시간을 숫자로 표시.
- `원형 (뽀모도로)`: 숫자 없이 면적만으로 남은 시간을 표시한다.
    - 설정 길이 안: 색 A 부채꼴이 줄어든다.
    - 0이 되면 알림 1회, 측정은 끊기지 않는다. 별도 "시간 추가" 동작은 없다.
    - 초과: 색 B가 12시 방향부터 차오른다. 한 바퀴를 넘으면 두 번째 바퀴를 더 진하게 겹쳐 계속 그린다.
    - 원형 모드에서는 중첩 경로·로그의 숫자도 숨긴다.
- 두 모드는 같은 자리, 같은 크기를 유지한다.

### 4-4. 시험 모드 (`exam_plans`, `exam_plan_items`, `time_logs`, `time_splits`)
- 과목별 카운트다운 + 스플릿을 지원하는 다교시 시험 프리셋 모드다.
- `exam_plans`(예: 수능 모의고사) 아래에 `exam_plan_items`(`이름 + 제한 시간 duration_sec + 선택적 다음 간격 gap_after_sec`)를 순서대로 구성한다.
- **측정 기록 저장 구조**:
    - 시험을 시작하면 시험 전체를 묶는 **부모 `time_logs` 1개**(`exam_plan_id` 기록)가 열린다.
    - 각 교시·과목이 진행되는 동안 해당 항목의 **자식 `time_logs`**(`parent_log_id` + `exam_plan_item_id` 기록)가 중첩으로 저장된다.
    - 교시 사이의 **쉬는 시간(`gap_after_sec`) 동안은 자식 로그를 열지 않으므로**, 시험 전체 부모 로그와 과목별 자식 로그 합의 차이인 **Gap(쉬는 시간)**으로 자동 분리된다.
- 각 과목 실행 중 스플릿(`time_splits`)을 누르면 해당 과목 자식 `time_logs` 아래에 문항·지문별 소요 시간이 기록된다.

### 4-5. 기록 뷰 (트래커)
- 시간순 목록이 우선이고, 노드별 합계(트리 롤업) 토글과 여러 정렬을 제공한다.

### 4-6. 한 일 (`activity_records`)
- 플래너 기록하기에서 남기는 "~했다" 기록. 만드는 경로는 셋이다(`source`).
    - `PLAN` (계획대로 했음): 계획 노드·날짜·시각이 채워진 틀을 받아 고쳐서 저장. 저장 시 계획 노드는 `DONE`이 된다.
    - `TRACKER` (다르게 했음): 그날 측정 기록을 골라 노드·시각을 채움.
    - `MANUAL` (다르게 했음): 직접 입력.
    - `TRACKER`, `MANUAL`은 계획에 연결하지 않는다. 노드는 기록 축에 놓인다.
- 공통 내용: 날짜(또는 기간) + 선택적 대략 소요(`approx_duration_sec`) + 메모. 시각은 선택(`started_at`, `ended_at`): 기록하기에서 시간대를 드래그해 만든 블록이면 채워지고, "~했다"만 남기면 비어 있다. 드래그는 1시간/30분 단위(설정), 분 단위는 직접 입력.
- **측정 기록 연결**: 그날의 측정 기록을 골라 이어 붙인다. 같은 노드로 측정된 것이 먼저 제안되고, 트리 없이 측정된 것이 아래에 나온다. 연결은 명시적이며 자동으로 묶지 않는다.
- 측정 기록 1개는 한 일 **최대 1개**에 연결된다(`time_logs.activity_record_id`). 한 일은 측정 기록 여러 개를 가질 수 있다.
- 한 일의 측정 시간은 연결된 로그의 합으로 계산하며 저장하지 않는다. 측정 기록과 대략 소요는 **하나의 합으로 더하지 않는다.**

### 4-7. 수치 기록 (`metric_logs`)
- 체중, 운동, 수면, 점수, 페이지 수, 문제 수 등. 진도(단원·할 일)는 `CHECK` 노드로 관리한다.

### 4-8. 기록 겹침 규칙
- 목적: 같은 시간에 두 가지 공부를 했다는 기록을 막는다.
- 대상: 측정 기록끼리(부모-자식 관계 제외), 한 일 시각 블록끼리, 측정 기록과 한 일 시각 블록 사이. 같은 측정 기록에서 만든 한 일(1:1 연결)은 같은 기록이라 겹침이 아니다.
- 등록을 막지 않는다. 등록할 때 경고를 띄우고, 겹친 채 저장되면 빨간 표시로 오류가 있음을 알리며 `확인 필요` 목록에 올라간다(파생, 저장하지 않음).
- 계획과 기록의 차이는 겹침 검사 대상이 아니다.

### 4-9. 기간 계획과 횟수
- 기간 계획은 큰 틀이다(예: 일주일에 수학 4번). 하루하루의 세부는 그날의 기록에만 있고, 위로는 횟수·시간·수치 합만 올라간다.
- 횟수 목표는 `target_count`(기간 내 횟수). 달성 = 기간 안에서 그 노드(하위 포함) 기록이 있는 **날의 수**. 계획한 날과 다른 날에 했어도 1회로 센다.

---

## 5. 리마인더 (Routine & Review)

### 5-1. 루틴·일정 (`routines`, `routine_logs`, `routine_exceptions`)
- 주기(`ONCE | DAILY | WEEKLY | MONTHLY | YEARLY`)와 유효 범위(`valid_from ~ valid_to`)를 가진다.
- 분류: `FIXED_WORK | SLEEP | LIFE | EXERCISE | HOBBY | STUDY`.
- 습관형 루틴의 미이행은 누적되지 않고 다음 주기에 리셋된다. 리셋 시점은 하루 경계 설정(8장)을 따른다.
- 개별 회차 예외는 `routine_exceptions`(3-2).

### 5-2. 복습 (`review_items`, `review_logs`)
- 등록 경로: 플래너 기록하기(학습 기록 저장 시 함께 등록)와 리마인더 복습 페이지 양쪽에서 추가할 수 있다.
- 주기(`cycle`): **일일 복습(`DAILY`)**과 **주간 복습(`WEEKLY`)** 두 주기를 지원한다(간격 기반 커스텀 주기는 차기 확장).
- **반복 갱신과 완료 이력 분리**:
    - 복습을 완료하면 단발로 끝나지 않고, 사용자가 수동 종료(`status = CLOSED`)하기 전까지 다음 주기(`DAILY` → 다음 날, `WEEKLY` → 다음 주)로 `due_date`가 갱신되며 `postpone_count`는 `0`으로 초기화된다.
    - 매 회차 완료 사실은 **`review_logs`** 테이블에 기록하여 대시보드 위젯(`오늘 한 복습`, `어제 안 한 복습`, `주간 복습 일정`)과 분석에서 과거 이력이 사라지지 않게 한다.
- **깊은 복습 vs 얕은 복습 (`review_depth`)**:
    - `SHALLOW` (얕은 복습 · 자투리 시간 활용): 리마인더 화면 및 홈 위젯에서 **원탭 체크**로 즉시 완료 처리된다.
    - `DEEP` (깊은 복습 · 집중 시간 할당 필요): 원탭 체크로 끝나지 않고, 리마인더에서 누르면 **플래너 기록하기 또는 타임 트래커**로 연결하여 실제 학습 시간·한 일 기록(`activity_record_id`)을 남기며 완료 처리된다.
- **미루기와 3회 한도 도달 후 처리**:
    - 미루기는 **일일 복습(`DAILY`)만** 가능하다("내일로 미루기", `postpone_count <= 3`).
    - 3회 미룬 뒤(`postpone_count = 3`)에도 수행하지 않으면 **미루기 버튼이 비활성화**되며, 자동 만료되지 않고 목록에 **빨간 지연 경고 상태**로 계속 남아 완료 또는 수동 종료(`CLOSED`)를 유도한다.

### 5-3. 리마인더 화면이 다루는 것
- 오늘 루틴(체크), 오늘 복습(얕은 복습 원탭 완료 · 깊은 복습 실행 이동 · 일일 복습 미루기), 오늘 계획(보기, 누르면 기록하기로 이동).

---

## 6. 회고 (Retrospectives)

- 회고는 시각(몇 시~몇 시) 개념 없이 **일자/기간(`period_type: DAY | WEEK`, `start_date`, `end_date`)**을 기준으로 해석되는 입력·기록 데이터다.
- 구조상 타임스탬프는 **언제 처음 생성했는지(`created_at` Datetime)**와 **언제 작성하다 저장했는지(`updated_at` Datetime)** 두 가지만 보유한다.
- **회고 대상·출처 선택 (`source_type`)**:
    1. `INCIDENT` (사건 직접 입력): 공부 기록과 무관하게 있었던 사건·이슈·컨디션 등을 직접 입력(`incident_title`)하여 회고한다.
    2. `PLAN_RECORD` (계획 기반 기록): 특정 계획을 기반으로 남긴 한 일 기록(`activity_records` where `source = PLAN`)을 선택해 회고한다.
    3. `FREE_RECORD` (무계획 기록): 계획 없이 남긴 한 일 기록(`activity_records` where `source = TRACKER | MANUAL`)을 선택해 회고한다.
- **본문 구성**: 인위적인 고정 질문지(잘한 점/아쉬운 점 등 JSON 문항)를 두지 않고, 단일 서술 본문(`content`)으로 기록한다.
- 회고 페이지(및 주간 분석)에서는 회고 작성과 함께 그 기간의 **노드별 측정 시간·한 일 자동 합계** 및 **계획 대비 실제 비교**(파생 데이터)를 나란히 참고할 수 있게 보여준다.

---

## 7. 확인 필요 (Needs Attention)

- 공식 페이지 이름: **`확인 필요`**.
- **소속 및 진입 루트**:
    - **정규 소속**: **`Planner(플래너)`의 하위 페이지** (End Drawer의 플래너 영역 안에 위치).
    - **바로가기 진입**: **대시보드의 '확인 필요 위젯'** 및 **상단 앱 바 우측의 종 모양 알림 아이콘**에서도 즉시 진입해 가져다 쓴다.
- 수집 항목 (1~5번은 조회 시 파생 계산, 6번만 테이블 저장):
    1. 노드가 지정되지 않은 측정 기록 (`time_logs.node_id IS NULL`)
    2. 한 일에 연결되지 않은 측정 기록 (`time_logs.activity_record_id IS NULL`)
    3. 기간이 끝났는데 `TODO`로 남은 계획 (계획대로 했음 기록도, 폐기도 없음)
    4. 상층 고정 일정 변경·예외 등록으로 기존 하층 세부 계획과 시각이 겹친 항목
    5. 기록 겹침 오류 (같은 시간에 서로 다른 두 기록, 4-8) · 빨간 표시 후 실제 시각 재입력
    6. 동기화 충돌 (`sync_conflicts` 미해결 행)

---

## 8. 설정, 대시보드 배치, 동기부여 문구

| 위치 | 항목 | 저장소 |
| --- | --- | --- |
| 플래너 설정 페이지 | 메인 뷰(`DEVICE`), 주 시작 요일(`ACCOUNT`, 기본 월요일), 하루 경계 시각(`ACCOUNT`, 기본 자정), 24시간 계획표 시작 시각(`ACCOUNT`), 기록 드래그 단위(`DEVICE`, 1시간 / 30분) | `settings` |
| 앱 설정 | 테마(`DEVICE`), 알림(`DEVICE`), 동기화, 데이터 내보내기, 템플릿(차기 버전) | `settings` |
| 프로필 | 계정, 초기 설정 다시 하기, 동기부여 문구 관리(기본 명언 + 내 문구 추가·선택) | `motivation_quotes` |
| 대시보드 편집 | `1x1` / `2x1` 위젯 추가·순서·대상 노드 및 기간 설정 | `dashboard_widgets` |

- **하루 경계 시각(`day_boundary`) 변경 규칙**: 설정값을 변경하더라도 이미 기록된 과거 날짜(`activity_records.record_date`, 과거 `routine_logs.target_period_key`, `retrospectives.start_date`)는 소급 변조하지 않고 보존한다. 변경 시점 이후에 새로 생성되는 기록의 기본 날짜 판정, 루틴 리셋 시점, 타임스탬프 기반 구간 집계부터 새 경계 시각을 적용한다.

---

## 9. 화면 공간 및 네비게이션

### 9-1. 기준
- 기기 모델이 아니라 현재 앱 창에 할당된 논리 픽셀(`width / height dp`)로 분기한다.
- 스마트폰 기준 `width = 360dp`. 대시보드 위젯 `1×1 = 158 × 158dp`, `2×1 = 328 × 158dp`, `columns = floor(가용 폭 / 160dp)` (2~5열).

### 9-2. 앱 바와 End Drawer
- `AppBar`: 좌측 `<`(메인 진입점이 아닌 경우, 트래커 드릴 중 포함), 중앙 페이지 이름, 우측 **종 모양 알림 버튼(`확인 필요` 항목 존재 시 빨간 점 배지 표시 → 클릭 시 `확인 필요` 이동, 아스키 도식에선 `!`)**, 프로필 버튼(아스키 도식에선 `O`), **햄버거(≡) 메뉴 버튼**.
- `≡` → `End Drawer`:
    - 5개 메인 영역(대시보드, 트래커, 플래너, 리마인더, 분석)의 전체 페이지 목록을 토글로 가진다(`확인 필요`는 플래너 하위에 정규 배치되며 하단 설정 바로 위 빠른 링크로도 노출 가능).
    - 설정 페이지로 가는 글자 링크 버튼.
- 하위 페이지로 가는 길은 End Drawer다. 뷰 전환처럼 간단한 조작은 앱 바 아래 헤더 슬롯에 둔다.

### 9-3. 네비게이션
- 메인 5개: `Dashboard`, `Time Tracker`, `Planner`, `Reminder`, `Analytics`.
- 로그인·회원가입·프로필·설정·확인 필요·계획 세우기·기록하기 등 `<`로 빠져나오는 하위/독립 페이지에는 네비게이션 바가 없다.
- `width < 600dp && height ≥ 480dp`: 하단 `NavigationBar`(아이콘 + 라벨 병행). 그 외: 좌측 `NavigationRail`, End Drawer의 세부 페이지 목록이 레일에 함께 펼쳐진다.

### 9-4. 플래너 뷰
- 단위(일/주/월)는 모든 뷰의 공통 축. 표현은 `달력` / `그리드` / `24시간 계획표`(일·주, 주간 10분·일간 1분 정밀도) / `간트`(보조).
- `그리드 뷰`:
    - 정사각형 칸 + 병합만 사용한다. 직사각형으로 늘리지 않는다.
    - 주 압축 표시 선택 가능(시작일 칸 + 끝일 칸만 남기고 중간 요일 생략, 연중 주차 번호 미표시).
    - 왼쪽 달력 고정, 오른쪽 최상위 노드마다 가로 2칸. 펼치면 상위 단계는 1칸, 말단은 2칸으로 늘어난다(2 → 3 → 4칸).
    - 머리 행 수: 폰 3행, 태블릿 4~5행. 넘는 단계는 "하위" 열에 병합.
    - 8칸을 넘으면 노드 영역만 좌우 스와이프. 달력은 고정.
    - **그리드에서는 직접 수정하지 않는다.** 수정은 계획 세우기에서만.
    - 날짜 칸에 측정 기록과 한 일을 구분해 표시(실선/점선 또는 점). 주제·분류별 색(상위 상속 포함)을 쓴다.

### 9-5. 위젯
- 홈 화면 위젯과 앱 대시보드는 같은 카탈로그를 목표로 한다.
- 홈 위젯 1차: 오늘 루틴(체크), 오늘 얕은 복습(완료)·일일 복습(미루기), 오늘 계획(보기). 타이머와 깊은 복습은 앱 안에서 수행한다.

---

## 10. 저장과 동기화

- **로컬 우선(Offline-first)**: 기기 내 SQLite(`guest.db` 및 계정별 `user_{UUIDv7}.db` 격리)가 원본이다. 서버(Spring Boot + PostgreSQL)는 **로그인과 동기화만** 담당한다.
- 게스트(로그인 없이 로컬)로 쓸 수 있고, 로그인하면 게스트 데이터를 계정에 합친다.
- **정식 동기화 모델**: 모든 동기화 대상 테이블은 `id`(UUIDv7), `device_id`, `created_at`, `updated_at`, `deleted_at`(Soft Delete)을 가지며, 같은 행이 서로 다른 기기에서 수정되면 `sync_conflicts`에 쌓고 사용자가 `확인 필요` 페이지에서 직접 선택한다.
- **구현 단계화(MVP 전략)**: 1차 배포에서는 로컬 SQLite 완전 동작 + 수동 스냅샷 백업/전체 동기화부터 우선 구현하고, 행 단위 변경분 병합과 자동 동기화는 순차 확장한다.

### 10-1. ERD

```mermaid
erDiagram
    NODES ||--o{ NODE_PLACEMENTS : "축별 배치 (PLAN / RECORD)"
    NODE_PLACEMENTS ||--o{ NODE_PLACEMENTS : "parent_placement_id"
    NODES ||--o{ TIME_LOGS : "측정 (nullable)"
    NODES ||--o{ ACTIVITY_RECORDS : "한 일"
    ACTIVITY_RECORDS ||--o{ TIME_LOGS : "측정 연결 (로그당 최대 1)"
    TIME_LOGS ||--o{ TIME_LOGS : "parent_log_id (중첩·시험교시)"
    TIME_LOGS ||--o{ TIME_SPLITS : "스플릿"
    EXAM_PLANS ||--o{ EXAM_PLAN_ITEMS : "시험 교시 구성"
    EXAM_PLANS ||--o{ TIME_LOGS : "시험 전체 부모 로그"
    EXAM_PLAN_ITEMS ||--o{ TIME_LOGS : "교시별 자식 로그"
    NODES ||--o{ METRIC_LOGS : "수치"
    NODES ||--o{ ROUTINES : "일정·루틴"
    ROUTINES ||--o{ ROUTINE_EXCEPTIONS : "개별 회차 예외"
    ROUTINES ||--o{ ROUTINE_LOGS : "주기별 달성"
    ROUTINES ||--o{ TIME_LOGS : "수업·일정 측정 구분"
    NODES ||--o{ REVIEW_ITEMS : "복습 대상"
    REVIEW_ITEMS ||--o{ REVIEW_LOGS : "회차별 복습 이력"
    ACTIVITY_RECORDS ||--o{ REVIEW_LOGS : "깊은 복습 기록 연결"
    ACTIVITY_RECORDS ||--o{ RETROSPECTIVES : "계획/무계획 기록 기반 회고"
    NODES ||--o{ RETROSPECTIVES : "주제 연결 (nullable)"
    NODES ||--o{ DASHBOARD_WIDGETS : "위젯 대상 노드 (nullable)"
    DEVICES ||--o{ SYNC_CONFLICTS : "충돌 발생 기기"

    NODES {
        string id PK "UUIDv7"
        string title "노드명"
        string record_type "GROUP | CHECK | TIME | METRIC"
        boolean is_plan_item "일회성 세부 계획 노드 여부 (기본 false)"
        boolean is_dday "D-day 노출 여부 (기본 false)"
        string unit "METRIC 단위 (nullable)"
        float target_value "METRIC 목표 (nullable)"
        string status "TODO | DONE | DROPPED (계획 노드용, 영구 분류는 NULL)"
        boolean is_done "완료 여부 (CHECK)"
        int priority "1~5, 기본 3"
        string planned_start_date "계획 시작일 DATE (nullable)"
        string planned_end_date "계획 종료일 / D-day 기준일 DATE (nullable)"
        string planned_start_time "계획 시각 HH:mm (nullable, 실행 비교 기준)"
        string planned_end_time "계획 종료 시각 HH:mm (nullable)"
        int planned_duration_sec "목표 투입 시간 (nullable)"
        int target_count "기간 내 목표 횟수 (nullable, 기록 있는 날 수)"
        string color "주제·분류 색 HEX (nullable, 상위 상속)"
        string origin_axis "최초 생성 축 PLAN | RECORD"
        string device_id FK
        string created_at
        string updated_at
        string deleted_at
    }

    NODE_PLACEMENTS {
        string id PK "UUIDv7"
        string node_id FK
        string axis "PLAN | RECORD"
        string parent_placement_id FK "같은 축의 부모 배치 (최상위는 NULL)"
        string path "축별 Materialized Path (/id/id/)"
        int sort_order "형제 순서"
        boolean is_collapsed "그리드 접기 상태 (축별)"
        string device_id FK
        string created_at
        string updated_at
        string deleted_at
    }

    TIME_LOGS {
        string id PK "UUIDv7"
        string node_id FK "nullable: 트리 없이 측정"
        string parent_log_id FK "중첩 세션 / 시험 부모 로그 (nullable)"
        string activity_record_id FK "연결된 한 일 (nullable, 로그당 최대 1)"
        string routine_id FK "고정 일정 회차 측정 시 (nullable, 수업/순공 구분)"
        string exam_plan_id FK "시험 모드 부모 로그일 때 (nullable)"
        string exam_plan_item_id FK "시험 모드 교시 자식 로그일 때 (nullable)"
        string started_at "Timestamp"
        string ended_at "Timestamp, 실행 중 NULL"
        string device_id FK
        string created_at
        string updated_at "실행 중 하트비트"
        string deleted_at
    }

    TIME_SPLITS {
        string id PK "UUIDv7"
        string time_log_id FK
        string label "문항/지문/과목명"
        int split_duration_sec
        string recorded_at "Timestamp"
        string device_id FK
        string created_at
        string updated_at
        string deleted_at
    }

    EXAM_PLANS {
        string id PK "UUIDv7"
        string node_id FK "연결 노드 (nullable)"
        string title "시험 이름"
        string device_id FK
        string created_at
        string updated_at
        string deleted_at
    }

    EXAM_PLAN_ITEMS {
        string id PK "UUIDv7"
        string exam_plan_id FK
        string node_id FK "과목 노드 연결 (nullable)"
        string name "과목·교시 이름"
        int duration_sec "제한 시간"
        int gap_after_sec "다음 교시까지 쉬는 시간 (nullable, 부모 로그 Gap으로 남음)"
        int sort_order
        string device_id FK
        string created_at
        string updated_at
        string deleted_at
    }

    ACTIVITY_RECORDS {
        string id PK "UUIDv7"
        string node_id FK "기록 축 노드 (노드 삭제 시 NULL -> 확인 필요)"
        string source "PLAN | TRACKER | MANUAL"
        string record_date "DATE"
        string end_date "DATE, 기간 기록 (nullable)"
        int approx_duration_sec "대략 소요 (nullable, 측정 합과 더하지 않음)"
        string started_at "시각 블록 시작 (nullable, 분 단위)"
        string ended_at "시각 블록 끝 (nullable)"
        string memo
        string device_id FK
        string created_at
        string updated_at
        string deleted_at
    }

    METRIC_LOGS {
        string id PK "UUIDv7"
        string node_id FK
        float value
        string recorded_at "Timestamp"
        string memo
        string device_id FK
        string created_at
        string updated_at
        string deleted_at
    }

    ROUTINES {
        string id PK "UUIDv7"
        string node_id FK "연결 노드 (nullable)"
        string title "일정·루틴 이름"
        string routine_category "FIXED_WORK | SLEEP | LIFE | EXERCISE | HOBBY | STUDY"
        string cycle_type "ONCE | DAILY | WEEKLY | MONTHLY | YEARLY"
        string rule "요일/일자 규칙 (ONCE면 NULL)"
        string start_time "시작 시각 HH:mm (nullable)"
        int expected_duration_sec "회당 소요 (nullable)"
        string valid_from "DATE (ONCE면 해당 일자)"
        string valid_to "DATE (nullable)"
        string device_id FK
        string created_at
        string updated_at
        string deleted_at
    }

    ROUTINE_EXCEPTIONS {
        string id PK "UUIDv7"
        string routine_id FK
        string occurrence_date "대상 회차 DATE"
        string kind "CANCEL | MOVE | ADD"
        string new_start_time "MOVE/ADD 시각 (nullable)"
        int new_duration_sec "(nullable)"
        string reason "연차·휴강·결근 등 (nullable)"
        string device_id FK
        string created_at
        string updated_at
        string deleted_at
    }

    ROUTINE_LOGS {
        string id PK "UUIDv7"
        string routine_id FK
        string target_period_key "예: 2026-11-26, 2026-W48 (기록 시점 하루 경계 기준)"
        string status "DONE | SKIP"
        string completed_at "Timestamp"
        string device_id FK
        string created_at
        string updated_at
        string deleted_at
    }

    REVIEW_ITEMS {
        string id PK "UUIDv7"
        string node_id FK "복습 대상 노드"
        string title "복습 항목 제목"
        string cycle "DAILY | WEEKLY"
        string review_depth "SHALLOW | DEEP (원탭 완료 vs 기록·측정 연결)"
        string due_date "현재 예정일 DATE"
        int postpone_count "일일 복습 내일로 미루기 횟수 (0~3)"
        string status "ACTIVE | CLOSED"
        string device_id FK
        string created_at
        string updated_at
        string deleted_at
    }

    REVIEW_LOGS {
        string id PK "UUIDv7"
        string review_item_id FK
        string scheduled_due_date "완료한 회차 예정일 DATE"
        string activity_record_id FK "깊은 복습 연결 기록 (nullable)"
        string completed_at "Timestamp"
        string device_id FK
        string created_at
        string updated_at
        string deleted_at
    }

    RETROSPECTIVES {
        string id PK "UUIDv7"
        string period_type "DAY | WEEK"
        string start_date "대상 일자 / 주 시작일 DATE"
        string end_date "주 종료일 DATE (DAY면 start_date와 동일 또는 NULL)"
        string source_type "INCIDENT | PLAN_RECORD | FREE_RECORD"
        string activity_record_id FK "선택한 계획기반/무계획 기록 (INCIDENT면 NULL)"
        string node_id FK "관련 노드 (nullable)"
        string incident_title "사건 직접 입력 시 제목·요약 (nullable)"
        string content "회고 자유 서술 본문"
        string device_id FK
        string created_at "최초 생성 Datetime"
        string updated_at "최종 작성·저장 Datetime"
        string deleted_at
    }

    DASHBOARD_WIDGETS {
        string id PK "UUIDv7"
        string widget_type "TRACKER_SUMMARY | TODAY_PLAN | ROUTINE | REVIEW | NEEDS_ATTENTION | WEEKLY_REPORT ..."
        string size "1x1 | 2x1"
        int sort_order "배치 순서"
        string target_node_id FK "특정 분야·주제 지정 위젯인 경우 (nullable)"
        string config_json "기간 단위·그래프 형태 등 세부 옵션 JSON"
        string device_id FK
        string created_at
        string updated_at
        string deleted_at
    }

    MOTIVATION_QUOTES {
        string id PK "UUIDv7"
        string quote_text "동기부여 문구 (1~2줄)"
        string author "출처·작성자 (nullable)"
        string kind "PRESET | CUSTOM"
        boolean is_selected "대시보드 상단 노출 여부"
        int sort_order
        string device_id FK
        string created_at
        string updated_at
        string deleted_at
    }

    SETTINGS {
        string id PK "UUIDv7"
        string key "planner_main_view, grid_week_compact, week_start, day_boundary, planner_24h_start, log_drag_snap_min(60|30), theme ..."
        string value
        string scope "ACCOUNT | DEVICE"
        string device_id FK
        string created_at
        string updated_at
        string deleted_at
    }

    DEVICES {
        string id PK "UUIDv7"
        string name "기기 이름"
        string platform "android | web | ..."
        string last_synced_at
        string created_at
        string updated_at
        string deleted_at
    }

    SYNC_CONFLICTS {
        string id PK "UUIDv7"
        string table_name
        string row_id
        string local_payload "JSON"
        string remote_payload "JSON"
        string remote_device_id FK
        string resolved_at "(nullable)"
        string resolution "LOCAL | REMOTE (nullable)"
        string created_at
        string updated_at
    }
```

### 10-2. 트리 집계와 조작 규칙
- 축별 `path`로 하위 집계: `WHERE path LIKE '/a/b/%' AND axis = :axis`. 분석에서 부모 기준 집계를 할 때는 어느 축 기준인지 명시한다.
- 부모 변경: 해당 축의 하위 배치 `path` prefix를 한 트랜잭션에서 갱신한다. 다른 축은 영향받지 않는다.
- 공유 해제: 그 축의 배치만 삭제(`deleted_at`). 노드와 기록은 남는다.
- **노드 삭제 안전장치**: 모든 배치(`node_placements`), 연결된 활성 `routines`, `review_items`에 같은 `deleted_at`을 기록한다. 반면 과거 공부 사실인 **`time_logs`와 `activity_records`는 삭제하지 않고 `node_id = NULL`로 연결만 끊어 `확인 필요` 페이지로 보낸다.**

---

## 11. UI 목업 검증 항목 및 단계별 범위

### 11-1. 목업으로 시각 비교 후 확정할 항목
- **타임 트래커 중첩 시간 표시 방식**: 대안 A(윗줄 경로 칩에 경과 시간 통합 표시) vs 대안 B(접이식 바텀시트/드로워로 계층 상세 분리).

### 11-2. 구현 단계 분리 (1차 배포 MVP vs 차기 확장)
- **1차 배포 (이번 학기 기말·원스토어 출시 범위)**
    - 로컬 SQLite(`guest.db`, `user_{UUIDv7}.db`) 기반 전체 핵심 루프 (`계획 → 측정·시험모드 → 한 일 기록 → 루틴·복습(깊은/얕은) → 일자·주간 회고 → 확인 필요 → 대시보드·분석`)
    - 반응형 레이아웃(스마트폰·태블릿 분할 화면 대응) 및 백그라운드 포그라운드 타이머 서비스
    - 계정 회원가입·로그인 및 수동 백업/전체 동기화
    - 홈 화면 위젯 1차 3종(오늘 루틴 체크, 오늘 얕은 복습 완료·미루기, 오늘 계획 보기)
- **차기 확장 (보류 · 다음 버전)**
    - 행(Row) 단위 변경분 부분 동기화 및 `sync_conflicts` UI 고도화, 백그라운드 자동 동기화
    - 템플릿 내보내기 / 가져오기
    - 홈 화면 위젯 전체 카탈로그화
    - 복습 주기 사용자 커스텀 (간격 기반 `+1, +3, +7, +14` 포함)
