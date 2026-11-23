# data structure

> (from planning strategy & application structure)
>
> - 단순한 학습 예정 항목의 나열이 아닌 분석 가능한 `계획 - 실행 - 회고 루프`와 학습을 위한 시간·공간을 관리하는 방법론
> - 의도와 형태, 그리고 이를 뒷받침하는 데이터/화면 기준을 명확하게 서술한 전략 및 데이터 설계 문서

---

## 1. 핵심 루프 및 도메인 철학

```text
[계획 수립 및 이주 (Planner / Node)] ──> [실행 및 측정 (Time Tracker / Metric / Check)]
        ▲                                                    │
        │                                                    ▼
[주간 보고서·회고 (Analytics)] <── [유지·반복 및 상황판 (Reminder / Dashboard)]
```

- `무계획 실행 허용`: 계획 없이 비어 있는 시간대에 즉시 수행한 학습이나 기록도 동일한 트리의 하위/중간 노드에 매달려 통계와 복습 회고로 이어져야 한다.
- `기록의 통합 소유`: 시간(학습·업무), 수치(체중·운동·수면·점수·풀이량), 진도(할 일·단원 체크)를 파편화된 도구가 아닌 단일 계층 트리 위에 통합 관리한다.
- `아날로그/엑셀 플래너와 불렛저널의 결합`: 계획을 세우는 시간보다 실행을 기록하고 대조·회고하는 비중이 더 크다는 실제 플래너 사용성에 맞춰, 모든 계획은 논리적으로는 **목차 형태의 다계층 트리(`nodes`)**로 존재하면서 구조적으로는 **불렛저널처럼 기간·일정 간 노드 단위 이동(Migration)**이 가능해야 한다.

---

## 2. 다계층 통합 트리 및 플래너 구조 (Planning Hierarchy & Migration)

### 2-1. 기본 대분류 및 독립적 가변 깊이
- `초기 대분류 3축` (`depth = 1` 기본 프리셋, 유저 수정·추가 가능)
    - `개인 (Personal / Life)`: 수면, 식사, 운동, 체중/인바디, 취미 (예: 2단 — `개인 > 체중`)
    - `업무 (Work)`: 알바, 프로젝트, 직무 (예: 3단 — `업무 > 알바 > 근무`)
    - `학습 (Study)`: 전공, 시험, 어학, 자격증 (예: 5단 이상 — `학습 > 전공 > OS > 3장 > 정리`)
- `가변 깊이 원칙`
    - 대분류마다 요구하는 깊이가 다르므로 고정 단계 테이블(`depth1~5`)을 두지 않고, `자기참조 트리 (parent_id)`를 사용한다.
    - 사용자는 1단(단일 항목)부터 N단까지 원하는 깊이 어디에나 직접 기록을 연결할 수 있다.

### 2-2. 노드별 기록 타입 (`record_type`)
각 노드는 자신이 어떤 방식으로 기록되는지 안내판 역할을 하는 `record_type`을 가진다.
- `GROUP` : 하위 노드를 묶는 순수 분류 폴더 (하위 기록 합산 집계 및 접기/펼치기 대상)
- `CHECK` : 완료 여부(`is_done`)로 관리하는 이산적 진도/할 일 (단원, 소단원, 개별 태스크 등 — 수치 그래프 대상 아님)
- `TIME` : 타임 트래커로 시간을 측정하는 대상 (`is_done` 체크와 병행 가능, 목표 시간 `planned_duration_sec` 보유 가능)
- `METRIC` : 날짜별 수치를 입력하는 대상 (`unit` 단위 포함: `kg`, `%`, `점`, `p`, `문제`, `회`, `h` 등 및 목표 수치 `target_value` 보유 가능)

