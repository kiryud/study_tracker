# 그래프 뷰 레퍼런스 (2026-12-10)

이 문서는 조사 자료다. 결정이나 규칙이 아니다. 어떤 방식을 쓸지는 여기서 정하지 않는다.

- 출처가 있는 내용은 문단 끝에 [번호]를 붙였고, 번호는 맨 아래 출처 목록과 맞는다.
- 출처 없이 내가 알고 있던 내용은 **(기억)** 이라고 표시했다. 틀렸을 수 있으니 쓰기 전에 확인이 필요하다.
- 마지막 14장은 사실 정리(지금 앱), 15장은 내가 뽑은 질문 목록이다. 15장은 내 생각이므로 기준으로 쓰지 않는다.

## 목차

1. 용어
2. 옵시디언 기본 그래프 뷰
3. 옵시디언 커뮤니티 플러그인의 그래프
4. 다른 노트·지식 도구의 그래프
5. 대시보드·업무 도구의 그래프
6. 학습·목표 앱의 그래프
7. 배치 방식(레이아웃) 종류
8. 점과 선이 아닌 표현
9. 한 점·한 선에 정보를 싣는 방법
10. 조작 방식
11. 시간을 다루는 방법
12. 알려진 문제와 비판
13. Flutter에서 쓸 수 있는 것
14. 지금 앱의 그래프(사실)
15. 고를 때 따져 볼 질문(내 생각)

---

## 1. 용어

| 말 | 뜻 |
|---|---|
| 점(노드) | 그래프에 놓이는 대상 하나. 노트, 사람, 과목, 할 일 등 |
| 선(간선, 링크) | 두 점 사이의 관계 하나 |
| 방향 | 선에 앞뒤가 있는 것. "A를 끝내야 B"는 방향이 있고, "A와 B는 관련 있음"은 없다 |
| 가중치 | 선이나 점에 붙는 수치. 시간, 횟수, 진행률 등 |
| 전역 그래프 | 가진 것 전부를 한 화면에 그린 것 |
| 지역 그래프 | 고른 점 하나와 그 둘레만 그린 것. 영어로 local graph, ego network |
| 깊이 | 지역 그래프에서 고른 점으로부터 몇 다리 건너까지 보일지 |
| 배치(레이아웃) | 점을 어디에 놓을지 정하는 규칙 |
| 트리 | 부모가 하나뿐이고 고리가 없는 그래프 |
| DAG | 방향이 있고 한 바퀴 도는 길이 없는 그래프. 선행 조건, 의존 관계가 이 모양이다 |
| 털뭉치(hairball) | 점과 선이 너무 많아 뭉쳐서 아무것도 읽히지 않는 상태 |

---

## 2. 옵시디언 기본 그래프 뷰

옵시디언의 그래프는 노트가 점, 노트 사이 링크가 선이다. 전역과 지역 두 가지가 있다.

### 2.1 전역 그래프

- 점 크기: 다른 노트에서 많이 가리킬수록 커진다. [1]
- 마우스를 올리면 그 점과 이어진 선·점만 밝게 남는다. [1]
- 누르면 그 노트가 열리고, 오른쪽 버튼은 그 노트에 할 수 있는 일 목록을 띄운다. [1]
- 확대·축소는 휠이나 +/- 키, 이동은 끌기나 방향키. [1]
- 설정은 오른쪽 위 톱니 하나에 모여 있고, 네 묶음이다. [1]

| 묶음 | 항목 | 하는 일 |
|---|---|---|
| 필터 | 파일 검색 | 검색어에 맞는 노트만 남긴다(검색 문법 그대로) |
| | 태그 | 태그를 점으로 보일지 |
| | 첨부 파일 | 첨부를 점으로 보일지 |
| | 있는 파일만 | 링크만 걸리고 아직 안 만든 노트를 숨길지 |
| | 고아 | 링크가 하나도 없는 노트를 보일지 |
| 그룹 | 새 그룹 | 검색어로 묶음을 만들고 묶음마다 색을 준다 |
| 표시 | 화살표 | 링크 방향 |
| | 글자 흐림 기준 | 얼마나 확대해야 이름이 보이는지 |
| | 점 크기 | 전체 배율 |
| | 선 굵기 | 전체 배율 |
| | 애니메이션 | 만든 시간 순으로 점이 하나씩 나타나는 타임랩스 |
| 힘 | 가운데로 당기는 힘 | 클수록 뭉쳐서 둥글어진다 |
| | 미는 힘 | 점끼리 밀어내는 세기 |
| | 선의 당김 | 고무줄의 팽팽함 |
| | 선 길이 | 이어진 점 사이 거리 |

(표 전체 [1])

정리하면 옵시디언이 사용자에게 준 손잡이는 "무엇을 뺄지(필터)", "무엇을 색으로 나눌지(그룹)", "얼마나 크게·굵게(표시)", "얼마나 퍼지게(힘)" 네 가지다. 배치 방식 자체(힘 기반)는 바꿀 수 없다.

### 2.2 지역 그래프

