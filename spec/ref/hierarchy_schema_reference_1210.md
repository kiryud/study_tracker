# 복합 계층을 다루는 데이터 설계: 전문 분야의 기준 조사 (2026-12-10)

조사 자료다. 결정이 아니다. 어느 것을 쓸지는 정하지 않는다.

- 출처가 있는 내용에는 문단 끝에 [번호]를 붙였고, 번호는 맨 아래 출처 목록과 맞는다.
- "이 앱에 대면"으로 시작하는 줄은 내 생각이다. 기준으로 쓰지 않는다.
- 5장은 SQLite로 직접 재 본 숫자다.

## 0. 왜 이 분야들을 봤나

사용자가 말한 요구(`spec/decisions.md` 12/10 [말씀])를 다섯 갈래로 나누고, 갈래마다 그 문제를 직업으로 다루는 쪽의 기준을 찾았다.

| 요구 | 그 문제를 다루는 분야 |
|---|---|
| 과목의 교육과정 목차가 기준이고 개념서 목차는 그것과 같다. 강의·교재는 그 목차를 가리킨다 | 교육과정·역량 체계 교환 표준(1EdTech CASE), 한국 교육과정 성취기준 코드 |
| 같은 노드에 성격이 다른 기록(읽기 체크, 백지복습 성취도…)이 쌓이고 기록마다 담는 것이 다르다 | 학습 경험 기록 표준(xAPI) |
| 한 문제가 여러 과목·단원·개념에 걸친다. 대표 단원 + 세부 개념 | 인지 진단 평가의 문항-속성 행렬(Q-matrix) |
| 계층이 세부적으로 깊게 나뉜다 | SQL의 계층 저장 방식 |
| 종류마다 열이 다른 기록을 한 DB에 | 관계형 DB의 다형 데이터 설계(서브타입, EAV, JSON) |
| 서로 다른 목차(책, 강의, 교육과정)를 잇는다 | 지식 조직 체계(SKOS)의 체계 안 관계와 체계 사이 대응 |

## 1. 교육과정 목차: 1EdTech CASE

미국 주 교육청·대학·College Board 등이 성취기준과 역량 체계를 같은 JSON 모양으로 내보내 교환하는 표준이다. [1][2]

| 요소 | 뜻 |
|---|---|
| CFDocument | 한 과목(한 학년 또는 여러 학년)의 항목 묶음 [3] |
| CFItem | 다른 항목·문서와 이어져 체계를 이루는 진술 하나. 역량, 목표, 기준 등을 다 이것으로 부른다 [3] |
| CFItemType | 항목의 종류(예: 역량, 개념 범주) [3] |
| CFAssociation | 두 문서 또는 두 항목 사이의 관계. **부모-자식 관계도 고정된 구조가 아니라 이 관계의 한 종류로 적는다** [3] |

관계 종류(CFAssociationType) [3]:

| 종류 | 뜻 |
|---|---|
| isChildOf | 계층(예시 데이터에서 쓰임) |
| Exact Match Of | 같은 것. 파생된 항목을 원래 체계의 항목에 잇는다. 그러면 원래 항목에 붙인 자료를 다시 붙이지 않아도 된다 |
| Is Part Of | 논리적으로 다른 것 안에 들어 있음(긴 기준 안의 잴 수 있는 기술 하나) |
| Is Related To | 다른 종류로 설명되지 않는 연결 |
| Precedes | 시간·순서·학습 진행에서 앞섬. **목록의 순서와는 다르다** |
| Has Skill Level | 수준 정의(난이도 등)를 가리킴 |
| Exemplar | 그 기준을 보여 주는 자료(파일, 주소)를 가리킴. 항목이 아니어도 된다 |
| Replaced By | 새 항목으로 바뀜 |

- 세계 각국의 기준을 모은 저장소는 기준 하나하나를 전역 고유 id로 식별하고, 다른 회사의 기준 목록과는 비슷함으로 대응시킨다. [4]