### 2-3. 불렛저널식 노드 이동(Migration) 및 다중 플래너 뷰 대응
- `불렛저널 상태 및 노드 이동`
    - 계획 노드는 달성 여부에 따라 `TODO(• 할 일)`, `DONE(× 완료)`, `MIGRATED(> 다음 기간으로 순연/이주)`, `RETURNED(< 상위 기간/백로그로 환원)`, `DROPPED(폐기)` 상태를 가진다.
    - 당일 일부 시간만 투입(`time_logs` 기록 생성)하고 완료하지 못한 노드를 다음 날/다음 주로 이주(`>`)시키면, 과거 날짜의 시간 기록은 그대로 보존되면서 계획 노드의 일정만 이동하고 `migration_count`(미룬 횟수)가 누적된다.
- `다중 뷰 및 전용 엑셀 플래너 뷰 데이터 지원`
    - `기본 캘린더 뷰 (연 / 월 / 주 / 일)` 및 `간트 차트 뷰`
    - `전용 엑셀 플래너 뷰`: 정사각형 그리드 기반으로 좌측에는 1행=1주 구조의 수직 주간 달력(연·월·요일)이 고정되고, 우측에는 다계층 계획 주제별 기간(`planned_start_at ~ planned_end_at`)이 표시되는 뷰를 지원하기 위해 각 노드는 **계획 시작/종료 기간**과 **트리 접기 상태(`is_collapsed`)**를 가진다.

---

## 3. 시간 관리 및 실행 측정 전략 (Time Tracker & Metric)

### 3-1. Time Tracker 측정 구조 (`1 Node : N time_logs` & 다중 중첩 세션)

```ascii
- -- -- -   -  -   -      ---- (중간중간 좀 쉬었네 : 3단 세부 집중)
---- ----   ---------     ---- (각각 국 영 수 탐   : 2단 과목 단위)
------------------------------ (수능공부           : 1단 전체 세션)
```

- `1 Node : N time_logs 기반의 순수 구간([started_at, ended_at]) 기록`
    - 하나의 계획(`node_id`)은 여러 개의 `time_logs`를 가질 수 있다(`1:N`).
    - 일시정지(`Pause`) 후 재개(`Resume`)는 별도의 복잡한 일시정지 누적 컬럼 없이, 직전 `time_log`의 `ended_at`을 기록해 닫고 동일 `node_id`(및 동일 `parent_log_id`)로 새로운 `time_log`를 시작(`started_at`)하는 것으로 처리한다.
    - 모든 로그가 순수 실행 시간 구간(`[started_at, ended_at]`)이므로, 일/주/월/연간 통계 조회 시 구간 교집합(`MIN(ended_at, 조회종료) - MAX(started_at, 조회시작)`) 연산만으로 자정 경계나 시간대별 분포를 오차 없이 산출한다.
- `다중 중첩 세션 (parent_log_id) & 즉석 노드 생성`
    - 상위 세션(예: `1단 수능공부`)을 켠 상태에서 하위 작업(`2단 수학` → `3단 세부 풀이`)을 중첩해 동시에 측정할 수 있으며, 측정 중에도 현재 노드 하위에 임시 노드를 즉석으로 추가해 바로 이어 측정할 수 있다.
    - 즉석 생성된 하위 노드도 `nodes.parent_id`로 트리에 즉시 편입되므로, 사후에 이름 변경·이동만 해도 누적 통계가 유지된다.
- `계층별 빈 시간(Gap) 산출 원칙 (부모 vs 직속 자식)`
    - **이중 합산 금지:** 부모 로그 시간과 자식 로그 시간을 단순 합산하지 않고, 각 계층에서 **해당 부모 로그의 측정 시간**과 **바로 아래 직속 자식 로그들의 합산 시간**만을 비교한다.
    - `계층 빈 시간 = 부모 로그 측정 시간 − 직속 자식 로그 합산 시간`
        - `1단(수능공부) − 2단(국+영+수+탐 합)` = 과목 간 전환 및 휴식 시간
        - `2단(각 과목) − 3단(세부 집중 합)` = 과목 학습 도중의 유휴·딴짓·막힘 시간 (`"중간중간 좀 쉬었네"`)
    - 부모 세션 없이 하위 노드만 단독 측정한 경우에는 `Materialized Path` 기반 순공 합산(Roll-up)만 산출한다.