- 지금 열린 노트와 이어진 노트만 보인다. 전역 그래프의 설정을 모두 쓸 수 있다. [1]
- 깊이 슬라이더가 있다. 한 단계 올릴 때마다 앞 단계에서 나타난 노트와 이어진 노트가 더 나온다. [1]
- 다른 노트를 열면 따라서 바뀌고, 옆 칸에 붙여 둘 수 있다. [2]

### 2.3 사용자들이 말하는 한계

- 깊이 2만 되어도 점이 너무 많아진다는 글이 공식 포럼에 여러 개 있다. 검색으로 걸러도 "뜻은 다 있는데 양이 너무 많다"는 것. [3]
- 그래서 나온 요청: 필터 건 전역 그래프에도 깊이 슬라이더, 점마다 따로 깊이 주기, 설정 묶음을 이름 붙여 저장해 상황마다 바꿔 쓰기. [3][4]
- 폴더로 묶어 보고 싶다는 요청이 오래 이어졌다. [5]
- 지역 그래프가 늘 깊이 1로 열리고 설정 칸이 가린다는 불만이 있어, 열릴 때 깊이를 정해 주는 플러그인이 따로 있다. [6]

---

## 3. 옵시디언 커뮤니티 플러그인의 그래프

기본 그래프에 없는 것을 사람들이 무엇으로 채웠는지 보면, 기본 그래프에서 아쉬운 점이 드러난다.

| 플러그인 | 기본 그래프와 다른 점 |
|---|---|
| Juggl | Cytoscape.js로 그린다. 점의 색·모양·크기·아이콘을 꾸미는 칸이 있고, 원하는 부분만 펼치고 숨기며 "작업 공간"처럼 쓴다. 노트 안 코드 블록에 그래프를 넣을 수 있다. 원래 Neo4j가 필요했던 플러그인을 다시 만든 것. [7][8] |
| Extended Graph | 점에 그림 넣기, 점 모양, 점 고정(핀), 태그별 색, 폴더 묶음. [9] |
| GraphPro | 기본 그래프에 손잡이를 더한다. 마우스 올리면 이웃 이름 표시, 점 아이콘, 자리 저장, 고르기 도구. [10] |
| Grape Clusters | 폴더마다 한 송이로 뭉치게 한다. 폴더 사이 선은 옅게. [11] |
| Graph Analysis | 그림이 아니라 표로 준다. 지금 노트와 "비슷함", "이어질 가능성", "같이 인용됨", "같은 무리"를 숫자로. 같이 인용됨은 "2차 백링크"라고 설명한다. [12] |
| Clew | 중심성(다리 노릇 하는 노트), 페이지랭크(두드러진 노트), 무리 찾기, 끊긴 조각을 계산해서 보여 준다. 기본 그래프는 "보기 하나, 색 하나, 배치 하나"라는 것이 만든 이유. [13] |
| 3D Graph 계열 | 3차원 힘 기반. 점 모양(구·정육면체 등), 힘 조절. AI로 주제 무리와 빈틈을 얹는 갈래도 있다. [14][15] |
| InfraNodus | 글 내용을 낱말 그물로 바꿔 주요 주제와 빈틈을 보여 준다. [16] |
| GraphFrontier | 배치를 저장해 두고 바꿔 쓴다. "중력 점", 검색에 맞는 것만 밝히고 나머지는 남겨 두기, HTML로 내보내기. [17] |
| Breadcrumbs | 그물 대신 위아래 계층을 길 표시(빵가루)나 표로 보여 준다. [16] |
| ExcaliBrain | TheBrain처럼 고른 노트를 가운데 두고 부모는 위, 자식은 아래, 친구는 옆에 놓는다. **(기억)** |
| Adjacency Matrix Maker | 노트끼리의 연결을 점·선이 아니라 표(행렬) 그림으로 만든다. [16] |

여기서 되풀이되는 요구:

1. 배치를 저장하고 싶다(열 때마다 자리가 달라지는 것이 싫다).
2. 묶음(폴더, 태그, 무리)이 눈에 보이게 뭉쳤으면 한다.
3. 전부 보이는 것보다, 고른 것에서 조금씩 펼치고 싶다.
4. 점마다 다르게 꾸미고 싶다(모양, 아이콘, 그림).
5. 눈으로 짐작하지 말고 계산해서 알려 달라(중심, 무리, 빈틈).

---

## 4. 다른 노트·지식 도구의 그래프