**한국 교육과정 성취기준 코드**: 성취기준마다 `[12정03-05]` 같은 코드가 붙는다. 경기도교육청 정보 과목 평가도구는 문항 하나가 성취기준 하나만 재도록 일부러 섞지 않고 만들었다. 그러면서 이 방식이 여러 개념을 통합해 쓰는 모습을 다 드러내지 못할 수 있다고 스스로 적었다. [5]

- 이 앱에 대면: 사용자가 말한 "교육과정 목차 = 개념서 목차"는 CASE의 CFDocument·CFItem과 같은 자리다. 강의·교재를 목차에 잇는 것은 Exemplar, 책 목차를 교육과정 목차에 잇는 것은 Exact Match Of에 해당한다. "순서(Precedes)와 목록 순서는 다르다"는 기준은 시퀀스(선행 조건)와 드래그 순서(우선순위)를 따로 두라는 뜻과 같다. 수능 문항은 평가도구와 달리 성취기준을 섞으므로(2028학년도 통합사회·통합과학) 문항 하나가 기준 여럿을 가리키는 구조가 필요하다(3장).

## 2. 기록: xAPI (Experience API)

미 국방부 ADL이 만든 학습 경험 기록 표준이다. 기록 한 건(Statement)이 무엇으로 이뤄지는지 정해 둔다. [6]

| 속성 | 뜻 |
|---|---|
| actor | 누가 |
| verb | 무엇을 했나(IRI로 식별). 읽었다, 들었다, 시도했다, 통과했다 … |
| object | 무엇에 대해(학습 대상) |
| result | 결과: score(scaled·raw·min·max), success(성공 여부), completion(끝냈는지), response(응답 글), duration(걸린 시간), extensions(그 밖) |
| context | 맥락. contextActivities의 parent(바로 위: 퀴즈 문항의 퀴즈), grouping(간접: 수업이 속한 과정), category(분류), other(그 밖: 공부 중인 교재와 엮인 시험) |
| timestamp | 일어난 때 |

[6]

- **진도나 완료를 score에 넣지 말라**고 적혀 있다. 점수와 진도는 다른 칸이다. [6]
- extensions는 키가 IRI이고 값은 아무 모양이나 된다. 다만 extensions로만 정의된 기록은 다른 시스템과 통하지 않으니 정해진 속성을 먼저 쓰라고 한다. [6]
- **기록은 고치지 않는다.** 틀린 기록은 "무효로 한다"는 기록을 새로 남겨 무효로 하고, 원래 기록은 지우지 않는다. 되살리려면 새 id로 다시 낸다. [6]
- **Profile**: 동사(verb)마다 Statement Template을 둔다. 템플릿이 그 기록에 어느 칸이 꼭 있어야 하고 어느 칸은 없어야 하는지 규칙으로 정한다. 예: "자격을 얻었다" 기록은 result가 없어야 하고, object는 배지를 가리켜야 한다. [7][8]
- Profile이 생긴 까닭: 같은 사람의 같은 활동을 도구마다 다른 모양으로 남겨 분석이 어려웠기 때문이다. [9]

- 이 앱에 대면: 사용자가 말한 "같은 노드에 쌓이지만 기록마다 메타데이터가 다르다"는 xAPI에서 object(노드)는 같고 verb(읽기 체크, 백지복습, 수강 …)가 다른 기록이다. verb마다 템플릿이 칸을 강제하는 방식은 "종류마다 담는 것이 다르면서도 아무렇게나 넣지 못하게" 하는 기준에 해당한다. 강의를 들으면서 짝 교재 두 권을 함께 다룬 것은 contextActivities로 여러 대상을 같이 가리키는 모양이다.

## 3. 문제와 개념: Q-matrix

인지 진단 평가에서 문항 × 속성(기술·지식) 행렬이다. 칸이 1이면 그 문항이 그 속성을 요구한다는 뜻이다. Tatsuoka(1983)에서 나왔다. [10]

- 어떤 문항이 어떤 속성을 재는지 **미리 정해 두는 것**이 진단 평가 설계의 핵심이라고 본다. [10]
- 속성끼리 계층이 있을 수 있다. 공통 부모에서 갈라지는 구조에서는 아래 속성을 익혔으면 그 가지의 앞 속성도 익혔다고 본다. [11]
- 문항마다 **대표 기술 하나**만 붙이면 정보가 모자라 **필요한 기술 전체 목록**을 붙였다는 연구가 있다. 그 결과 문항당 평균 2.9개였다. [12]
- 전문가가 미리 정하지 않고 데이터에서 찾아야 하는 경우도 있다. [13]

