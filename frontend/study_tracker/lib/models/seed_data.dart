import '../core/utils/study_date_utils.dart';
import 'domain_models.dart';
import 'node_tree.dart';

class SeedData {
  const SeedData._();

  static const int today = 701; // 예시 데이터 기준일 2026-12-01 (화)

  static List<LaneTarget> defaultLanes() => const [
    LaneTarget(
      id: 'kor',
      shortLabel: '국어',
      parts: ['수능', '28학년도', '국어'],
      colorHex: '#CF4A3F',
    ),
    LaneTarget(
      id: 'math',
      shortLabel: '수학 개념',
      parts: ['수능', '28학년도', '수학 개념'],
      colorHex: '#2F63D8',
    ),
    LaneTarget(
      id: 'mathp',
      shortLabel: '수학 기출',
      parts: ['수능', '28학년도', '수학 기출'],
      colorHex: '#5A86EA',
    ),
    LaneTarget(
      id: 'eng',
      shortLabel: '영어',
      parts: ['수능', '28학년도', '영어'],
      colorHex: '#E08A1E',
    ),
    LaneTarget(
      id: 'hist',
      shortLabel: '한국사',
      parts: ['수능', '28학년도', '한국사'],
      colorHex: '#8D6E63',
    ),
    LaneTarget(
      id: 'isoc',
      shortLabel: '통합사회',
      parts: ['수능', '28학년도', '통합사회'],
      colorHex: '#7A4FD0',
    ),
    LaneTarget(
      id: 'isci',
      shortLabel: '통합과학',
      parts: ['수능', '28학년도', '통합과학'],
      colorHex: '#16946A',
    ),
    LaneTarget(
      id: 'kor27',
      shortLabel: '27 국어',
      parts: ['수능', '27학년도', '국어'],
      colorHex: '#C9756D',
    ),
    LaneTarget(
      id: 'math27',
      shortLabel: '27 수학 개념',
      parts: ['수능', '27학년도', '수학 개념'],
      colorHex: '#6F8FD8',
    ),
    LaneTarget(
      id: 'mathp27',
      shortLabel: '27 수학 기출',
      parts: ['수능', '27학년도', '수학 기출'],
      colorHex: '#8AA6E6',
    ),
    LaneTarget(
      id: 'eng27',
      shortLabel: '27 영어',
      parts: ['수능', '27학년도', '영어'],
      colorHex: '#D9A35C',
    ),
    LaneTarget(
      id: 'hist27',
      shortLabel: '27 한국사',
      parts: ['수능', '27학년도', '한국사'],
      colorHex: '#A1887F',
    ),
    LaneTarget(
      id: 'bio27',
      shortLabel: '27 생명과학Ⅰ',
      parts: ['수능', '27학년도', '생명과학Ⅰ'],
      colorHex: '#4FAE8C',
    ),
    LaneTarget(
      id: 'earth27',
      shortLabel: '27 지구과학Ⅰ',
      parts: ['수능', '27학년도', '지구과학Ⅰ'],
      colorHex: '#5C9BB0',
    ),
    LaneTarget(
      id: 'gym',
      shortLabel: '근력',
      parts: ['운동', '근력'],
      colorHex: '#D6790F',
    ),
    LaneTarget(
      id: 'score',
      shortLabel: '성적 통지',
      parts: ['입시', '수능 성적 통지'],
      colorHex: '#B0457A',
    ),
    LaneTarget(
      id: 'apply',
      shortLabel: '원서 접수',
      parts: ['입시', '정시 원서 접수'],
      colorHex: '#C2185B',
    ),
    LaneTarget(
      id: 'essay',
      shortLabel: '논술',
      parts: ['입시', '논술'],
      colorHex: '#8E24AA',
    ),
    LaneTarget(
      id: 'intv',
      shortLabel: '면접',
      parts: ['입시', '면접'],
      colorHex: '#6A1B9A',
    ),
    LaneTarget(
      id: 'piano',
      shortLabel: '피아노',
      parts: ['취미', '피아노'],
      colorHex: '#00838F',
    ),
    LaneTarget(
      id: 'read',
      shortLabel: '독서',
      parts: ['취미', '독서'],
      colorHex: '#558B2F',
    ),
    LaneTarget(
      id: 'trip',
      shortLabel: '여행',
      parts: ['취미', '여행'],
      colorHex: '#EF6C00',
    ),
  ];