| 도구 | 그래프의 모습 |
|---|---|
| Roam Research | 전체를 보는 Graph Overview와 페이지 하나의 그래프. 필터가 없고 노트가 많으면 쓰기 어렵다는 평가가 있다. 페이지 그래프는 지금 노트와 그 링크를 그린 고정된 그림에 가깝다. [2] |
| Logseq | 전체 그래프와 페이지 그래프를 나눈다. 태그도 페이지로 다뤄서 점이 되고, 페이지와 블록 단위 연결이 들어간다. [18][19] |
| Anytype | 모든 것이 "객체"이고 객체 사이 관계를 그래프로 본다. 데이터베이스 보기 가운데 하나로도 들어 있다. [20] |
| Capacities | 객체 중심. 그래프 보기와, 한 주제의 언급을 모아 보는 "벽" 보기가 따로 있다. [21] |
| Heptabase | 그래프를 자동으로 그리지 않는다. 화이트보드에 카드를 직접 놓고 선을 직접 긋는다. 화이트보드 안에 구역과 화이트보드를 또 넣는다. [22][23] |
| Scrintal | 연결된 노트를 놓는 캔버스가 주 작업 화면이다. 옵시디언은 그래프가 따로 떨어진 보기인 것과 대비된다. [24] |
| TheBrain | 고른 것을 가운데 두고 부모는 위, 자식은 아래, 형제는 오른쪽, "건너뛰기" 연결은 왼쪽. 고를 때마다 판이 다시 짜인다. **(기억)** |
| Kumu | 관계도·시스템 지도 도구. 표 데이터의 값으로 점 크기·색을 정하는 규칙을 글로 적고, 고른 점 둘레 몇 단계만 남기는 "초점"이 있다. **(기억)** |
| Tana, RemNote | 그래프 보기가 있거나 덧붙이는 방식으로 쓴다. [24] |

갈래를 나누면 세 가지다.

- **자동 그물**: 옵시디언, Roam, Logseq, Anytype. 링크가 있으면 프로그램이 알아서 그린다. 손이 안 가지만 양이 늘면 읽기 어렵다.
- **손으로 놓는 판**: Heptabase, Scrintal, 옵시디언 캔버스. 자리가 뜻을 가진다(가까이 둔 것은 관련 있다). 사용자가 정리해야 한다.
- **가운데 하나만**: TheBrain, ExcaliBrain, 지역 그래프. 늘 고른 것 하나와 그 둘레만 보여서 뭉치지 않는다. 전체 모양은 안 보인다.

---

## 5. 대시보드·업무 도구의 그래프

노트 앱 밖에서 "그래프 보기"라고 부르는 것들이다. 대부분 방향이 있는 관계(의존, 흐름)를 다룬다.

| 어디서 | 무엇을 그리나 | 모습 |
|---|---|---|
| Git 커밋 그래프 | 커밋과 가지 | 세로 한 줄이 시간. 가지마다 색 다른 세로줄, 합쳐질 때 선이 만난다. 시간축에 묶인 그래프의 대표 **(기억)** |
| GitHub 기여 그래프 | 날마다 한 일의 양 | 점·선이 아니라 날짜 칸의 진하기(달력 히트맵). 이름은 그래프지만 그물이 아니다 **(기억)** |
| Airflow, dbt | 작업 사이 의존 | 왼쪽에서 오른쪽으로 층층이 놓인 DAG. 점 색이 상태(성공·실패·대기)다. dbt는 고른 것의 앞·뒤 몇 단계만 보는 글 문법이 있다 **(기억)** |
| 서비스 지도(Grafana 노드 그래프, Datadog 등) | 서비스 사이 호출 | 점 둘레에 고리를 둘러 성공·오류 비율을 색으로 나눠 보인다. 선에 호출 수 **(기억)** |
| Neo4j Bloom | 그래프 DB의 내용 | 처음엔 빈 화면. 검색 문장으로 불러오고, 점을 눌러 이웃을 펼친다. 값에 따라 색·크기를 정하는 규칙을 건다 **(기억)** |
| Gephi, Cytoscape | 분석용 그물 | 배치 알고리즘을 골라 돌리고, 무리를 찾아 색칠하고, 중심성으로 크기를 준다. 그림을 만드는 작업대 **(기억)** |
| 마인드맵(XMind 등), Miro | 생각 가지 | 가운데에서 좌우로 뻗는 트리. 가지를 접고 편다 **(기억)** |
| 조직도, 가계도 | 위아래 관계 | 위에서 아래로 내려오는 트리 [25] |
| 지하철 노선도식 | 경로 여러 개 | 선마다 색, 갈아타는 곳이 겹치는 점. 길이 여러 갈래일 때 쓴다 **(기억)** |

---

## 6. 학습·목표 앱의 그래프

"무엇을 먼저 해야 다음을 할 수 있나"를 그리는 쪽이다. 이 앱의 영역 관리 목표 그래프와 같은 종류다.