- 이 앱에 대면: 사용자가 말한 "대표 단원 + 세부 개념(과목 밖 포함)"은 대표 기술 하나 + 전체 목록과 같은 모양이다. 문제 분석은 추후 기능(12/10 [말씀])이라, 지금은 "문항 ↔ 목차 항목"이 다대다로 이어질 자리만 막지 않으면 된다.

## 4. 계층 저장: SQL에서 트리를 담는 네 가지

Bill Karwin(SQL Antipatterns)이 정리한 비교다. [14][15][16]

| 방식 | 모양 | 좋은 점 | 약한 점 |
|---|---|---|---|
| Adjacency List | 각 줄이 부모 id 하나를 가짐 | 가장 흔하고, 재귀 쿼리(WITH RECURSIVE)를 쓰면 깊이와 상관없이 다룰 수 있음 | 재귀 쿼리 없이는 깊은 트리를 못 다룸 |
| Path Enumeration | 경로 글자("1/4/6/7/") | 길 표시(빵가루)에 좋음 | 참조 무결성을 못 지키고 정보를 중복 저장해 깨지기 쉬움 |
| Nested Sets | 좌·우 번호 | 읽기 빠름 | 참조 무결성 없음. 쓰기보다 읽기가 훨씬 많을 때만 |
| Closure Table | 모든 조상-자손 쌍을 따로 표에 | 조상·자손 질의가 빠르고 무결성 유지 | 노드를 넣거나 옮길 때 경로 줄을 같이 고쳐야 함 |

- 노드 수억 개를 목표로 한 라이브러리는 Closure Table을 쓰면서 부모 열도 같이 둔다. [17]
- 하위 트리를 옮기는 일은 Closure Table과 Nested Sets 모두 까다롭고, Adjacency List는 쉽지만 전체 하위를 한 번에 묻기 불편하다. "모든 것에 맞바꿈이 있다." [18]

- 이 앱에 대면: 지금 앱의 트리(부모 id)는 Adjacency List다. SQLite는 WITH RECURSIVE를 지원한다. 5장의 측정에서 이 방식으로도 깊이 13까지 충분히 빨랐다. 경로 글자를 저장하는 방식(지금 목표 그래프의 `path: "수능 › 국어"`)은 이 표에서 "깨지기 쉬움"에 해당한다.

## 5. 종류마다 열이 다른 기록: 서브타입 vs EAV vs JSON

| 방식 | 모양 | 전문가 평가 |
|---|---|---|
| EAV | (대상, 속성 이름, 값) 세 칸 | 필수 속성을 강제하기 어렵고, 값이 다 글자라 날짜 칸에 아무 글자나 들어간다. NOT NULL·UNIQUE·외래 키 같은 열 제약이 쓸모없어진다. 질의가 복잡해진다 [19][20][21] |
| JSON 칸 | 한 칸에 종류별 값을 통째로 | 속성끼리 조인해야 하는 순간 무너진다. JSON 질의 함수를 많이 쓰게 되면 설계가 잘못 가고 있다는 신호다 [22] |
| 서브타입(부모 표 + 종류별 자식 표) | 공통 칸은 부모 표, 종류별 칸은 종류마다 표 | 종류마다 진짜 열과 제약을 가진다. 한 표에 다 넣으면 다른 종류의 칸이 비고, 종류마다 표를 나누면 합쳐 보는 보기가 필요하다 [23] |
| 배타적 소속(Exclusive Arc) | 가리킬 대상마다 외래 키 열, 체크 제약으로 하나만 | 빈 칸이 생기지만 무결성은 지켜진다 [24][25] |

- 이 앱에 대면: 지금 앱은 앱 상태 전체가 JSON 한 칸이다. 이 표의 JSON 칸보다 더 나간 모양이다. xAPI의 "공통 칸 + 템플릿이 강제하는 종류별 칸"을 관계형으로 옮기면 서브타입 쪽이 된다.