  /// 1층 노드 트리 (목업 2026-12-03 TREE). 영역 = 루트, 줄 id = 노드 id.
  static List<TreeNode> defaultNodes() {
    int ix(String s) => StudyDateUtils.dayIndexFromIso(s);
    final order = <String?, int>{};
    const rootColors = {
      '수능': '#4A5A80',
      '대학': '#7A4FD0',
      '운동': '#D6790F',
      '입시': '#AD1457',
      '취미': '#00838F',
      '일상관리': '#546E7A',
    };
    TreeNode n(String id, String? pid, String name, [String? s, String? e]) =>
        TreeNode(
          id: id,
          parentId: pid,
          name: name,
          startDay: s == null ? null : ix(s),
          endDay: e == null ? null : ix(e),
          order: order[pid] = (order[pid] ?? -1) + 1,
          colorHex: pid == null ? rootColors[name] : null,
        );
    return [
      n('A:수능', null, '수능'),
      n('n27', 'A:수능', '27학년도 수능', '2026-01-01', '2026-11-19'),
      n('n_kor27', 'n27', '국어'),
      n('kor27', 'n_kor27', '독서·문학'),
      n('n_math27', 'n27', '수학'),
      n('math27', 'n_math27', '개념 학습'),
      n('mathp27', 'n_math27', '기출 풀이'),
      n('eng27', 'n27', '영어'),
      n('hist27', 'n27', '한국사'),
      n('n_tam27', 'n27', '탐구'),
      n('bio27', 'n_tam27', '생명과학Ⅰ'),
      n('earth27', 'n_tam27', '지구과학Ⅰ'),
      n('n28', 'A:수능', '28학년도 수능', '2026-11-20', '2027-11-18'),
      n('n_kor', 'n28', '국어'),
      n('kor', 'n_kor', '독서·문학'),
      n('n_math', 'n28', '수학'),
      n('math', 'n_math', '개념 학습'),
      n('mathp', 'n_math', '기출 풀이'),
      n('eng', 'n28', '영어'),
      n('hist', 'n28', '한국사'),
      n('n_tam', 'n28', '탐구'),
      n('isoc', 'n_tam', '통합사회'),
      n('isci', 'n_tam', '통합과학'),
      n('A:입시', null, '입시', '2026-11-20', '2027-02-28'),
      n('score', 'A:입시', '수능 성적 통지'),
      n('apply', 'A:입시', '정시 원서 접수'),
      n('essay', 'A:입시', '논술'),
      n('intv', 'A:입시', '면접'),
      n('A:운동', null, '운동'),
      n('gym', 'A:운동', '근력'),
      n('cardio', 'A:운동', '유산소'),
      n('A:취미', null, '취미'),
      n('piano', 'A:취미', '피아노'),
      n('read', 'A:취미', '독서'),
      n('trip', 'A:취미', '여행'),
      n('A:일상관리', null, '일상관리'),
      n('chores', 'A:일상관리', '방 정리·세금 같은 투두'),
    ];
  }

  static List<PeriodPriorityRule> defaultPeriodPriorities() => [
    PeriodPriorityRule(
      id: 'p_csat',
      name: '수능 기간',
      startDay: 0,
      endDay: StudyDateUtils.dayIndexFromIso('2026-12-31'),
      areaOrder: const ['수능', '운동', '취미'],
      innerLaneOrder: const {
        '취미': ['piano', 'read', 'trip'],
      },
    ),
    PeriodPriorityRule(
      id: 'p_adm',
      name: '입시 기간',
      startDay: StudyDateUtils.dayIndexFromIso('2027-01-01'),
      endDay: StudyDateUtils.dayIndexFromIso('2027-02-28'),
      areaOrder: const ['입시', '취미', '운동'],
      innerLaneOrder: const {
        '취미': ['trip', 'piano', 'read'],
      },
    ),
    PeriodPriorityRule(
      id: 'p_uni',
      name: '대학 기간',
      startDay: StudyDateUtils.dayIndexFromIso('2027-03-01'),
      endDay: 1000000,
      areaOrder: const ['취미', '운동'],
      innerLaneOrder: const {
        '취미': ['read', 'piano', 'trip'],
      },
    ),
  ];