| 이름 | 모습 | 특징 |
|---|---|---|
| 스킬 트리(게임) | 아래나 왼쪽에서 시작해 가지가 뻗는다. 잠긴 것은 흐리게, 열 수 있는 것은 밝게, 끝낸 것은 채움 | 상태 세 가지(잠김·열림·끝남)가 한눈에 보인다. 게임 업적에서 따온 학습 도구들이 이 모양을 쓴다. [26] |
| 학습 지도(지식 지도) | 학습 목표가 점, 선행 관계가 선. 층층이 놓아 선행 관계가 드러나게 한다. 한 줄로 이어진 구간과 갈라지는 구간이 섞인다 | 특허 문서들이 이 구조를 설명한다. 점 하나에 학습 활동 여러 개를 붙인다. [27] |
| 학생별 지식 그래프 | 목표 점까지 가는 길에 있는 점과 선 전체가 "지식 경로". 선에 필요한 숙련도, 점에 지금 숙련도 | 같은 지도 위에 사람마다 다른 진행을 얹는다. [28] |
| 학습 경로와 가까움 | 경로 위 점에서 몇 다리 떨어졌는지로 다른 점을 분류. 고리가 생기면 선을 지워 고리를 끊는다 | 선행 관계는 고리가 있으면 안 된다는 것을 다룬다. [29] |
| 스킬 트리·개념 트리(대학 수업) | "할 수 있는 것"의 트리와 "아는 것"의 트리를 따로 만든다 | 도구마다 선행 관계와 계층 관계를 나눠 다루기도 한다. [30] |
| 칸 아카데미 지식 지도 | 별자리처럼 퍼진 연습 문제 지도. 뒤에 목록형 화면으로 바뀌었다 | **(기억)** 연습 대시보드가 내용을 묶어 보여 준다는 언급은 [31] |
| 듀오링고 | 가지 있는 트리에서 한 줄 길로 바꿨다 | **(기억)** 고를 것이 많은 그림보다 다음 할 것 하나가 분명한 쪽으로 간 사례 |
| roadmap.sh 류 | 위에서 아래로 내려가는 큰 줄기와 옆 가지. 끝낸 것에 표시 | **(기억)** |

이 종류에서 되풀이되는 표현:

- 상태를 테두리와 채움으로: 끝남(채움), 할 수 있음(실선), 아직 못 함(점선이나 흐림).
- 선행이 여러 개일 때 "모두 필요"와 "n개 중 k개"를 나눠 그린다. 문(게이트) 점을 따로 두는 방식이 있다.
- 방향은 한쪽으로만(아래로, 오른쪽으로). 거꾸로 가는 선이 없어서 화살표 없이도 읽힌다.

---

## 7. 배치 방식(레이아웃) 종류

배치마다 잘 보이는 것이 다르다. "무엇을 물어보는가"에 따라 고른다는 것이 공통된 설명이다. [32]

| 배치 | 점을 놓는 규칙 | 잘 보이는 것 | 약한 점 | 흔한 곳 |
|---|---|---|---|---|
| 힘 기반 | 선은 용수철처럼 당기고 점끼리는 민다. 선 길이가 비슷해지고 엇갈림이 줄어든다 [33][34] | 무리(서로 많이 이어진 덩어리), 전체 인상 | 열 때마다 자리가 달라질 수 있다. 긴 사슬은 접힌다 [32]. 가까이 있다고 꼭 관계가 가까운 것은 아니다 [32] | 옵시디언, Roam, Logseq |
| 무리 힘 기반 | 힘 기반인데 같은 값을 가진 점끼리 더 당긴다 [33] | 정해 둔 묶음(부서, 폴더, 영역) | 묶음 사이 선이 길어진다 | Grape Clusters |
| 계층(층층이) | 방향을 따라 층을 나누고, 층 사이 엇갈림을 줄이고, 자리를 잡는다. 스기야마 방식이 바탕 [32] | 순서, 선행 관계, 누가 누구 밑인가 | 가로로 넓어진다. 층을 건너뛰는 긴 선 | DAG, 조직도, 작업 의존 |
| 트리 | 부모 아래 자식을 고르게 편다. 위→아래, 왼→오른 등 방향을 고른다 [25] | 계층 그 자체 | 트리가 아닌 선(옆으로 이어짐)은 못 담는다 | 가계도, 파일 구조 |
| 방사형 트리 | 뿌리를 가운데, 자손을 바깥 고리에. 반지름이 깊이 [35][36] | 가운데에서 몇 단계인가. 자식이 많은 구조 [33] | 바깥 고리로 갈수록 빽빽하다 | 지금 앱의 분석 그래프 처음 자리 |
| 동심원 | 어떤 값(중심성 등)으로 고리를 정해 놓는다 [33][37] | 값이 큰 것이 가운데 | 고리가 딱딱 나뉘어 중간 값이 안 드러난다 [37] | 중요도 순위 |
| 풍선(방사 묶음) | 부모 둘레에 자식을 동그랗게 [38] | 묶음마다 한 덩어리 | 깊어지면 겹친다 | 작은 계층 |
| 원형 | 모든 점을 원 위에 [33] | 선의 양과 엇갈림 | 점이 많으면 이름이 안 들어간다 | 관계의 양 비교 |
| 호 그림 | 점을 한 줄로 세우고 선을 반원으로 [39][40] | 순서가 있는 점 사이 관계 | 줄 순서를 잘못 잡으면 지저분 | 시간순·순서 있는 것 |
| 격자 | 줄 맞춰 놓기 [33] | 점 하나하나 | 선은 읽기 어렵다 | 점이 주인공일 때 |
| 지도 | 위도·경도 [33] | 어디에 있는가 | 자리가 없는 데이터엔 못 쓴다 | 지리 |
| 손으로 놓기(고정) | 사용자가 놓은 자리 그대로 [33] | 사용자가 준 뜻 | 손이 간다 | 화이트보드, 캔버스 |
| 시간축 묶기 | 한 축을 시간으로 고정하고 나머지만 푼다 | 언제 생겼나, 순서 | 같은 때에 몰리면 겹친다 | 커밋 그래프 **(기억)** |
| 묶은 선 | 비슷한 길로 가는 선을 다발로 묶는다 [36] | 큰 흐름 | 선 하나하나는 안 보인다 | 계층 + 옆 연결이 많을 때 |