## 6. 서로 다른 목차를 잇기: SKOS

W3C의 지식 조직 체계(분류표, 시소러스) 표준이다.

- 개념은 broader·narrower(넓은·좁은)로 계층을 이루고, related로 계층 아닌 연결을 한다. [26]
- 한 개념이 어느 체계에 속하는지 제한하지 않는다. [26]
- **한 체계 안의 관계**(broader, narrower, related)와 **두 체계 사이의 대응**(exactMatch, broadMatch, narrowMatch, relatedMatch)을 다른 속성으로 나눴다. 서로 다른 맥락·원칙으로 만든 체계를 기계가 읽을 수 있게 잇는 것이 핵심 요구였다. [27][28]

- 이 앱에 대면: 교육과정 목차, 개념서 목차, 강의 목록, 문제집 목차는 각각 하나의 체계다. 체계 안의 부모-자식과, 체계 사이 대응(5강 ↔ Ⅱ-1 단원, 책 2장 ↔ 교육과정 Ⅱ)을 다른 관계로 두는 것이 이 기준이다. 뼈대 설계의 '동일' 연결(전공 수학 ↔ 수능 수학)도 체계 사이 대응에 가깝다.

## 7. 직접 재 본 것: 중간 계층이 늘어나도 되는가

이 세션의 SQLite에서 Adjacency List(부모 id) + WITH RECURSIVE로 쟀다. 휴대폰은 이보다 느릴 수 있다.

| 데이터 | 측정 | 결과 |
|---|---|---|
| 현실 크기: 노드 17,285개, 가장 깊은 곳 13단계, 기록 30만 건 | 영역 하나의 하위 전체 시간 합 | 0.13초 |
| | 모든 영역·중간 기점 노드의 합(대시보드 한 번) | 0.29초 |
| | 모든 노드의 하위 포함 합 | 0.43초 |
| 부하 시험: 노드 240만 개, 12단계, 기록 30만 건 | 가장 깊은 노드의 경로, 처음·중간·끝 세 기점만 뽑기 | 0.001초 미만 |
| | 노드 이름 열 하나 고치기 | 0.001초 |
| | 사이에 단계 하나 끼우기(노드 추가) | 0.0003초 |
| | 영역 하나의 하위 전체 합 | 0.54초 |
| | 모든 기점 노드의 합 | 4.9초 |

- 깊이가 늘어서 생기는 비용은 저장이 아니라 "하위 전체를 합산하는 질의"에 있다. 현실 크기에서는 문제가 되지 않았다.
- 깊이에 따라 깨지는 곳은 화면이다. 지금 ∞ 보기 머리는 영역 깊이만큼 줄이 늘어난다(뼈대 설계 454줄). 사용자가 말한 "처음·끝·중간 하나만 기점으로"는 화면이 깊이에 끌려가지 않게 하는 방법이다.
- 기점을 계산으로 고르지 않고 노드에 표시(mark)로 저장하면, 단계를 끼우거나 빼도 기점이 바뀌지 않는다(위 측정의 `mark` 열).

## 8. 모아 보면 (전문가 쪽 기준만)

1. "무엇을 배우는가(교육과정 목차)", "무엇으로 배우는가(자료)", "무엇을 했는가(기록)"를 다른 것으로 둔다(CASE, xAPI).
2. 계층도 관계의 한 종류로 적고, 관계에는 종류가 있다. 순서(Precedes)와 목록 순서는 다르다(CASE).
3. 서로 다른 체계를 잇는 대응과 체계 안 관계를 나눈다(SKOS).
4. 기록은 공통 칸 + 종류마다 강제되는 칸. 종류마다 무엇이 꼭 있어야 하는지를 규칙으로 정한다(xAPI Profile). 관계형에서는 서브타입 표. EAV와 JSON 칸은 제약을 잃는다.
5. 기록은 고치지 않고 무효 기록을 더한다(xAPI).
6. 문항은 대표 하나가 아니라 필요한 것 전체를 가리킨다(Q-matrix).
7. 경로를 글자로 저장하지 않는다(Karwin).