  static List<PlanBar> defaultBars() {
    int ix(String s) => StudyDateUtils.dayIndexFromIso(s);
    return [
      PlanBar(
        id: 'b1',
        laneId: 'math',
        title: '수학Ⅱ 개념교재 1~6단원',
        kind: '해야 하는 것',
        startDay: ix('2026-11-09'),
        endDay: ix('2026-11-25'),
        done: 6,
        total: 6,
        unit: '단원',
      ),
      PlanBar(
        id: 'b2',
        laneId: 'math',
        title: '미적분 인강 21~40강',
        kind: '해야 하는 것',
        startDay: ix('2026-11-26'),
        endDay: ix('2026-12-20'),
        done: 12,
        total: 20,
        unit: '강',
      ),
      PlanBar(
        id: 'b3',
        laneId: 'mathp',
        title: '기출 2024 6·9월 모의 풀이',
        kind: '해야 하는 것',
        startDay: ix('2026-12-09'),
        endDay: ix('2026-12-25'),
        done: 0,
        total: 4,
        unit: '회',
      ),
      PlanBar(
        id: 'b4',
        laneId: 'kor',
        title: '문학 기출 2020~2023 분석',
        kind: '해야 하는 것',
        startDay: ix('2026-11-21'),
        endDay: ix('2026-12-08'),
        done: 9,
        total: 16,
        unit: '세트',
      ),
      PlanBar(
        id: 'b5',
        laneId: 'bio27',
        title: '생명과학Ⅰ 개념 완독',
        kind: '해야 하는 것',
        startDay: ix('2026-11-09'),
        endDay: ix('2026-12-10'),
        done: 7,
        total: 10,
        unit: '단원',
      ),
      PlanBar(
        id: 'b7',
        laneId: 'gym',
        title: '주 3회 근력',
        kind: '시간식',
        startDay: ix('2026-11-09'),
        endDay: ix('2027-04-25'),
        done: 9,
        total: 72,
        unit: '회',
      ),
      PlanBar(
        id: 'b8',
        laneId: 'score',
        title: '수능 성적 통지',
        kind: '일정식',
        startDay: ix('2027-01-05'),
        endDay: ix('2027-01-05'),
      ),
      PlanBar(
        id: 'b9',
        laneId: 'apply',
        title: '정시 원서 접수',
        kind: '일정식',
        startDay: ix('2027-01-06'),
        endDay: ix('2027-01-09'),
        done: 0,
        total: 3,
        unit: '곳',
      ),
      PlanBar(
        id: 'b10',
        laneId: 'essay',
        title: '논술 대비 기출 8회',
        kind: '해야 하는 것',
        startDay: ix('2027-01-04'),
        endDay: ix('2027-01-24'),
        done: 0,
        total: 8,
        unit: '회',
      ),
      PlanBar(
        id: 'b11',
        laneId: 'intv',
        title: '면접 준비·실전',
        kind: '해야 하는 것',
        startDay: ix('2027-01-27'),
        endDay: ix('2027-02-10'),
        done: 0,
        total: 5,
        unit: '회',
      ),
      PlanBar(
        id: 'b12',
        laneId: 'piano',
        title: '체르니 30 1~10번',
        kind: '시간식',
        startDay: ix('2026-11-02'),
        endDay: ix('2027-02-28'),
        done: 4,
        total: 10,
        unit: '곡',
      ),
      PlanBar(
        id: 'b13',
        laneId: 'read',
        title: '한 달 두 권',
        kind: '해야 하는 것',
        startDay: ix('2027-01-04'),
        endDay: ix('2027-05-30'),
        done: 0,
        total: 10,
        unit: '권',
      ),
      PlanBar(
        id: 'b14',
        laneId: 'trip',
        title: '제주 여행 준비·다녀오기',
        kind: '해야 하는 것',
        startDay: ix('2027-01-13'),
        endDay: ix('2027-02-21'),
        done: 0,
        total: 1,
        unit: '회',
      ),
    ];
  }

  static List<ScheduleBlock> defaultSchedules() => const [
    ScheduleBlock(
      id: 's3',
      day: today + 3,
      startMin: 14 * 60,
      endMin: 17 * 60,
      laneId: 'mathp',
      title: '2024 6월 모의 실전 풀이',
    ),
    ScheduleBlock(
      id: 's4',
      day: today - 1,
      startMin: 16 * 60,
      endMin: 17 * 60,
      laneId: 'kor',
      title: '국어 문학 인강 라이브',
    ),
  ];

  static List<PlanCheckItem> defaultChecks() => [
    PlanCheckItem(
      id: 'c1',
      day: StudyDateUtils.dayIndexFromIso('2026-11-26'),
      laneId: 'math',
      title: '미적분 인강 31~33강',
      kindLabel: '시간식 · 2시간',
      status: .pending,
    ),
    PlanCheckItem(
      id: 'c2',
      day: StudyDateUtils.dayIndexFromIso('2026-11-27'),
      laneId: 'kor',
      title: '2022 수능 문학 세트 분석',
      kindLabel: '해야 하는 것',
      status: .pending,
    ),
    PlanCheckItem(
      id: 'c3',
      day: StudyDateUtils.dayIndexFromIso('2026-11-30'),
      laneId: 'bio27',
      title: '5장 연습문제 1~20번',
      kindLabel: '일정식 · 14:00~16:00',
      status: .pending,
    ),
  ];

  static List<ReasonPeriod> defaultReasons() => [
    ReasonPeriod(
      id: 'r1',
      startDay: StudyDateUtils.dayIndexFromIso('2026-11-18'),
      endDay: StudyDateUtils.dayIndexFromIso('2026-11-19'),
      text: '감기 (열 38도, 이틀 누워 있음)',
    ),
    ReasonPeriod(
      id: 'r2',
      startDay: StudyDateUtils.dayIndexFromIso('2026-11-24'),
      endDay: StudyDateUtils.dayIndexFromIso('2026-11-24'),
      text: '가족 행사 (할머니 생신)',
    ),
  ];