- `부모-자식 연쇄 종료(Cascade Stop) 및 비정상 종료 복구`
    - 상위(부모) 타이머가 종료(`ended_at` 기록)되면, `parent_log_id`로 연결된 하위 활성 자식 타이머들도 동일한 `ended_at` 시각으로 즉시 일괄 종료된다.
    - 타이머 시작 즉시 `ended_at = NULL`로 기록하고 실행 중 `updated_at`을 갱신하여, 배터리 방전이나 OS 강제 종료 후 재기동 시 미완료 세션을 감지·복구한다.
- `시계 형태 및 측정 모드`
    - 시계 형태는 **원형 시계(아날로그 뽀모도로)**와 **기계식 LED(디지털)** 중 선택 가능하며, 버튼 클릭 시 현재 화면(분할화면일 경우 해당 분할 영역 전체)을 꽉 채우는 풀스크린 시계 모드를 지원한다.
    - 목표 시간 카운트다운 모드에서는 일시정지, 조기 종료, 시간 추가뿐만 아니라 **종료 시간 도달 후에도 끊기지 않고 초과 학습 시간(Overtime)을 이어서 측정**하는 설정을 지원한다.
    - 타이머 없이 **직접 시간 구간을 입력**하거나 단순히 **'학습함' 완료 기록**만 남기는 케이스도 동일하게 지원한다.
- `병렬 스플릿 (time_logs + time_splits, 시험/모의고사 모드)`
    - `큰 타이머 (time_logs)`: 과목별 시험 제한 시간(`nodes.planned_duration_sec` 또는 커스텀 메타데이터)을 기준으로 전체 시험의 총 경과 시간을 측정한다.
    - `세부 스플릿 (time_splits)`: 실행 중 버튼(`Lap`/`Split`)을 누를 때마다 구간 시간과 사용자 지정 라벨(`label`)을 병렬 기록하여 문항별·지문별·과목별 풀이 시간을 측정한다.
- `정확도 보장 원칙`
    - `1초 +1` 카운터 대신 `started_at` 타임스탬프 차감 방식을 기본으로 하여 백그라운드 전환·분할화면에서도 오차가 없도록 한다.

### 3-2. 수치형 트래킹 (`Metric Log`)
- `대상`: 체중(인바디: 체중/골격근량/체지방률), 운동, 수면·컨디션, 시험 점수, **공부한 페이지 수(`p`), 푼 문제 수(`문제`)** 등 정량적 수치로 누적·추이 추적할 항목
- `제외 (CHECK 타입으로 분리)`: 공부한 단원·소단원·개별 할 일처럼 숫자가 아니라 **완료 여부(`is_done`)**로 관리하는 목차·진도 단위는 `CHECK` 타입 노드로 관리한다.

---

## 4. 알림(`Reminder`) 및 회고(`Analytics`) 전략

알림 예약이 필요한 주기적 요소인 **루틴(Routine)**과 **복습(Review)**은 `Reminder` 도메인에서 통합 관리하되, `발생 기준과 미이행(실패) 처리 방식이 정반대`이므로 데이터 모델을 분리한다.

### 4-1. 루틴 (Routine / Habit Tracker) — "생활·투입의 리듬 유지 및 가용 시간 도출"
- `발생 기준 (절대 주기 고정: 일 / 주 / 월 / 년)`
    - 달력과 시계에 고정되어 **매일(`DAILY`), 매주(`WEEKLY`), 매월(`MONTHLY`), 매년(`YEARLY`)** 반복해야 하는 일(Habit Tracker)을 관리한다.
    - 시험기간, 학기, 계약 기간 등 `유효 범위 (valid_from ~ valid_to)`를 가질 수 있다.
