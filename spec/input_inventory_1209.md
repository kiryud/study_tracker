# 입력 목록: 사용자가 무엇을 어디서 넣고, 그것이 어떻게 저장되는가 (2026-12-09)

코드(커밋 c3b55cd)를 읽어 적은 사실이다. 고친 것은 없다. 번호로 "P3 고쳐"처럼 지시하면 대기열 항목으로 만든다.
코드 위치: 입력 동작은 `lib/feature/local/provider/app_state_provider.dart`, 저장 모양은 `lib/models/domain_models.dart`·`node_tree.dart`·`periodic_review.dart`·`calendar_marks.dart`.

## 가. 입력이 있는 것

| 번호 | 무엇을 넣나 | 어디서 | 저장되는 것 | 대상을 가리키는 방법 |
|---|---|---|---|---|
| I1 | 측정(포모도로·스톱워치) | 트래커 | TrackerLogEntry: 세션, 시작·끝 일시, 종류(글자), 제목, 등록 여부, 구간 기록 | nodeId (없을 수 있음) + barId |
| I2 | 측정 중 대상 옮기기 | 트래커 | 같은 세션의 TrackerLogEntry 여러 개 | nodeId |
| I3 | 시험 측정 | 트래커 › 시험 | TrackerLogEntry에 isExam 표시 | nodeId |
| I4 | 시험 템플릿 | 트래커 › 시험 | ExamTemplate: 이름, 종류, 영역, 과목 줄(분, 쉬는 시간) | 영역은 이름 글자, 과목은 이름 글자 + laneId |
| I5 | 대상 없이 잰 측정에 대상 붙이기 | 트래커 기록, 대시보드 | 그 세션의 TrackerLogEntry에 nodeId·barId를 넣고 등록 표시 | nodeId + barId |
| I6 | 한 일 (직접 적기) | 플래너 | PlannerRecord: 날짜만 또는 시작·끝 일시, 제목, 분량(글자) | laneId + barId |
| I7 | 계획 막대 | 플래너 | PlanBar: 제목, 종류(글자), 기간(날짜 또는 일시), 진도 done/total/단위, 복습 연결, 투두 연결 | laneId |
| I8 | 시각 있는 일정 | 플래너 주·일 보기 | ScheduleBlock: 시작·끝 일시, 제목 | laneId |
| I9 | 확인 필요 판단(했음 / 못 했음) | 플래너, 대시보드 | PlanCheckItem의 상태 값 | laneId + planId(선택) |
| I10 | 사유 | 플래너 | ReasonPeriod: 기간(날짜), 글 | 없음 |
| I11 | 기간 템플릿 | 플래너 › 템플릿 | PeriodTemplate: 이름, 기간, 색, 요일별 틀(요일마다 글자 한 줄, 예 "수업 9–13"), 메모 | 없음 |
| I12 | 날짜 항목, D-day | 플래너 › 템플릿 | DateItem, DDay | 없음 |
| I13 | 영역·노드 만들기, 순서, 옮기기, 기간, 색, 노드별 포모도로 시간, 만료·삭제 | 영역 관리, 나에게 맞추기 | TreeNode | 부모 nodeId |
| I14 | 영역 우선순위(위아래 순서) | 영역 관리 | PeriodPriorityRule: 기간, 영역 순서, 영역 안 순서 | 영역 nodeId, 안쪽은 laneId |
| I15 | 목표 그래프: 진도 +1, 완료 표시, explain 글 추가 | 영역 관리 › 목표 그래프 | GoalNode의 done, completed, notes | GoalNode 자기 id |
| I16 | 루틴 만들기 | 리마인더 | RoutineEntry: 제목, 요일, 수량 단위·목표, 시작일 | nodeId (선택) |
| I17 | 루틴 체크, 수량 | 리마인더, 대시보드 | RoutineEntry.doneDays(날짜 묶음), qtyDay·qtyVal(하루치 하나) | — |
| I18 | 간격 복습 만들기, 완료, 미루기 | 리마인더 | ReviewEntry: 제목, 단계, 예정일, 미룬 횟수, 상태 | laneId (선택) |
| I19 | 일일·주간 복습 체크 | 리마인더 | PeriodicReviewMark: 종류, 날, 체크한 nodeId 묶음, 미룬 횟수 | nodeId |
| I20 | 투두 만들기, 완료, 기한 | 리마인더 | TodoEntry: 제목, 완료 여부. 기한을 정하면 PlanBar가 생기고 todoId로 이어짐 | nodeId (선택) |
| I21 | 회고 | 분석 › 회고 | RetroDocument: 날짜, 제목, 단위들(조건, 그 시점 수치, 생각) | 조건 안에 들어 있음 |
| I22 | 분석 보기 저장 | 분석 | CustomAnalysisView: 이름, 기간, 줄 목록 | laneId 목록 |