  static List<PlannerRecord> defaultPlannerRecords() {
    const b = StudyDateUtils.baseOffsetDay;
    int s = 20261201;
    double rnd() {
      s = (s * 16807) % 2147483647;
      return s / 2147483647.0;
    }

    final out = <PlannerRecord>[];
    int seq = 0;

    for (int j = 0; j <= 22; j++) {
      final day = b + j;
      final dow = j % 7;
      int t = 9 * 60;

      void push(String lane, String title, int min, [bool did = false]) {
        seq++;
        if (did) {
          out.add(
            PlannerRecord(
              id: 'pr_$seq',
              day: day,
              laneId: lane,
              title: title,
              isUntimedDid: true,
            ),
          );
          return;
        }
        final st = t + (rnd() * 2).round() * 10;
        out.add(
          PlannerRecord(
            id: 'pr_$seq',
            day: day,
            laneId: lane,
            title: title,
            startMin: st,
            endMin: st + min,
          ),
        );
        t = st + min + 20;
      }

      if (j == 9 || j == 10) {
        push('bio27', '약 먹고 누워서 생명과학Ⅰ 요약본 훑어봄', 0, true);
        continue;
      }
      if (j == 15) {
        push('math', '수학Ⅱ 5단원 예제', 40);
        continue;
      }
      if (j == 22) {
        seq++;
        out.add(
          PlannerRecord(
            id: 'pr_$seq',
            day: day,
            laneId: 'math',
            title: '미적분 인강 33강',
            startMin: 6 * 60,
            endMin: 6 * 60 + 50,
          ),
        );
        continue;
      }
      if (j <= 20 && j != 17 && j != 18) {
        final title = j < 14
            ? '수학Ⅱ ${(1 + j ~/ 3).clamp(1, 6)}단원'
            : '미적분 인강 ${21 + ((j - 14) * 1.1).floor()}강';
        push('math', title, 60 + (rnd() * 6).round() * 10);
      }
      if (j >= 7 && j <= 27 && dow.isEven && j != 18) {
        push('kor', '문학 기출 ${2020 + (j - 7) ~/ 5} 세트 분석', 50 + (rnd() * 4).round() * 10);
      }
      if (dow < 5 && j != 17) {
        push('bio27', '생명과학Ⅰ ${(1 + j ~/ 3).clamp(1, 7)}단원', 50 + (rnd() * 4).round() * 10);
      }
      if ((dow == 0 || dow == 2 || dow == 4) && j != 17) {
        push('gym', '근력 (상체·하체 번갈아)', 50);
      }
      if (j == 19) push('math', '수학Ⅱ 오답 정리', 0, true);
    }
    return out;
  }

  static Map<String, GoalNode> defaultGoalNodes() => {
    'kor': const GoalNode(
      id: 'kor',
      layer: 1,
      path: '수능 › 국어',
      title: '문학 기출 분석',
      x: 11,
      y: 14,
      done: 9,
      total: 16,
      unit: '세트',
      goals: ['문학 세트당 오답 2개 이하', '세트당 18분 안에 풀기'],
      notes: ['갈래별로 묶어 풀기. 고전시가는 현대어 풀이를 먼저 보지 않는다.'],
      links: [
        ['연관', '시험 국어 (수능 영역)'],
      ],
    ),
    'mathc': const GoalNode(
      id: 'mathc',
      treeNodeId: 'math',
      layer: 1,
      path: '수능 › 수학',
      title: '개념 학습',
      x: 31,
      y: 14,
      done: 26,
      total: 40,
      unit: '단계',
      zoom: true,
      goals: ['개념 확인 문제 오답률 15% 이하'],
      notes: ['개념교재 한 단원을 끝내면 인강 해당 강을 이어서 본다.'],
      links: [
        ['동일', '대학 › 교양 › 대학수학(미적분)'],
        ['시퀀스', '→ 기출 풀이'],
      ],
    ),
    'mathp': const GoalNode(
      id: 'mathp',
      layer: 1,
      path: '수능 › 수학',
      title: '기출 풀이',
      x: 31,
      y: 42,
      done: 0,
      total: 12,
      unit: '회',
      goals: ['시간 제한 100분에 84점 이상'],
      links: [
        ['시퀀스', '개념 학습 → 이 노드'],
      ],
    ),
    'bio': const GoalNode(
      id: 'bio',
      layer: 1,
      path: '수능 › 탐구',
      title: '생명과학Ⅰ',
      x: 53,
      y: 14,
      done: 7,
      total: 10,
      unit: '단원',
      goals: ['유전 단원 오답률 20% 이하'],
      notes: ['가계도 문제는 표를 먼저 그린다.'],
    ),
    'earth': const GoalNode(
      id: 'earth',
      layer: 1,
      path: '수능 › 탐구',
      title: '지구과학Ⅰ',
      x: 71,
      y: 14,
      done: 12,
      total: 12,
      unit: '단원',
      goals: ['개념 완독'],
      notes: ['완독 끝남. 완료 표시만 남았다.'],
    ),
    'chem': const GoalNode(
      id: 'chem',
      layer: 1,
      path: '수능 › 탐구',
      title: '화학Ⅰ',
      x: 89,
      y: 14,
      done: 2,
      total: 10,
      unit: '단원',
      goals: ['선택할지 1월에 결정'],
    ),
    'mock': const GoalNode(
      id: 'mock',
      layer: 1,
      path: '수능',
      title: '실전 모의고사 (주 1회)',
      x: 41,
      y: 89,
      done: 0,
      total: 8,
      unit: '회',
      goals: ['국수탐 합 3등급 이내'],
    ),
    't1': const GoalNode(
      id: 't1',
      layer: 2,
      path: '수능 › 수학 › 개념 학습',
      title: '수학Ⅱ 개념교재',
      x: 20,
      y: 16,
      done: 6,
      total: 6,
      unit: '단원',
      goals: ['단원 끝 확인 문제 오답 2개 이하'],
      notes: ['3단원 극한 부분은 두 번 봤다. 예전엔 단원당 3일 걸렸다.'],
      links: [
        ['시퀀스', '→ 미적분 인강'],
      ],
    ),
    't2': const GoalNode(
      id: 't2',
      layer: 2,
      path: '수능 › 수학 › 개념 학습',
      title: '미적분 인강',
      x: 55,
      y: 16,
      done: 32,
      total: 40,
      unit: '강',
      goals: ['강의 직후 예제 바로 풀기'],
      notes: ['1.5배속이면 강당 45분. 필기는 개념교재에 직접 한다.'],
      links: [
        ['다대다', '미적분 개념교재 (같이 진행)'],
      ],
    ),
    't3': const GoalNode(
      id: 't3',
      layer: 2,
      path: '수능 › 수학 › 개념 학습',
      title: '미적분 개념교재',
      x: 55,
      y: 52,
      done: 3,
      total: 8,
      unit: '단원',
      goals: ['인강 진도 따라가기'],
      notes: ['인강 25강에서 교재 2장과 3장을 같이 했다.'],
      links: [
        ['다대다', '미적분 인강'],
      ],
    ),
    'ext': const GoalNode(
      id: 'ext',
      layer: 2,
      isExternal: true,
      path: '수능 › 수학 › 기출 풀이',
      title: '기출 2024 6·9월 모의',
      x: 86,
      y: 84,
      done: 0,
      total: 4,
      unit: '회',
    ),
  };