덧붙임:

- 힘 기반은 "기본으로 고르기 좋지만 쓸 곳이 좁다"는 평가가 있다. 선이 아주 적은 그래프(트리에 가까운 것)는 트리나 방사형이 더 낫다고 한다. [35]
- 방사형은 트리의 구조를 지키면서 힘 기반처럼 "안에서 밖으로" 퍼지는 느낌을 준다. [35]

---

## 8. 점과 선이 아닌 표현

관계나 계층을 그리는 방법이 점·선만 있는 것은 아니다.

| 표현 | 모습 | 언제 쓰나 |
|---|---|---|
| 인접 행렬 | 가로·세로에 점 이름, 이어져 있으면 칸을 칠한다 [39] | 선이 아주 많을 때. 점·선으로 그리면 털뭉치가 되는 경우의 대안 [41] |
| 호 그림 | 7장 참고 | 순서가 있을 때 |
| 코드(현) 그림 | 원 둘레의 묶음 사이를 띠로 잇는다 | 묶음 사이 오간 양 **(기억)** |
| 생키 | 왼쪽에서 오른쪽으로 흐르는 띠. 굵기가 양 [42] | 어디서 어디로 얼마나 갔나. 시간 배분 |
| 트리맵 | 사각형을 쪼개 넣는다. 넓이가 양. 가로세로 번갈아 자르는 방식은 길쭉해져서 정사각형에 가깝게 자르는 방식이 나왔다 [43] | 계층 + 양(용량, 시간) |
| 선버스트 | 가운데가 뿌리, 바깥 고리가 자식. 각도가 양. 고드름 그림을 둥글게 만 것 [44] | 계층 + 양. 깊이가 한눈에 |
| 고드름(icicle) | 층마다 한 줄, 자식이 부모 아래에 붙는다 [44] | 계층 + 양. 글자 넣기 좋다 |
| 원 채우기 | 원 안에 원 | 계층 + 양. 예쁘지만 빈 곳이 많다 **(기억)** |
| 덴드로그램 | 갈라지는 높이가 "얼마나 다른가" [43] | 무리 묶기 결과 |
| 달력 히트맵 | 날짜 칸의 진하기 | 날마다의 양. 그물은 아니다 **(기억)** |

연구에서 나온 것:

- 점·선 그림은 "이 점의 이웃을 모두 고르기", "두 점이 이어졌나" 같은 연결 모양을 묻는 일에 더 정확했다. [45]
- 행렬은 무리를 찾는 일 일부에서 더 나았다. [46]
- 점·선과 행렬은 맞는 일이 달라서, 나란히 놓으면 서로 보완한다는 결과가 있다. [42]

---

## 9. 한 점·한 선에 정보를 싣는 방법

### 점

| 통로 | 싣기 좋은 것 | 보기 |
|---|---|---|
| 크기 | 양(시간, 인용 수) | 옵시디언은 가리킴 받은 수 [1] |
| 색(종류) | 묶음, 분류 | 옵시디언 그룹 [1] |
| 색 진하기 | 정도(완성도, 최근 활동) | 지금 앱 |
| 테두리 | 상태(실선·점선·굵기) | 선행 미충족 = 점선 |
| 둘레 고리 | 비율(진행률, 성공·오류) | 서비스 지도 **(기억)** |
| 모양 | 종류(원·사각·다이아) | Extended Graph, 3D Graph [9][14] |
| 아이콘·그림 | 무엇인지 | Juggl, Extended Graph [7][9] |
| 배지 | 개수, 알림 | |
| 자리 | 층, 시간, 묶음 | 계층·시간축 배치 |

### 선

| 통로 | 싣기 좋은 것 |
|---|---|
| 화살표 | 방향 [1] |
| 굵기 | 세기, 횟수. 언급 횟수로 굵기를 주는 플러그인이 있다 [47] |
| 실선·점선 | 관계의 종류 |
| 직선·곡선 | 관계의 종류(지금 앱: 동일 = 곡선, 연관 = 직선) |
| 색·옅기 | 묶음 안과 밖(Grape Clusters는 폴더 사이 선을 옅게) [11] |

### 이름(라벨)

- 확대 정도에 따라 이름을 숨기고 보인다(옵시디언 글자 흐림 기준). [1]
- 마우스를 올린 점과 이웃만 이름을 보인다(GraphPro). [10]
- 이름이 점·다른 이름과 겹치지 않게 배치에서 자리를 확보한다(지금 앱).

### 줄이기

- 접기와 펴기: 자식을 부모 점 하나로 접는다.
- 묶음 점: 무리 전체를 점 하나로.
- 테두리로 감싸기: 같은 묶음을 옅은 윤곽으로 두른다(폴더 렌즈). [48]

---

## 10. 조작 방식