- `고정 시간 차감 기반 가용 시간 도출 (Time Budget 연동)`
    - 각 루틴은 시간 관리 전략의 5단계에 대응하는 분류(`FIXED_WORK` 업무/수강, `SLEEP` 수면, `LIFE` 식사/위생, `EXERCISE` 운동, `STUDY` 학습/취미)와 예상 소요 시간(`expected_duration_sec`)을 가진다.
    - 하루/주간 전체 시간에서 고정 루틴(`FIXED_WORK`, `SLEEP`, `LIFE`, `EXERCISE`) 시간을 차감하여 공부·취미에 배분 가능한 **실제 가용 시간**을 산출한다.
- `미이행 시 처리 (누적 안 됨 / 리셋)`
    - 어제 루틴을 못 했다고 오늘 2배로 쌓이지 않는다. 어제는 미달성(`Skip`)으로 남고, 오늘은 원래 주기에 맞춰 새로 시작되는 무한 루프이다.

### 4-2. 복습 (Review Reminder) — "학습 기억의 망각 방지"
- `발생 기준 (직전 완료 시점 기반 상대 계산)`
    - 달력이 아니라 `실제로 학습 기록이 끝난 시점`에서 파생된다. (예: 완료 후 `+1일 → +3일 → +7일 → +14일`)
- `깊은 복습(DEEP) vs 얕은 복습(SHALLOW) 및 우선순위 산정`
    - `깊은 복습 (DEEP)`: 본 학습과 동일하게 일정 시간 이상 집중할 수 있는 환경(개인 공간 등)이 준비된 상태에서 진행하는 복습 (타이머 연동)
    - `얕은 복습 (SHALLOW)`: 이동 중이나 자투리 시간을 활용해 빠르게 확인·체크하는 복습
    - 학습 계획(`nodes`)에 등록된 우선순위(`priority`)와 미이행 누적 횟수(`overdue_count`)를 결합하여 복습 큐의 우선순위를 자동 산정한다.
- `미이행 시 처리 (누적 및 3회 만료 규칙)`
    - 오늘 할 복습을 미루면 사라지지 않고 계속 누적(`OVERDUE`)되며, 다음 복습일은 `실제로 복습을 완료한 날` 기준으로 재계산된다.
    - `3회 만료 규칙 (overdue_count >= 3)`: 복습 타이밍을 3번 어기면 기억이 휘발된 것으로 간주하여 `EXPIRED` (만료된 학습) 상태로 전환하고 활성 복습 큐에서 제거한다. (좀비 리스트 누적 방지)
- `생명주기`: 정해진 회차 완료 시 `GRADUATED`(졸업), 3회 실패 시 `EXPIRED`(만료)로 끝나는 유한 루프 (`기억 정착 및 회고 트리거`)

### 4-3. 만료 데이터(`EXPIRED`) 및 `Analytics` 종합 보고서 회고 활용
- 복습이 `EXPIRED` 처리되어도 과거에 투입한 `time_logs` 시간 기록은 삭제되지 않고 유지되며, 유저는 만료 보관함에서 `재학습 (1회차로 복구)` 또는 `아카이브 (폐기)`를 선택한다.
- `Analytics (주간 보고서 및 주제·기간별 종합 분석)`:
    - `Time Tracker`(총 투입 시간 및 계층별 빈 시간 Gap), `Planner`(가용 시간 대비 계획 달성률 및 상습 이주 `migration_count` 노드), `Reminder`(루틴 달성률 및 복습 졸업 `GRADUATED` vs 휘발 `EXPIRED` 비율), `Metric`(점수·체중·풀이량 추이)을 교차 분석하여 주간 보고서 및 기간별 회고 리포트를 생성한다.

---

## 5. 공간 및 반응형 레이아웃 전략 (Space Management & Navigation)