  static Map<String, SequenceGate> defaultGoalGates() => const {
    'g_t': SequenceGate(
      id: 'g_t',
      layer: 1,
      label: '탐구 2과목',
      sources: ['bio', 'earth', 'chem'],
      requiredCount: 2,
      x: 71,
      y: 44,
    ),
    'g_m': SequenceGate(
      id: 'g_m',
      layer: 1,
      label: '실전 진입',
      sources: ['kor', 'mathp', 'g_t'],
      requiredCount: 3,
      x: 41,
      y: 68,
    ),
    'g_c': SequenceGate(
      id: 'g_c',
      layer: 2,
      label: '미적분 개념 마무리',
      sources: ['t2', 't3'],
      requiredCount: 2,
      x: 55,
      y: 80,
    ),
  };

  static List<GoalEdge> defaultGoalEdges() => const [
    GoalEdge(layer: 1, from: 'mathc', to: 'mathp'),
    GoalEdge(layer: 1, from: 'bio', to: 'g_t'),
    GoalEdge(layer: 1, from: 'earth', to: 'g_t'),
    GoalEdge(layer: 1, from: 'chem', to: 'g_t'),
    GoalEdge(layer: 1, from: 'kor', to: 'g_m'),
    GoalEdge(layer: 1, from: 'mathp', to: 'g_m'),
    GoalEdge(layer: 1, from: 'g_t', to: 'g_m'),
    GoalEdge(layer: 1, from: 'g_m', to: 'mock'),
    GoalEdge(layer: 2, from: 't1', to: 't2'),
    GoalEdge(layer: 2, from: 't2', to: 'g_c'),
    GoalEdge(layer: 2, from: 't3', to: 'g_c'),
    GoalEdge(layer: 2, from: 'g_c', to: 'ext'),
    GoalEdge(layer: 2, from: 't2', to: 't3', kind: 'rel'),
  ];

  static List<NodeLink> defaultNodeLinks() => const [
    NodeLink(a: 'math', b: 'mathp', kind: 'same'),
  ];

  static List<PeriodTemplate> defaultTemplates() => const [
    PeriodTemplate(
      id: 't1',
      name: '2학기',
      periodLabel: '9월 1일 ~ 12월 19일 · 공휴일과 개교기념일(10/12) 반영',
      colorHex: '#2F63D8',
      days: ['수업 9–13', '수업 10–15', '수업 9–13', '수업 13–17', '공강', '', ''],
    ),
    PeriodTemplate(
      id: 't2',
      name: '편의점 아르바이트',
      periodLabel: '11월 1일 ~ 2월 28일 · 계약 기간 · 연차 2일 남음',
      colorHex: '#D6790F',
      days: ['', '', '', '', '', '근무 14–20', '근무 14–20'],
      warning: '12월 12일(토) 2학기 보강과 겹쳐요. 출석할지는 직접 정해요.',
    ),
    PeriodTemplate(
      id: 't3',
      name: '겨울방학',
      periodLabel: '12월 20일 ~ 2월 28일 · 아직 시작 전',
      colorHex: '#16946A',
      days: ['자습 9–18', '자습 9–18', '자습 9–18', '자습 9–18', '자습 9–18', '', '휴식'],
    ),
  ];