## 나. 데이터에는 있는데 앱에서 넣는 방법이 없는 것 (시드 데이터로만 존재)

| 번호 | 무엇 | 저장 모양 |
|---|---|---|
| N1 | 노드 연결 "같은 것" | NodeLink(a, b, kind). 만드는 동작이 없고, 노드를 지울 때 같이 지우는 코드만 있음 |
| N2 | 목표 그래프의 노드 만들기, 선행(seq)·연관(rel) 연결, 관문 | GoalNode, GoalEdge, SequenceGate. 만드는 동작이 없음 |
| N3 | 되어야 하는 것(목표 문장, 예 "100분에 84점 이상") | GoalNode.goals(글자 목록). 넣거나 고치는 동작이 없음 |
| N4 | 분량 총량(예 40강) | GoalNode.total·unit. 고치는 동작이 없음(계획 막대의 total은 계획을 만들 때 넣음) |

## 다. 사용자가 말했지만 데이터에 자리가 없는 것

| 번호 | 무엇 | 사용자 말 |
|---|---|---|
| M1 | "되었다"를 확인한 결과(점수, 오답 수 등) | "해야 하는 일을 해냈다랑 내가 어떤 상태가 되었다가 다르기 때문에 그거를 분리해 가지고" (12/9) |
| M2 | 수면·등교처럼 공부가 아닌 것의 시간 기록 | "수면 시간도 기록을 할 거고요 … 학교 다니는 시간 같은 것도 하나하나 기록이 될 거예요. 그거 자체가 이미 계획에서 루틴으로서 등록이 가능한 거니까." (12/9) 지금 루틴은 했음과 수량만 남기고 시간은 남기지 않는다. 기간 템플릿의 수업 시간은 글자라서 기록과 견줄 수 없다 |
| M3 | 과목 아래 항목으로서의 시험 | "그중 하나가 시험인 걸로 해야 한다고" (12/9). 지금은 과목 노드의 측정 기록에 isExam 표시 |
| M4 | 사용자가 정하는 목표 기준(매일 가용 시간의 80%, 주 4회 운동) | 메모리 기록. 저장하는 곳 없음 |

## 라. 확인된 문제 (사실)

- P1. 대상을 가리키는 방법이 네 갈래다. nodeId(측정, 루틴, 투두, 일일·주간 복습) / laneId(계획, 일정, 한 일, 확인 필요, 간격 복습, 시험 과목, 분석 보기) / 목표 그래프 자기 id + 경로 글자 / 이름 글자(시험 템플릿의 영역·과목). 이름을 바꾸면 끊기는 곳이 있다.
- P2. "한 일"이 두 모양이다. 직접 적은 것은 PlannerRecord(laneId), 잰 것은 등록 표시가 붙은 TrackerLogEntry(nodeId).
- P3. 진도가 두 곳에 숫자로 저장된다. PlanBar.done/total과 GoalNode.done/total. 서로 이어져 있지 않고, 언제 얼마나 늘었는지 이력이 없다.
- P4. "해냈다"와 "되었다"가 GoalNode 하나에 섞여 있고 끝남 표시(completed)가 하나다.
- P5. 이력이 남지 않는 것: 루틴 수량(하루치 하나만), 간격 복습 처리(지금 단계와 미룬 횟수만), 투두를 끝낸 때, 확인 필요를 판단한 때.
- P6. 뜻이 있는 값이 글자로 저장된다. PlanBar.kind, TrackerLogEntry.kind, PlanCheckItem.kindLabel, PeriodTemplate.days, PlannerRecord.amountText, ExamStepItem.subjectName.
- P7. 사유(ReasonPeriod)는 기간과 글만 있고, 어떤 계획·확인 필요에 대한 것인지 가리키지 않는다.
- P8. 확인 필요(PlanCheckItem)는 계산이 아니라 저장된 목록이다(day, 제목, kindLabel이 복사되어 들어 있음).
- P9. 전부가 SQLite `app_store`의 한 칸에 JSON 하나로 저장된다.