### 5-1. 기기 기준이 아닌 `Window Bounds (dp)` 기준 분기
- 갤럭시 S, 탭, 탭+, 탭U, 폴더블 등 기기 모델명이나 `smallestScreenWidthDp`로 분기하지 않고, 분할화면(2·3분할)과 팝업창에 자동 대응하도록 `현재 앱 창에 할당된 width / height dp`만 기준으로 삼는다.

### 5-2. 스마트폰 기준점 (`width = 360dp`) 및 대시보드 위젯 규격
- `기준 해상도`: 갤럭시 S 기본 세로(`width = 360dp`)를 설계 기준점으로 삼고 정보량을 맞춘다.
- `고정 토큰 vs 가변 폭`
    - 화면 외곽 패딩(`16dp` / Medium 이상 `24dp`), 위젯 간 간격(`12dp` / `16dp`), 위젯 내부 패딩(`16dp`)은 `고정`한다.
    - 화면 폭이 넓어질 때 남는 dp는 여백이 아니라 `위젯의 가로 너비 자체`를 늘려 흡수한다.
- `대시보드 그리드 규격 (360dp 2열 기준) 및 딥링크 역할`
    - `1×1` 소형 위젯: `158 × 158dp` (내부 가용 `126 × 126dp` — 제목 1줄 + 핵심 숫자/게이지 1개 + 보조 라벨 1줄 상한)
    - `2×1` 가로 위젯: `328 × 158dp` (좌우 요약+3줄 리스트 또는 기간별/자식 노드 비교 그래프)
    - `열 수 확장 공식`: `columns = (가용 폭 / 160dp).floor()` (분할화면·태블릿 세로·가로에서 `2열 ~ 5열` 자동 가변)
    - `위젯 데이터 출처 및 상세 링크`: 대시보드 위젯은 `Time Tracker`(기간별·부모/자식 분야별 시간 그래프), `Planner`(오늘 할 일·시간별 계획·주간 일정), `Reminder`(루틴·밀린 복습 경고·오늘/주간 복습), `Analytics`(주간 보고서 요약본) 데이터를 요약 표시하며, 각 위젯 터치 시 해당 도메인 페이지의 상세 화면으로 즉시 이동한다.

### 5-3. 5대 메인 네비게이션 및 화면 모드별 분기
- `네비게이션 바 구성 및 노출 조건`
    - 메인 네비게이션은 **`Dashboard`(앱 진입점), `Time Tracker`, `Planner`, `Reminder`, `Analytics`의 5가지 페이지**를 가진다.
    - `Login`, `Signup`, `User(프로필)`, `Setting`처럼 뒤로가기(`<`, 취소/복귀)로 빠져나와야 하는 페이지에서는 네비게이션 바를 표시하지 않는다.
- `상단 AppBar 및 우측 옵션 메뉴 (End Drawer)`
    - `AppBar`: 좌측 `<` 뒤로가기(메인 진입점이 아닌 경우), 중앙 페이지 이름, 우측 프로필 버튼(`User`) 및 옵션 메뉴 버튼으로 구성된다.
    - `End Drawer`: 각 페이지마다 해당 서비스에서 필요한 동작 및 세부 뷰(예: 타이머 뷰 / 시험 타이머 뷰 / 기록 뷰 등) 목록과 `Setting` 진입 메뉴를 제공한다.
- `화면 크기(dp)에 따른 하단 / 좌측 네비게이션 전환`
    - `스마트폰 세로 모드 (width < 600dp, height >= 480dp)`: 상단 `AppBar` + 하단 `NavigationBar` (5대 메인 페이지 이동) + 우측 `End Drawer` (현재 페이지 세부 뷰/동작)
    - `스마트폰 가로 모드 (height < 480dp) 및 태블릿 / 폴더블 펼침 (width >= 600dp)`: 하단 바를 제거하고 **좌측 네비게이션(`NavigationRail` / `NavigationDrawer`)**을 활성화하며, 이때 세로 모드에서 `AppBar` 우측 옵션 메뉴(`End Drawer`)에 있던 **현재 페이지의 세부 페이지(뷰) 목록이 좌측 네비게이션에 함께 추가·확장**되어 한 번에 접근할 수 있도록 한다.