  static List<TrackerLogEntry> defaultTrackerLogs() {
    int novAt(int day, int hourKst, int minKst) =>
        DateTime.utc(2026, 11, day, hourKst, minKst)
            .subtract(const Duration(hours: 9))
            .millisecondsSinceEpoch;
    int decAt(int day, int hourKst, int minKst) =>
        DateTime.utc(2026, 12, day, hourKst, minKst)
            .subtract(const Duration(hours: 9))
            .millisecondsSinceEpoch;

    return [
      TrackerLogEntry(
        id: 't1',
        startMs: novAt(28, 16, 10),
        endMs: novAt(28, 17, 40),
        nodeId: 'math',
        barId: 'b2',
        registered: true,
        title: '미적분 인강 27~28강',
      ),
      TrackerLogEntry(
        id: 't2',
        startMs: novAt(28, 13, 5),
        endMs: novAt(28, 13, 50),
        nodeId: 'gym',
        registered: true,
        title: '근력',
      ),
      TrackerLogEntry(
        id: 't3',
        startMs: novAt(28, 20, 0),
        endMs: novAt(28, 21, 15),
      ),
      TrackerLogEntry(
        id: 't4',
        startMs: novAt(29, 13, 0),
        endMs: novAt(29, 14, 20),
        nodeId: 'kor',
        registered: true,
        kind: '시험',
        title: '모의고사 · 국어',
        isExam: true,
      ),
      TrackerLogEntry(
        id: 't5',
        startMs: novAt(29, 14, 50),
        endMs: novAt(29, 16, 30),
        nodeId: 'math',
        registered: true,
        kind: '시험',
        title: '모의고사 · 수학',
        isExam: true,
      ),
      TrackerLogEntry(
        id: 't6',
        startMs: novAt(29, 19, 30),
        endMs: novAt(29, 20, 50),
        nodeId: 'kor',
        registered: true,
        title: '모의고사 국어 채점·오답',
      ),
      TrackerLogEntry(
        id: 't8',
        startMs: novAt(30, 14, 0),
        nodeId: 'bio27',
        crashed: true,
      ),
      TrackerLogEntry(
        id: 't9',
        startMs: novAt(30, 22, 0),
        endMs: novAt(30, 22, 50),
      ),
      TrackerLogEntry(
        id: 't10',
        startMs: decAt(1, 7, 5),
        endMs: decAt(1, 7, 55),
        nodeId: 'math',
        barId: 'b2',
        registered: true,
        title: '미적분 인강 32강 복습',
      ),
    ];
  }

  static List<ExamTemplate> defaultExamTemplates() => const [
    ExamTemplate(
      id: 'x1',
      name: '수능 (전 과목)',
      kind: '복합',
      area: '수능',
      items: [
        ExamStepItem(subjectName: '국어', minutes: 80, laneId: 'kor'),
        ExamStepItem(breakMinutes: 30),
        ExamStepItem(subjectName: '수학', minutes: 100, laneId: 'math'),
        ExamStepItem(breakMinutes: 50, breakLabel: '점심'),
        ExamStepItem(subjectName: '영어', minutes: 70),
        ExamStepItem(breakMinutes: 20),
        ExamStepItem(subjectName: '한국사', minutes: 30),
        ExamStepItem(breakMinutes: 10),
        ExamStepItem(subjectName: '탐구 1 · 생명과학Ⅰ', minutes: 30, laneId: 'bio27'),
        ExamStepItem(breakMinutes: 2),
        ExamStepItem(subjectName: '탐구 2', minutes: 30),
      ],
    ),
    ExamTemplate(
      id: 'x2',
      name: '국어',
      kind: '단일',
      area: '수능',
      items: [ExamStepItem(subjectName: '국어', minutes: 80, laneId: 'kor')],
    ),
    ExamTemplate(
      id: 'x3',
      name: '수학',
      kind: '단일',
      area: '수능',
      items: [ExamStepItem(subjectName: '수학', minutes: 100, laneId: 'math')],
    ),
    ExamTemplate(
      id: 'x4',
      name: '생명과학Ⅰ',
      kind: '단일',
      area: '수능',
      items: [ExamStepItem(subjectName: '생명과학Ⅰ', minutes: 30, laneId: 'bio27')],
    ),
  ];