| 조작 | 내용 | 어디서 |
|---|---|---|
| 이동·확대 | 끌기, 휠, 두 손가락 | 거의 모두 [1] |
| 올리기·누르기로 이웃 강조 | 이어진 것만 밝게 | 옵시디언 [1] |
| 눌러서 열기 | 점 = 문서로 가는 문 | 옵시디언 [1] |
| 눌러서 옆·아래 칸 | 그래프는 그대로, 정보만 옆에 | 지금 앱 |
| 가운데 바꾸기 | 누른 점이 새 중심이 된다 | 지역 그래프 [2], TheBrain **(기억)** |
| 깊이 조절 | 몇 다리까지 | 옵시디언 지역 그래프 [1] |
| 조금씩 펼치기 | 고른 점의 이웃만 추가 | Juggl [8], Neo4j Bloom **(기억)** |
| 점 끌어 옮기기·고정 | 자리를 사용자가 정한다 | Extended Graph(핀) [9] |
| 검색: 거르기 | 맞는 것만 남긴다 | 옵시디언 [1] |
| 검색: 밝히기 | 맞는 것만 밝히고 나머지는 흐리게 남긴다 | GraphFrontier [17] |
| 저장한 보기 | 필터·색·배치 묶음에 이름 | 요청 [4], GraphFrontier [17] |
| 배치 바꾸기 | 같은 데이터를 다른 규칙으로 | Juggl, Gephi |
| 타임랩스 | 만든 순서로 재생 | 옵시디언 [1] |
| 범례 | 색·모양의 뜻 | 플러그인 다수 [15] |
| 되돌리기 | 설정 처음으로 | 옵시디언 [1] |

폰에서:

- 옵시디언은 폰에서도 두 손가락 확대와 필터가 되는 전체 그래프를 준다. Roam은 폰에서 되긴 하지만 좁다는 평가. [49]
- 손가락은 마우스 올리기가 없다. 올리기로 하던 일(이웃 강조, 이름 보기)을 누르기나 길게 누르기로 옮겨야 한다.
- 세로 화면은 가로로 퍼지는 배치(왼→오른 계층)와 맞지 않는다.

---

## 11. 시간을 다루는 방법

| 방법 | 내용 |
|---|---|
| 타임랩스 | 만든 순서대로 점이 나타난다. 어떻게 자랐는지 본다. [1] |
| 기간 필터 | 기간을 정하면 그 안의 것만. 슬라이더로 움직인다 |
| 시간축 배치 | 한 축을 시간으로 고정(커밋 그래프) **(기억)** |
| 작은 그림 여러 장 | 주마다·달마다 같은 그래프를 나란히 |
| 진하기로 최근성 | 최근에 한 것은 진하게, 오래된 것은 옅게(지금 앱의 '최근 30일 활동') |
| 앞뒤 비교 | 두 시점의 차이만 색으로 |

시간이 지나며 관계가 바뀌는 그물은 점·선 그림만으로 다루기 어려워서 따로 연구되는 주제다. [41]

---

## 12. 알려진 문제와 비판

- **털뭉치**: 선이 많은 그물을 점·선으로 그리면 뭉친다. 행렬 같은 다른 표현을 찾는 출발점이 이것이다. [41]
- **쓸모에 대한 의심**: "그래프 보기는 대부분의 사용자에게 장식이다. 멋있지만 결정을 바꾸는 일은 드물다. 그래프 때문에 옵시디언을 고르지 말라"는 비교 글이 있다. [50]
- **손이 가야 유지된다**: 그래프는 꾸준히 링크를 걸어야 쓸모가 있고, 한 달 쉬면 낯설어진다는 지적. [51]
- **양이 늘면 느려진다**: 노트 100개에선 다 빠르지만 1,000개가 넘으면 도구마다 차이가 난다. [49]
- **깊이 2의 벽**: 2.3 참고. [3]
- **자리가 안 정해진다**: 힘 기반은 다시 그릴 때마다 모양이 달라질 수 있어, 배치 저장을 덧붙이는 플러그인이 여럿이다. [10][17]
- **가까움의 착각**: 힘 기반에서 화면상 가깝다고 관계가 가까운 것은 아니다. [32]
- **보기 하나뿐**: 기본 그래프는 색 하나, 배치 하나, 눈대중 말고는 분석이 없다는 불만. [13]

---

## 13. Flutter에서 쓸 수 있는 것

| 패키지 | 주는 것 | 참고 |
|---|---|---|
| graphview | 트리, 층층이(스기야마), 힘 기반(프루흐터만-라인골드), 풍선, 원형, 방사형, 정돈된 트리, 마인드맵. 확대·이동, 접고 펴기. 층·형제 간격을 정할 수 있다 | "작은 그래프에서 잘 돈다"고 스스로 적었다. [38][52][53] |
| force_directed_graphview | 힘 기반 표시. 배치 알고리즘을 직접 넣을 수 있다 | 손으로 점을 끌 수 없다고 적혀 있다. [54] |
| graphview_plus | d3식 힘 계산(식으면서 멈춤), 점이 안 겹침, 이동·확대·끌기·누르기, 옵시디언 같은 나타남 애니메이션. Flutter 말고 딴 의존이 없다 | [55] |
| flutter_force_directed_graph | 힘 기반. 점·선을 실행 중에 넣고 뺀다 | [56] |
| 직접 그리기(CustomPainter) | 배치 계산과 그리기를 앱 코드로 | 지금 앱이 이 방식(14장) |