---

## 6. 데이터 저장 및 동기화 기본 원칙 (DBMS Reference)

### 6-1. 핵심 테이블 구성 및 ERD

```mermaid
erDiagram
    NODES ||--o{ NODES : "parent_id (자기참조 트리)"
    NODES ||--o{ TIME_LOGS : "1:N 시간 기록"
    NODES ||--o{ METRIC_LOGS : "1:N 수치 기록"
    NODES ||--o{ ROUTINES : "반복 루틴"
    NODES ||--o{ REVIEW_ITEMS : "복습 큐"
    ROUTINES ||--o{ ROUTINE_LOGS : "주기별 달성 기록"
    TIME_LOGS ||--o{ TIME_LOGS : "parent_log_id (중첩 세션)"
    TIME_LOGS ||--o{ TIME_SPLITS : "시험/구간 스플릿"

    NODES {
        string id PK "UUIDv7"
        string parent_id FK "상위 노드 ID (최상위는 NULL)"
        string root_id FK "최상위 대분류 ID (개인/업무/학습)"
        string path "Materialized Path (/root/parent/id/)"
        string title "노드명"
        string record_type "GROUP | CHECK | TIME | METRIC"
        string unit "METRIC 단위 (kg, %, 점, p, 문제 등)"
        boolean is_done "완료 여부 (CHECK/TIME)"
        string bullet_status "TODO | DONE | MIGRATED | RETURNED | DROPPED"
        int migration_count "불렛저널 일정 순연(>) 누적 횟수 (기본 0)"
        int priority "우선순위 (1~5, 기본 3)"
        string space_tag "공간 태그 (개인공간/공용공간/자투리)"
        string planned_start_at "계획 시작 일시/일자 (캘린더/간트/엑셀뷰)"
        string planned_end_at "계획 종료 일시/일자 (캘린더/간트/엑셀뷰)"
        int planned_duration_sec "목표 투입 시간 또는 시험 제한시간(초)"
        float target_value "METRIC 목표 수치 (Nullable)"
        boolean is_collapsed "트리/엑셀 플래너 뷰 접기 상태 (기본 false)"
        string created_at "생성 일시"
        string updated_at "수정 일시"
        string deleted_at "삭제 일시 (Soft Delete)"
    }

    TIME_LOGS {
        string id PK "UUIDv7"
        string node_id FK "측정 대상 노드"
        string parent_log_id FK "상위 중첩 세션 로그 ID (Nullable)"
        int duration_sec "순수 측정 시간(초, ended_at - started_at)"
        string started_at "시작 일시 (Timestamp)"
        string ended_at "종료 일시 (Timestamp, 실행 중이면 NULL)"
        string created_at "생성 일시"
        string updated_at "수정 일시 (실행 중 Heartbeat 겸용)"
        string deleted_at "삭제 일시"
    }

    TIME_SPLITS {
        string id PK "UUIDv7"
        string time_log_id FK "부모 타이머 세션 ID"
        string label "스플릿 라벨 (문항/지문/과목명)"
        int split_duration_sec "구간 소요 시간(초)"
        string recorded_at "스플릿 기록 일시"
        string created_at "생성 일시"
        string updated_at "수정 일시"
        string deleted_at "삭제 일시"
    }

    METRIC_LOGS {
        string id PK "UUIDv7"
        string node_id FK "측정 대상 노드"
        float value "측정 수치"
        string recorded_at "기록 일시"
        string memo "한 줄 메모"
        string created_at "생성 일시"
        string updated_at "수정 일시"
        string deleted_at "삭제 일시"
    }

    ROUTINES {
        string id PK "UUIDv7"
        string node_id FK "연결된 노드 ID"
        string routine_category "FIXED_WORK | SLEEP | LIFE | EXERCISE | STUDY"
        string cycle_type "DAILY | WEEKLY | MONTHLY | YEARLY"
        string cron_or_days "반복 규칙 (요일/일자 등)"
        string start_time "시작 예정 시각 (예: 07:00, Nullable)"
        int expected_duration_sec "회당 예상 소요 시간(초) - 가용 시간 차감용"
        string valid_from "유효 시작일"
        string valid_to "유효 종료일 (Nullable)"
        string created_at "생성 일시"
        string updated_at "수정 일시"
        string deleted_at "삭제 일시"
    }

    ROUTINE_LOGS {
        string id PK "UUIDv7"
        string routine_id FK "대상 루틴 ID"
        string target_period_key "해당 주기 식별자 (예: 2026-11-22, 2026-W47)"
        string status "DONE | SKIP"
        string completed_at "달성 체크 일시"
        string created_at "생성 일시"
        string updated_at "수정 일시"
        string deleted_at "삭제 일시"
    }

    REVIEW_ITEMS {
        string id PK "UUIDv7"
        string node_id FK "복습 대상 노드 ID"
        string review_depth "DEEP (깊은 복습) | SHALLOW (얕은 복습)"
        int priority "복습 우선순위 (1~5)"
        int stage "현재 복습 회차 (1, 2, 3, 4...)"
        string next_review_at "다음 복습 예정 일시"
        int overdue_count "미이행 누적 횟수 (>=3 이면 EXPIRED)"
        string status "ACTIVE | OVERDUE | GRADUATED | EXPIRED | ARCHIVED"
        string created_at "생성 일시"
        string updated_at "수정 일시"
        string deleted_at "삭제 일시"
    }
```