  static List<RoutineEntry> defaultRoutines() => const [
    RoutineEntry(
      id: 'r1',
      title: '물 2L',
      done: true,
      dayRule: '매일',
      history6Days: [1, 1, 0, 1, 1, 1],
    ),
    RoutineEntry(
      id: 'r2',
      title: '스트레칭 10분',
      done: false,
      dayRule: '매일',
      history6Days: [1, 0, 0, 1, 1, 0],
    ),
    RoutineEntry(
      id: 'r3',
      title: '영단어',
      done: false,
      dayRule: '매일',
      qtyUnit: '개',
      qtyGoal: 30,
      qtyVal: 0,
      history6Days: [1, 1, 1, 0, 1, 1],
    ),
    RoutineEntry(
      id: 'r4',
      title: '등교 준비물 챙기기',
      done: false,
      dayRule: '평일',
      history6Days: [1, 1, null, null, 1, 1],
    ),
  ];

  static List<ReviewEntry> defaultReviews() => const [
    ReviewEntry(
      id: 'v1',
      title: '미적분 21~25강 개념',
      laneId: 'math',
      stage: 2,
      dueDay: today,
      postponements: 0,
      status: .inProgress,
    ),
    ReviewEntry(
      id: 'v2',
      title: '생명과학Ⅰ 3단원 유전 용어',
      laneId: 'bio27',
      stage: 1,
      dueDay: today,
      postponements: 0,
      status: .inProgress,
    ),
    ReviewEntry(
      id: 'v3',
      title: '국어 문학 2021 갈래별 특징',
      laneId: 'kor',
      stage: 1,
      dueDay: today - 1,
      postponements: 0,
      status: .inProgress,
    ),
    ReviewEntry(
      id: 'v5',
      title: '수학Ⅱ 극한 성질',
      laneId: 'math',
      stage: 3,
      status: .succeeded,
    ),
    ReviewEntry(
      id: 'v6',
      title: '생명과학Ⅰ 1단원 세포',
      laneId: 'bio27',
      stage: 1,
      postponements: 3,
      status: .expired,
    ),
  ];

  static List<TodoEntry> defaultTodos() => [
    const TodoEntry(id: 'd1', title: '인강 패스 연장하기'),
    const TodoEntry(id: 'd2', title: '모의고사 오답노트 새로 사기'),
    TodoEntry(
      id: 'd3',
      title: '원서 접수 서류 목록 정리',
      dueDay: StudyDateUtils.dayIndexFromIso('2027-01-04'),
    ),
    const TodoEntry(id: 'd4', title: '책상 정리', done: true),
  ];

  static List<RetroDocument> defaultRetros() => const [
    RetroDocument(
      id: 'q1',
      date: today - 1,
      title: '11월 넷째 주',
      units: [
        RetroUnit(
          kind: 'plan',
          conditionLabel: '11월 23일 ~ 11월 29일 · 전체',
          plannedCount: 16,
          doneCount: 9,
          totalMinutes: 1230,
          thought: '감기로 이틀 빠진 걸 빼면 나쁘지 않았다. 국어 세트는 계획대로 갔다.',
        ),
        RetroUnit(
          kind: 'q',
          question: '아쉬운 것',
          thought: '미적분 인강이 계속 밀린다. 주말 오전에 몰아서 보는 게 맞는지 다시 생각해 보기.',
        ),
      ],
    ),
  ];