---

## 14. 지금 앱의 그래프(사실)

코드(`lib/ui/pages/analysis/analysis_page.dart`, `lib/ui/pages/planner/area_and_templates_views.dart`)와 앱 화면 사진에서 읽은 것만 적는다.

### 14.1 분석 › 그래프 뷰

- 읽기 전용. 점과 선, 힘 기반 배치. 처음 자리는 방사형 고리 두 개에서 시작한다.
- 고리: 가운데 "나" → 영역 → 그 아래 노드(레인).
- 점 크기 = 시간. 영역의 시간은 아래 줄끼리 겹치는 시간을 한 번만 센다.
- 색 진하기의 기준이 두 가지이고 위 버튼으로 바꾼다: **완성도**(계획 진행 합 ÷ 목표 합, 계획이 없으면 0), **최근 30일 활동**(같은 고리에서 가장 많이 한 노드 대비).
- 선 두 종류: 동일(곡선), 연관(직선).
- 점을 고르면 아래에 창이 뜬다. 창이 떠도 그래프 자리는 그대로다.
- 점과 이름이 겹치지 않게 배치에서 상자 크기를 잡는다. 화면보다 크면 스크롤.

### 14.2 플래너 › 영역 관리 › 목표 그래프

- 영역 하나를 골라서 본다.
- 카드 모양 점(경로, 이름, 진행 막대, 수치)과 "n개 중 k개" 문 점.
- 선은 선행 조건(시퀀스). 선행을 못 채운 카드는 점선 테두리.
- 카드에서 아래 층("2층 해야 할 일 보기")으로 들어간다.
- 밤 작업 결과로 `spec/area_graph_proposals_1210/`에 다른 모양 제안이 있다(검토 전).

---

## 15. 고를 때 따져 볼 질문(내 생각 — 기준 아님)

조사하면서 "이건 정해야 그릴 수 있겠다"고 생각한 것을 질문으로만 적는다. 답을 내가 정하지 않는다.

1. 그래프를 열어서 얻으려는 것이 무엇인가: 전체 모양 보기, 다음 할 것 찾기, 비어 있는 곳 찾기, 지난 것 돌아보기 가운데 어느 것인가.
2. 점이 무엇인가: 영역·노드만인가, 계획·기록·복습·루틴도 점이 되는가.
3. 선이 무엇인가: 계층(부모·자식), 선행 조건, 동일·연관 연결 가운데 무엇을 한 화면에 같이 그리는가.
4. 자리에 뜻이 있어야 하는가(층 = 순서, 축 = 시간), 아니면 프로그램이 알아서 퍼뜨려도 되는가.
5. 열 때마다 같은 자리에 있어야 하는가.
6. 전부 보이는 것에서 시작하는가, 고른 것 하나에서 시작해 펼치는가.
7. 분석의 그래프와 영역 관리의 목표 그래프는 같은 것을 다르게 보는 것인가, 서로 다른 것인가.
8. 폰 세로 화면에서도 같은 그림이어야 하는가.
9. 3년 치 데이터(`spec/data_3years_1210/`)를 넣었을 때 점이 몇 개쯤 되는가.

---

## 출처