### 6-2. 계층 집계 방식 (`Materialized Path`) 및 트리 조작 규칙
- `고속 하위 집계`: `nodes.path`에 조상 경로(예: `"/root_id/parent_id/id/"`)를 함께 저장하여, 재귀 쿼리(`WITH RECURSIVE`) 없이 `WHERE n.path LIKE '/root_id/parent_id/%'` 한 줄로 임의 깊이의 하위 시간·진도를 즉시 집계한다.
- `노드 이동 및 삭제(Soft Delete) 연쇄 갱신`:
    - 노드의 상위 부모(`parent_id`)가 변경될 때는 단일 트랜잭션 내에서 해당 노드 및 하위 트리(`WHERE path LIKE :old_path || '%'`)의 `path` Prefix와 `root_id`, `updated_at`을 일괄 갱신한다.
    - 노드를 삭제할 때는 하위 트리 전체와 연결된 활성 `routines`, `review_items`의 `deleted_at`에 동일한 타임스탬프를 기록하여 유령 데이터(Ghost Data)를 방지하고 일괄 복구를 보장한다.

### 6-3. 전 테이블 동기화·복구 공통 컬럼 및 로컬 DB 분리
오프라인 우선(Local SQLite: `guest.db`, `user_UUID.db`) 저장 후 백업/동기화 및 휴지통 복구를 지원하기 위해 모든 테이블에 아래 4개 컬럼을 필수로 둔다.
- `id` : `UUIDv7` (오프라인 다중 기기 동시 생성 및 게스트 데이터 계정 병합 시 PK 충돌 방지 + 시간순 정렬 보장)
- `created_at` : 생성 일시
- `updated_at` : 수정 일시 (증분 동기화, 충돌 판단 및 실행 중 타이머 Heartbeat 기준)
- `deleted_at` : 삭제 일시 (`NULL`이면 활성, 값 존재 시 Soft Delete — 삭제 전파 및 복구 가능)