  static const Map<String, List<String>> screenHelpTexts = {
    'calendar': [
      '플래너 · 캘린더',
      '계획과 기록을 한 번에 보는 종합 뷰예요. ∞ 보기는 한 줄이 한 주(또는 연·월·일)이고, 위아래로 끝없이 스크롤해요.',
      '오른쪽 위 자물쇠 버튼으로 모드를 바꿔요: 닫힌 자물쇠(보기) → 열린 자물쇠(계획 편집) → 펜(기록 추가). 보기 모드에서는 무엇을 눌러도 바뀌지 않아요.',
      '막대를 누르면 그 계획의 정확한 날짜가 왼쪽 달력에 채워지고, 과목과 영역 테두리도 따로 표시돼요.',
      '특이사항 열에는 사유가 세로로 쌓이고, 확인 필요(주황)와 사유 필요(빨강)는 테두리 색으로 보여요.',
    ],
    'areas': [
      '플래너 · 영역 관리',
      '영역(1층의 루트)과 그 안의 노드를 다뤄요. 목표 그래프는 선행 조건(시퀀스) 순서로, 구조 편집은 마인드맵·계층 리스트로 보여줘요.',
      '"n개 중 k개" 문은 앞의 노드가 몇 개 끝나야 다음으로 갈 수 있는지예요.',
      '노드를 누르면 상세가 열려요. 노드의 수동 완료 표시와 노드별 타이머 집중·휴식 시간 상속 설정도 여기서 다뤄요.',
    ],
    'templates': [
      '플래너 · 기간 템플릿',
      '학기·방학·아르바이트처럼 반복되는 한 주의 틀이에요. 미래에만 적용되고, 직접 세운 계획과 겹치면 경고만 해요.',
      '추가하거나 고치면 입력 화면으로 넘어가요.',
    ],
    'analysis': [
      '분석',
      '대시보드보다 자세히 잘라 보는 곳이에요. 기본 보기(오늘, 이번 주, 최근 7일, 월별)를 고르거나, 기간과 분야로 내 보기를 만들어요.',
      '카드를 누르면 상세가 나오고, 맨 아래 "회고하기"로 그 내용을 스냅샷 근거로 회고를 시작해요.',
      '기록을 누르면 플래너 캘린더의 그 날로 가요. 영역 없이 트래커에만 남은 기록은 트래커 기록으로 가요.',
      '그래프 뷰는 보기만 해요. 노드를 누르면 설명과 "플래너로 가기"가 나와요.',
    ],
    'reminder': [
      '리마인더',
      '놓치지 않게 짚어주는 목록이에요. 미니 내비로 전체·루틴·복습·투두를 오가고, 오늘 남은 것이 있는 갈래에는 점 표시가 붙어요.',
      '루틴은 했는지와 수량만 남기고, 안 했으면 그냥 "안 했음"으로 끝나요. 오른쪽 작은 칸은 지난 6일과 오늘이에요.',
      '복습은 완료하면 다음 간격으로, 미루면 정한 날만큼 뒤로 가요. 놓친 복습도 미룬 것으로 세고, 정한 횟수를 넘기면 만료돼요.',
      '투두에 기한을 정하면 플래너의 계획이 되어 양쪽에서 보여요.',
    ],
    'dash': [
      '대시보드',
      '모든 페이지로 들어가는 입구예요. 위젯은 1×1과 2×1 두 크기이고, 무엇을 어디에 둘지는 "위젯 편집"에서 정해요.',
      '맨 위 동기부여 띠는 한 번 눌러서는 반응하지 않아요. 두 번 연속 누르면 문구 편집으로 가요.',
      '기간이 있는 위젯은 지금 기간이면 플래너로, 끝난 과거 기간이면 분석으로 가요.',
    ],
    'pomo': [
      '트래커 · 포모도로',
      '아래 캡슐로 포모도로(원판)와 카운트다운(숫자) 보기를 바꿔요. 둘은 같은 사이클·무중단 시간 규격의 같은 측정이라 측정 중에도 바꿀 수 있어요. 대상은 시작 전에 골라도 되고, 멈출 때 결과 창에서 정해도 돼요.',
      '카운트다운 보기는 사이클이면 지금 집중이나 휴식의 남은 시간, 무중단이면 지금 바퀴의 남은 시간을 보여줘요.',
      '포모도로는 숫자 없이 원판으로 보여줘요. 사이클은 집중·휴식을 반복하고, 무중단은 쉬지 않고 한 바퀴를 사이클 한 번(집중+휴식) 길이로 돌아요. 바퀴를 마칠 때마다 아우라 둘레에 십자별이 시계 방향으로 24개까지 늘어나요.',
      '색 쌍의 메인 색은 집중, 서브 색은 휴식에 써요. 무중단에서 2바퀴째부터는 메인 색에 흰색을 섞은 밝은 색으로 다시 칠해요. 팔레트 버튼으로 포모도로 색을 바로 바꿀 수 있어요.',
      '멈추면 항상 결과 창이 떠요. 계획이나 영역을 정하면 플래너의 "한 일"로 등록되고, 아무것도 안 정하면 트래커 기록에만 남아요.',
    ],
    'stopwatch': [
      '트래커 · 스톱워치',
      '제한 없이 위로 세요. 측정 중 "구간 기록"을 누르면 시작부터 그때까지를 한 구간으로 끊어요.',
      '구간마다 무엇을 했는지 이름 칸에 적어 두면 측정 기록에 함께 남아요. 결과 창이 떠 있을 때까지 고칠 수 있어요.',
      '측정 중에는 포모도로 칸으로 바꿀 수 없어요. 멈춘 뒤 바꿔요.',
    ],
    'exam': [
      '트래커 · 시험 타이머',
      '템플릿을 골라 시작해요. 숫자 카운트다운만 쓰고, 0에 닿으면 자동으로 다음 순서로 넘어가요.',
      '시험 중에는 랩을 자유롭게 찍고 이름은 나중에 바꿔요. 과목을 건너뛸 수 있고, 쉬는 시간에는 "다음 시험 바로 시작"이 있어요.',
      '시험 시간은 같은 노드에 기록되지만 공부 시간으로 세지 않아요.',
    ],
    'log': [
      '트래커 · 기록',
      '시간순과 노드별 합계를 바꿔 볼 수 있어요. 기록을 누르면 고치기, 영역 없는 기록은 "등록"으로 영역이나 계획을 붙여요.',
      '달력 아이콘이 있는 기록은 플래너에 등록된 기록이에요. 아이콘을 누르면 플래너 캘린더의 그 날로 가요.',
    ],
  };
}