## 출처

1. 1EdTech CASE Service v1.1 — https://standards.1edtech.org/case/specifications/standards/v1p1/im
2. 1EdTech CASE Best Practices and Implementation Guide v1.1 — https://standards.1edtech.org/case/guides/standards/v1p1/impl
3. IMS CASE 1.0 Best Practices and Implementation Guide — https://www.imsglobal.org/spec/case/v1p0/impl
4. Instructure AB Connect, Associations — https://developerdocs.instructure.com/services/ab-connect/reference/associations
5. 경기도교육청, 2025학년도 성취평가 표준화 평가도구(고등학교 정보) — https://www.goe.go.kr/resource/goe/na/bbs_2675/2025/11/1ec57279-5cba-4745-a6bf-a913628a0fa2.pdf
6. ADL, xAPI Specification Part Two: Data — https://raw.githubusercontent.com/adlnet/xAPI-Spec/master/xAPI-Data.md
7. ADL, xAPI Profile Server: Profiles — https://adlnet.gov/guides/xapi-profile-server/user-guide/Profiles.html
8. ADL, xAPI Profile Server: Authoring Guidance — https://adlnet.gov/guides/xapi-profile-server/authoring-guide/Authoring-Guidance.html
9. ADL, xAPI Profiles — https://adlnet.github.io/xapi-profiles/xapi-profiles-about.html
10. Effects of Q-matrix design on classification accuracy (PMC5965638) — https://pmc.ncbi.nlm.nih.gov/articles/PMC5965638
11. Q-matrix design and attribute hierarchy (PMC5965543) — https://pmc.ncbi.nlm.nih.gov/articles/PMC5965543
12. SkillEval: Learning Interpretable Ability Profiles of LLMs via Cognitive Diagnosis Models — https://arxiv.org/pdf/2610.28767
13. A statistical framework for dynamic cognitive diagnosis in digital learning environments — https://arxiv.org/pdf/2506.14531
14. Bill Karwin, SQL Antipatterns (O'Reilly) — https://www.oreilly.com/library/view/sql-antipatterns/9781680500073/f_0024.html
15. Bill Karwin, Models for Hierarchical Data (Percona) — https://www.slideshare.net/slideshow/models-for-hierarchical-data/4179181
16. Comparison of Different Tree Implementations — https://www.educative.io/courses/sql-antipatterns-database-programming/comparison-of-different-tree-implementations
17. libtree, Database Model — https://libtree.readthedocs.io/en/latest/db_model.html
18. Percona, Moving Subtrees in Closure Table — https://www.percona.com/blog/2011/02/14/moving-subtrees-in-closure-table/
19. Bill Karwin, Practical Object-Oriented Models in SQL — https://www.slideshare.net/billkarwin/practical-object-oriented-models-in-sql/60-Naive_Trees_Closure_Tables_Store
20. RDB Design Series Part 7: Anti-Patterns and Temporal Data Design — https://rhcwlq89.github.io/en/blog/rdb-antipattern-temporal-design-guide/
21. Bytebase, Database Design Patterns — https://www.bytebase.com/blog/database-design-patterns/
22. Choosing a Database Schema for Polymorphic Data (2024) — https://signals.aktagon.com/articles/2025/09/choosing-a-database-schema-for-polymorphic-data-2024/
23. Redgate, How to Model Inheritance in a Relational Database — https://www.red-gate.com/blog/inheritance-in-a-relational-database/
24. Hashrocket, Modeling Polymorphic Associations in a Relational Database — https://hashrocket.com/blog/posts/modeling-polymorphic-associations-in-a-relational-database
25. Polymorphic Associations and EAV Pattern — https://kindatechnical.com/database/polymorphic-associations-eav-pattern.html
26. Wikipedia, Simple Knowledge Organization System — https://Www.Wikipedia.org/wiki/SKOS
27. Key Choices in the Design of SKOS — https://arxiv.org/pdf/1302.1224
28. W3C SKOS issue 71 (mapping vocabulary) — https://www.w3.org/2006/07/SWD/track/issues/71