1. Obsidian Help, Graph view — https://obsidian.md/help/Plugins/Graph+view
2. The Sweet Setup, Obsidian vs Roam — https://thesweetsetup.com/obsidian-vs-roam/
3. Obsidian Forum, Design talk about the Graph View — https://forum.obsidian.md/t/design-talk-about-the-graph-view/22594
4. Obsidian Forum, Improved Filtering of Local Graph — https://forum.obsidian.md/t/improved-filtering-of-local-graph/35937 / Add a Depth Slider to Filtered Graph View — https://forum.obsidian.md/t/add-a-depth-slider-to-filtered-graph-view/11571 / Hybrid Graph View — https://forum.obsidian.md/t/hybrid-graph-view-local-mode/7930
5. Obsidian Forum, To filter the graph view — https://forum.obsidian.md/t/to-filter-the-graph-view/88
6. Local Graph Depth 플러그인 — https://community.obsidian.md/plugins/local-graph-depth
7. Juggl 플러그인 — https://community.obsidian.md/plugins/juggl
8. Juggl 저장소 설명 — https://github.com/ooker777/juggl / Neo4j Graph View 안내 — https://community.obsidian.md/plugins/neo4j-graph-view
9. Extended Graph 플러그인 — https://community.obsidian.md/plugins/extended-graph
10. GraphPro 플러그인 — https://community.obsidian.md/plugins/graph-pro
11. Grape Clusters 플러그인 — https://community.obsidian.md/plugins/grape-clusters
12. Graph Analysis 플러그인 — https://community.obsidian.md/plugins/graph-analysis
13. Clew 플러그인 — https://community.obsidian.md/plugins/clew
14. New 3D Graph 플러그인 — https://community.obsidian.md/plugins/new-3d-graph
15. Samind 3D Graph 플러그인 — https://community.obsidian.md/plugins/samind-graph
16. Obsidian Hub, Graph plugins — https://publish.obsidian.md/hub/02+-+Community+Expansions/02.01+Plugins+by+Category/Graph+plugins
17. GraphFrontier 플러그인 — https://community.obsidian.md/plugins/graphfrontier
18. Linux Magazine, Logseq — https://www.linux-magazine.com/index.php/Issues/2023/266/Logseq/(tagID)/385
19. Obsidian vs LogSeq 비교 — https://www.glukhov.org/post/2025/11/obsidian-vs-logseq-comparison/
20. Notion 대안 글의 Anytype 설명 — https://medium.com/@danielasgharian/the-best-notion-alternatives-right-now-a999584d0ef5
21. AlternativeTo, 'Graph view' 기능이 있는 앱(Capacities 항목) — https://alternativeto.net/feature/graph-view
22. Tana 블로그, Heptabase alternatives — https://tana.inc/blog/best-heptabase-alternatives-2026
23. Capacities vs Heptabase — https://capacities.io/compare/heptabase
24. Scrintal, Obsidian Alternatives with Robust Graph Features — https://scrintal.com/comparisons/obsidian-alternatives-with-robust-graph-features
25. graphview 0.6.7 문서 — https://pub.dev/packages/graphview/versions/0.6.7
26. SARA tree (Devpost) — https://devpost.com/software/saratree
27. 미국 특허 10490092, 11380211, 11151887 (Personalized mastery learning platforms 등) — https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/10490092
28. 미국 특허 10347151, Student specific learning graph — https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/10347151
29. 미국 특허 8909653 — https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/8909653
30. Structuring Competency-Based Courses Through Skill Trees — https://arxiv.org/html/2504.16966v1
31. SkillBuilder: Interactive Learning Resource Graph — https://www.academia.edu/80213602/SkillBuilder_Interactive_Learning_Resource_Graph
32. Visualizing Graph Networks (Organizational Analytics 부록) — https://dmccreary.github.io/organizational-analytics/appendices/visualizing-graph-networks
33. Oracle Graph Visualization, Layouts — https://docs.oracle.com/en/database/oracle/property-graph/25.4/pgvtr/layouts.html
34. Wikipedia, Force-directed graph drawing — https://wikipedia.com/wiki/Layout_algorithm
35. The Atlas for the Aspiring Network Scientist — https://arxiv.org/pdf/2101.00863
36. Network Visualization 강의 자료 — https://skojaku.github.io/applied-soft-comp/m02-visualization/networks.html
37. Force-Directed Graph Drawing Using Social Gravity and Scaling — https://arxiv.org/pdf/1209.0748
38. graphview 최신 문서 — https://pub.dev/documentation/graphview/latest/
39. data.europa.eu, Visualising networks — https://data.europa.eu/apps/data-visualisation-guide/visualising-networks
40. UBC, VAD networks 강의 자료 — https://cs.ubc.ca/~tmm/talks/vad/VAD-networks.pdf
41. Beyond the Node-Link Diagram (Oxford Handbook of Archaeological Network Research) — https://academic.oup.com/edited-volume/55357/chapter/430541355
42. Evaluating Perceptually Complementary Views — https://ialab.it.monash.edu/~dwyer/papers/proceedings_complementaryviews.pdf
43. UW CSE442 Networks 강의 자료 — https://courses.cs.washington.edu/courses/cse442/18au/lectures/CSE442-Networks.pdf
44. A Tour Through the Visualization Zoo(발췌 노트) — https://publish.obsidian.md/eriktuck/lit/readwise/articles/A+Tour+Through+the+Visualization+Zoo
45. Revisited Experimental Comparison of Node-Link and Matrix Representations — https://ar5iv.labs.arxiv.org/html/1709.00293
46. Node-link or Adjacency Matrices: Old Question, New Insights — https://par.nsf.gov/servlets/purl/10179526
47. Social Network Analysis 플러그인 — https://community.obsidian.md/plugins/social-network-analysis
48. Beautiful Graph 플러그인 — https://community.obsidian.md/plugins/beautiful-graph
49. Best note-taking apps with graph views — https://aiproductivity.ai/blog/best-note-taking-apps-graph-views/
50. Roam Research vs Obsidian vs Logseq — https://toolcomparison.pages.dev/comparisons/roam-research-vs-obsidian-vs-logseq
51. Fabric, Obsidian vs Logseq — https://fabric.so/comparison/obsidian-vs-logseq
52. graphview 저장소 — https://www.github.com/nabil6391/graphview
53. graphview 색인 설명 — https://docsearch.algolia.com/mcp/docs/repo/nabil6391/graphview
54. force_directed_graphview — https://pub.dev/documentation/force_directed_graphview
55. graphview_plus — https://pub.dev/packages/graphview_plus
56. flutter_force_directed_graph — https://pub.dev/documentation/flutter_force_directed_graph/latest/
