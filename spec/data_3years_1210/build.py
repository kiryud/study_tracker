# 3년치(2025~2027) 예시 데이터: 수능·대학·건강. python3 build.py
# 결과: app_state_3years.json(앱 예시 데이터와 같은 형식, schemaVersion 19), plan_tables.md
import json, random, datetime as dt
R = random.Random(20261210)
D0 = dt.date(2024, 12, 30)                 # 하루 번호 0 (앱 StudyDateUtils.epochMondayUtc)
def d(y, m, dd): return (dt.date(y, m, dd) - D0).days
def date(n): return D0 + dt.timedelta(days=n)
TODAY = d(2026, 12, 10)
hm = lambda h, m=0: h * 60 + m

nodes, lanes, bars, recs, scheds, reasons, checks, reviews, todos, routines = [], [], [], [], [], [], [], [], [], []
templates, exams, links, retros, tlogs, prios = [], [], [], [], [], []
_id = {}
def nid(p):
    _id[p] = _id.get(p, 0) + 1; return f'{p}{_id[p]}'

def node(id, parent, name, order, s=None, e=None, color=None):
    n = {'id': id, 'parentId': parent, 'name': name, 'order': order}
    if s is not None: n['startDay'] = s; n['endDay'] = e
    if color: n['colorHex'] = color
    nodes.append(n)
def lane(id, label, parts, color):
    lanes.append({'id': id, 'shortLabel': label, 'parts': parts, 'colorHex': color, 'isHidden': False})
def bar(lane_id, title, kind, s, e, total, unit, done=None):
    if done is None:
        done = total if e < TODAY else (0 if s > TODAY else int(total * (TODAY - s) / max(1, e - s) * R.uniform(.75, .95)))
    b = {'id': nid('b'), 'laneId': lane_id, 'title': title, 'kind': kind, 'startDay': s, 'endDay': e,
         'done': done, 'total': total, 'unit': unit, 'isNew': False, 'connectReviewCycle': False}
    bars.append(b); return b
def rec(day, lane_id, title, a, b, bar_id=None, amount=None):
    recs.append({'id': nid('pr_'), 'day': day, 'laneId': lane_id, 'title': title, 'isUntimedDid': False,
                 'startMin': a, 'endMin': b, 'barId': bar_id, 'amountText': amount, 'hasOverlapWarning': False})

# ───────── 영역 ─────────
C_S, C_U, C_H = '#4A5A80', '#2E7D5B', '#D6790F'
node('A:수능', None, '수능', 0, color=C_S)
node('A:대학', None, '대학', 1, color=C_U)
node('A:건강', None, '건강', 2, color=C_H)

# ───────── 수능: 해마다 인강 독학재수 계획표 ─────────
# (과목, 줄 색, [(강좌, 시작 월일, 끝 월일, 분량, 단위)])  강좌 이름은 README의 출처 표 참고. 날짜·분량은 지어낸 값.
CSAT = {2025: dt.date(2025, 11, 13), 2026: dt.date(2026, 11, 19), 2027: dt.date(2027, 11, 18)}
MOCK = {2025: [(6, 4, '6월 모의평가'), (9, 3, '9월 모의평가')],
        2026: [(6, 4, '6월 모의평가'), (9, 2, '9월 모의평가')],
        2027: [(6, 3, '6월 모의평가'), (8, 25, '8월 모의평가')]}
SUBJ = [
 ('kor', '국어', '#CF4A3F', '강민철', [
   ('강기분 독서·문학', (1, 2), (3, 20), 60, '강'), ('새기분 기출 분석', (3, 23), (6, 1), 56, '강'),
   ('우기분 주제별 기출', (6, 8), (8, 14), 40, '강'), ('강E분 EBS 연계', (4, 1), (9, 25), 48, '지문 묶음'),
   ('이감 모의고사', (8, 17), (11, 8), 20, '회')]),
 ('math', '수학(미적분)', '#2F63D8', '현우진', [
   ('시발점 수학Ⅰ·Ⅱ·미적분', (1, 2), (3, 6), 120, '강'), ('수분감 기출', (2, 16), (5, 15), 90, '강'),
   ('뉴런 미적분', (3, 9), (6, 26), 75, '강'), ('드릴', (6, 29), (8, 28), 45, '강'),
   ('킬링캠프 모의고사', (8, 31), (11, 8), 18, '회')]),
 ('eng', '영어', '#E08A1E', '조정식', [
   ('괜찮아 어법·구문', (1, 2), (2, 27), 40, '강'), ('믿어봐 글 읽는 법', (3, 2), (5, 8), 36, '강'),
   ('기출정식', (5, 11), (8, 7), 44, '강'), ('EBS 수능완성 연계', (8, 10), (11, 6), 30, '강')]),
 ('hist', '한국사', '#8D6E63', 'EBS', [
   ('수능특강 한국사', (7, 1), (8, 15), 20, '강'), ('기출 5개년', (10, 1), (11, 5), 10, '회')]),
 ('chem2', '화학Ⅱ', '#7A4FD0', '고석용', [
   ('베테랑의 개념완성', (1, 2), (4, 17), 70, '강'), ('베테랑의 기출 N제', (4, 20), (8, 7), 50, '강'),
   ('실전 모의고사', (8, 10), (11, 8), 24, '회')]),
 ('bio2', '생명과학Ⅱ', '#1E8E6E', '백호', [
   ('섬세한 개념 완성', (1, 2), (4, 10), 64, '강'), ('상크스', (4, 13), (7, 31), 48, '강'),
   ('실전 모의고사', (8, 3), (11, 8), 24, '회')]),
]
plan_tables = []
csat_bars = {}     # (year, subj) -> [bar]
for yi, y in enumerate((2025, 2026, 2027)):
    yy = (y + 1) % 100
    root = f's{yy}'
    s0, e0 = d(y, 1, 1), (CSAT[y] - D0).days
    node(root, 'A:수능', f'{yy}학년도 수능', yi, s0, e0)
    node(f'{root}_tam', root, '탐구', 4)
    rows = []
    for oi, (key, name, color, teacher, phases) in enumerate(SUBJ):
        lid = f'{root}_{key}'
        parent = f'{root}_tam' if key in ('chem2', 'bio2') else root
        node(lid, parent, name, oi)
        lane(lid, name, ['수능', f'{yy}학년도', name], color)
        csat_bars[(y, key)] = []
        for (title, (m1, d1), (m2, d2), total, unit) in phases:
            e = min(d(y, m2, d2), e0 - 3)
            b = bar(lid, f'{teacher} {title}' if teacher != 'EBS' else f'EBS {title}', '해야 하는 것', d(y, m1, d1), e, total, unit)
            csat_bars[(y, key)].append(b)
            rows.append((name, teacher, title, f'{m1}/{d1}', f'{date(e).month}/{date(e).day}', f'{total}{unit}'))
        if yi > 0:
            links.append({'a': f's{yy-1}_{key}', 'b': lid, 'kind': 'rel'})
    node(f'{root}_mock', root, '모의고사', 9)
    lane(f'{root}_mock', '모의고사', ['수능', f'{yy}학년도', '모의고사'], '#546E7A')
    for (m, dd, t) in MOCK[y]:
        bar(f'{root}_mock', t, '일정식', d(y, m, dd), d(y, m, dd), 0, '')
    bar(f'{root}_mock', f'{yy}학년도 수능', '일정식', e0, e0, 0, '')
    plan_tables.append((f'{y}년 ({yy}학년도 수능, 시험일 {CSAT[y].month}월 {CSAT[y].day}일)', rows))

# 하루 공부 틀: (과목, 시작, 끝). 2025는 독학재수 전일, 2026·2027은 대학과 병행(학기 중 저녁·주말, 방학 중 전일)
FULL = [('kor', hm(8), hm(9, 20)), ('math', hm(9, 30), hm(12)), ('chem2', hm(13), hm(15)),
        ('bio2', hm(15, 10), hm(17)), ('eng', hm(19), hm(20, 20)), ('math', hm(20, 30), hm(22, 20))]
EVENING = [('math', hm(19, 30), hm(21)), ('kor', hm(21, 10), hm(22))]
WEEKEND = [('math', hm(9), hm(12)), ('chem2', hm(13), hm(15)), ('bio2', hm(15, 10), hm(17)), ('eng', hm(19), hm(20))]

REASONS = [  # (시작, 끝, 글)
 (d(2025, 1, 28), d(2025, 1, 30), '설 연휴 (본가)'), (d(2025, 3, 17), d(2025, 3, 19), '독감 (열 39도)'),
 (d(2025, 10, 5), d(2025, 10, 7), '추석 연휴'), (d(2025, 11, 14), d(2025, 12, 31), '수능 끝, 쉬는 기간'),
 (d(2026, 2, 16), d(2026, 2, 18), '설 연휴'), (d(2026, 4, 20), d(2026, 4, 25), '중간고사 기간 (수능 공부 쉼)'),
 (d(2026, 6, 12), d(2026, 6, 19), '기말고사 기간 (수능 공부 쉼)'), (d(2026, 7, 6), d(2026, 7, 8), '장염'),
 (d(2026, 9, 24), d(2026, 9, 26), '추석 연휴'), (d(2026, 10, 19), d(2026, 10, 24), '중간고사 기간 (수능 공부 쉼)'),
 (d(2026, 11, 20), d(2026, 11, 29), '수능 끝, 쉬는 기간'),
]
for s, e, t in REASONS: reasons.append({'id': nid('r'), 'startDay': s, 'endDay': e, 'text': t})
def blocked(day): return any(s <= day <= e for s, e, _ in REASONS)

SEM = {  # 학기: (이름, 시작, 끝)
 '1-1': (d(2026, 3, 2), d(2026, 6, 19)), '1-2': (d(2026, 9, 1), d(2026, 12, 18)),
 '2-1': (d(2027, 3, 2), d(2027, 6, 18)), '2-2': (d(2027, 9, 1), d(2027, 12, 17)),
 '3-1': (d(2028, 3, 2), d(2028, 6, 16)), '3-2': (d(2028, 9, 1), d(2028, 12, 15)),
 '4-1': (d(2029, 3, 2), d(2029, 6, 15)), '4-2': (d(2029, 9, 3), d(2029, 12, 14)),
}
def in_sem(day): return any(s <= day <= e for s, e in SEM.values())

def cur_bar(y, key, day):
    c = [b for b in csat_bars[(y, key)] if b['startDay'] <= day <= b['endDay']]
    return c[-1] if c else None
prog = {}
for y in (2025, 2026):
    end = min((CSAT[y] - D0).days - 1, TODAY)
    for day in range(d(y, 1, 2), end + 1):
        if blocked(day): continue
        wd = day % 7       # 0=월
        mock = [t for (m, dd, t) in MOCK[y] if d(y, m, dd) == day]
        if mock:
            rec(day, f's{(y+1)%100}_mock', mock[0], hm(8, 40), hm(16, 37)); continue
        if y == 2025: slots = FULL if wd < 6 else FULL[1:3]
        else: slots = (EVENING if wd < 5 else WEEKEND) if in_sem(day) else (FULL if wd < 6 else FULL[1:3])
        if wd == 6 and y == 2025 and R.random() < .5: slots = []
        for key, a, b in slots:
            if R.random() < (.07 if y == 2025 else .14): continue          # 못 한 칸
            br = cur_bar(y, key, day)
            if br is None: continue
            k = prog.get(br['id'], 0)
            step = max(1, round(br['total'] / max(1, (br['endDay'] - br['startDay']) * 0.62)))
            lo, hi = min(br['total'], k + 1), min(br['total'], k + step)
            prog[br['id']] = hi
            name = br['title'].split(' ', 1)[1]
            unit = br['unit'] if br['unit'] in ('강', '회') else '묶음'
            title = f'{name} {lo}{unit}' if lo == hi else f'{name} {lo}~{hi}{unit}'
            jitter = R.choice((0, 0, 5, 10, -5))
            rec(day, br['laneId'], title, a + jitter, b + R.choice((0, 0, -10, 10, 15)), br['id'], f'{hi - lo + 1}{unit}')
for b in bars:      # 진도는 기록에서 센 값으로
    if b['id'] in prog: b['done'] = min(b['total'], prog[b['id']])

# ───────── 대학: 서울대학교 컴퓨터공학부(2026학번 가정) ─────────
# 과목 이름·구분·학점·권장 학년은 학부 홈페이지(README 출처). 학기 배치, 요일·시간, 선수 관계는 지어낸 값.
COURSES = {
 '1-1': [('수학 1', '교양', 2), ('수학연습 1', '교양', 1), ('물리학 1', '교양', 3), ('물리학실험 1', '교양', 1),
         ('대학 글쓰기 1', '교양', 2), ('대학영어 1', '교양', 2), ('컴퓨터의 개념 및 실습', '교양', 3), ('컴퓨팅 살펴보기', '전공선택', 1)],
 '1-2': [('수학 2', '교양', 2), ('수학연습 2', '교양', 1), ('물리학 2', '교양', 3), ('물리학실험 2', '교양', 1),
         ('대학 글쓰기 2: 과학기술글쓰기', '교양', 2), ('통계학', '교양', 3), ('이산수학', '전공필수', 3), ('프로그래밍연습', '전공선택', 3)],
 '2-1': [('공학수학 1', '교양', 3), ('컴퓨터프로그래밍', '전공필수', 3), ('논리설계', '전공필수', 3), ('자료구조', '전공필수', 3),
         ('컴퓨터공학세미나', '전공선택', 1), ('역사적 탐구와 철학적 사유 교양', '교양', 3)],
 '2-2': [('공학수학 2', '교양', 3), ('컴퓨터구조', '전공필수', 3), ('프로그래밍의 원리', '전공선택', 3), ('전기전자회로', '전공선택', 3),
         ('베리타스 강좌 1', '교양', 3), ('문화 해석과 상상 교양', '교양', 3)],
 '3-1': [('알고리즘', '전공필수', 3), ('시스템프로그래밍', '전공필수', 3), ('오토마타이론', '전공선택', 3), ('데이터베이스', '전공선택', 3),
         ('대학영어 2', '교양', 2), ('인간의 이해와 사회 분석 교양', '교양', 3)],
 '3-2': [('운영체제', '전공선택', 3), ('프로그래밍언어', '전공선택', 3), ('데이터통신', '전공선택', 3),
         ('소프트웨어 개발의 원리와 실습', '전공선택', 4), ('창의적통합설계1', '전공선택', 3)],
 '4-1': [('컴퓨터네트워크', '전공선택', 3), ('컴파일러', '전공선택', 3), ('인공지능', '전공선택', 3), ('기계학습 개론', '전공선택', 3),
         ('창의적통합설계2', '전공선택', 3), ('컴퓨터공학 학사논문연구', '전공필수', 3)],
 '4-2': [('딥러닝의 기초', '전공선택', 3), ('컴퓨터보안', '전공선택', 3), ('컴퓨터그래픽스', '전공선택', 3),
         ('소프트웨어공학', '전공선택', 3), ('IT 리더십 세미나', '전공선택', 1)],
}
PREREQ = [('수학 1', '수학 2'), ('수학 2', '공학수학 1'), ('공학수학 1', '공학수학 2'), ('물리학 1', '물리학 2'),
          ('컴퓨터의 개념 및 실습', '프로그래밍연습'), ('프로그래밍연습', '컴퓨터프로그래밍'), ('이산수학', '자료구조'),
          ('컴퓨터프로그래밍', '자료구조'), ('논리설계', '컴퓨터구조'), ('자료구조', '알고리즘'), ('컴퓨터구조', '시스템프로그래밍'),
          ('시스템프로그래밍', '운영체제'), ('자료구조', '프로그래밍언어'), ('오토마타이론', '컴파일러'), ('프로그래밍언어', '컴파일러'),
          ('데이터통신', '컴퓨터네트워크'), ('알고리즘', '인공지능'), ('인공지능', '기계학습 개론'), ('기계학습 개론', '딥러닝의 기초'),
          ('창의적통합설계1', '창의적통합설계2'), ('운영체제', '컴퓨터보안')]
SLOT = [(0, hm(9, 30), hm(10, 45)), (0, hm(11), hm(12, 15)), (0, hm(14), hm(15, 15)), (1, hm(9, 30), hm(10, 45)), (1, hm(11), hm(12, 15)),
        (1, hm(14), hm(15, 50)), (3, hm(14), hm(15, 15)), (4, hm(10), hm(11, 50)), (4, hm(13), hm(14, 50))]   # (요일, 시작, 끝). 주 2회 과목은 +2일
PAL = ['#2E7D5B', '#3E8E7E', '#5A9E4B', '#1F6F8B', '#4D7EA8', '#7D8E3A', '#2F8F6F', '#6C8F5A']
course_lane = {}
for si, (sem, cs) in enumerate(COURSES.items()):
    s, e = SEM[sem]
    sid = f'u{sem.replace("-", "")}'
    node(sid, 'A:대학', f'{sem[0]}학년 {sem[2]}학기', si, s, e)
    days = ['', '', '', '', '', '', '']
    for ci, (name, kind, credit) in enumerate(cs):
        lid = f'{sid}_c{ci+1}'; course_lane[name] = lid
        node(lid, sid, name, ci)
        lane(lid, name, ['대학', f'{sem[0]}학년 {sem[2]}학기', name], PAL[ci % len(PAL)])
        wd, a, b = SLOT[ci % len(SLOT)]
        twice = credit >= 3
        meet = [wd] + ([wd + 2] if twice and wd + 2 <= 4 else [])
        weeks = (e - s) // 7 + 1
        bar(lid, f'{name} 강의', '일정식', s, e, weeks * len(meet), '회')
        if credit >= 2:
            bar(lid, f'{name} 중간고사 대비', '해야 하는 것', s + 42, s + 55, 7, '주차 분량')
            bar(lid, f'{name} 기말고사 대비', '해야 하는 것', e - 20, e - 6, 8, '주차 분량')
            bar(lid, f'{name} 과제', '해야 하는 것', s + 14, e - 14, 4 if kind == '교양' else 6, '회')
        for w in range(weeks):
            for m in meet:
                day = s + w * 7 + (m - s % 7)
                if day < s or day > e: continue
                if day <= TODAY:
                    if not blocked(day) or '고사' in next(t for x, y2, t in REASONS if x <= day <= y2):
                        if R.random() > .04: rec(day, lid, f'{name} {w+1}주차 강의', a, b)
                elif day <= TODAY + 21:
                    scheds.append({'id': nid('s'), 'day': day, 'startMin': a, 'endMin': b, 'laneId': lid, 'title': f'{name} {w+1}주차 강의'})
        for m in meet: days[m] = (days[m] + ' · ' if days[m] else '') + name
        # 시험 기간 자습 기록
        if credit >= 2:
            for (lo, hi, lab) in ((s + 42, s + 55, '중간'), (e - 20, e - 6, '기말')):
                for day in range(lo, hi + 1):
                    if day <= TODAY and R.random() < .45:
                        a2 = R.choice((hm(16), hm(17), hm(20)))
                        rec(day, lid, f'{name} {lab}고사 정리', a2, a2 + R.choice((60, 90, 120)))
    templates.append({'id': nid('t'), 'name': f'{sem[0]}학년 {sem[2]}학기', 'colorHex': C_U, 'days': days,
                      'startDay': s, 'endDay': e, 'note': '수강 신청 결과에 따라 요일·시간이 달라질 수 있음'})

# ───────── 건강 ─────────
node('h_fit', 'A:건강', '운동', 0)
for i, (lid, name, color) in enumerate((('h_gym', '근력', '#D6790F'), ('h_run', '달리기', '#E0A21E'))):
    node(lid, 'h_fit', name, i); lane(lid, name, ['건강', '운동', name], color)
for i, (lid, name, color) in enumerate((('h_sleep', '수면', '#6B6FA8'), ('h_check', '검진·병원', '#B0554A'), ('h_weight', '체중', '#8A7A5A')), 1):
    node(lid, 'A:건강', name, i); lane(lid, name, ['건강', name], color)
for y in (2025, 2026, 2027):
    for q, (m1, m2, dd) in enumerate(((1, 3, 31), (4, 6, 30), (7, 9, 30), (10, 12, 31)), 1):
        bar('h_gym', f'{y}년 {q}분기 주 3회 근력', '시간식', d(y, m1, 1), d(y, m2, dd), 39, '회', done=0)
        bar('h_run', f'{y}년 {q}분기 주 2회 달리기', '시간식', d(y, m1, 1), d(y, m2, dd), 26, '회', done=0)
    bar('h_check', f'{y}년 건강검진', '일정식', d(y, 2, 20), d(y, 2, 20), 0, '')
    bar('h_check', f'{y}년 치과 정기 검진', '일정식', d(y, 8, 12), d(y, 8, 12), 0, '')
    bar('h_weight', f'{y}년 체중 {72 - (y - 2025) * 2}kg까지', '해야 하는 것', d(y, 1, 1), d(y, 12, 31), 52, '주 기록')
SICK = [(s, e) for s, e, t in REASONS if any(k in t for k in ('독감', '장염'))]
weight = 76.0
for day in range(d(2025, 1, 1), TODAY + 1):
    wd = day % 7
    sick = any(s <= day <= e for s, e in SICK)
    q = next(b for b in bars if b['laneId'] == 'h_gym' and b['startDay'] <= day <= b['endDay'])
    qr = next(b for b in bars if b['laneId'] == 'h_run' and b['startDay'] <= day <= b['endDay'])
    if wd in (0, 2, 4) and not sick and R.random() < .8:
        a = hm(6, 40) if date(day).year == 2025 else hm(17, 30)
        part = ('하체', '가슴·삼두', '등·이두')[(wd // 2) % 3]
        rec(day, 'h_gym', f'근력 {part}', a, a + R.choice((55, 60, 70)), q['id'], '1회'); q['done'] += 1
    if wd in (1, 5) and not sick and R.random() < .7:
        a = hm(6, 40) if wd == 1 else hm(7, 30)
        km = R.choice((4, 5, 5, 6, 8))
        rec(day, 'h_run', f'달리기 {km}km', a, a + km * 6 + R.randint(0, 6), qr['id'], f'{km}km'); qr['done'] += 1
    # 수면: 그날 밤 잠든 시각 ~ 다음 날 일어난 시각(자정을 넘긴다)
    bed = hm(23, 30) + R.choice((-20, 0, 0, 15, 30, 50)); wake = hm(6, 20) + R.choice((-10, 0, 0, 10, 30)) + (60 if wd >= 5 else 0)
    if R.random() < .93: rec(day, 'h_sleep', '수면', bed % 1440, wake)
    if wd == 6:
        weight += R.uniform(-.25, .12)
        wb = next(b for b in bars if b['laneId'] == 'h_weight' and b['startDay'] <= day <= b['endDay'])
        recs.append({'id': nid('pr_'), 'day': day, 'laneId': 'h_weight', 'title': f'체중 {weight:.1f}kg', 'isUntimedDid': True,
                     'startMin': None, 'endMin': None, 'barId': wb['id'], 'amountText': f'{weight:.1f}kg', 'hasOverlapWarning': False})
        wb['done'] = min(wb['total'], wb['done'] + 1) if wb['done'] < 52 else 52
for b in bars:
    if b['laneId'] == 'h_weight': b['done'] = sum(1 for r in recs if r.get('barId') == b['id'])
for y in (2025, 2026):
    for (m, dd, t) in ((2, 20, '건강검진'), (8, 12, '치과 정기 검진')):
        if d(y, m, dd) <= TODAY: rec(d(y, m, dd), 'h_check', f'{t}', hm(10), hm(11, 30))

# ───────── 그 밖 ─────────
def done_days(p, rule):
    return [day for day in range(d(2025, 1, 1), TODAY + 1) if (rule == '매일' or day % 7 < 5) and R.random() < p]
for t, rule, p, unit, goal in (('물 2L', '매일', .82, None, None), ('스트레칭 10분', '매일', .6, None, None),
                               ('영단어', '매일', .74, '개', 30), ('자기 전 휴대폰 끄기', '매일', .55, None, None), ('수업 자료 미리 받기', '평일', .5, None, None)):
    routines.append({'id': nid('r'), 'title': t, 'dayRule': rule, 'qtyUnit': unit, 'qtyGoal': goal, 'qtyVal': 0, 'doneDays': done_days(p, rule)})
for t, done in (('28학년도 수능 원서 접수 일정 확인', False), ('2학년 1학기 수강 신청 장바구니', False), ('인강 패스 연장', True),
                ('러닝화 교체', False), ('건강검진 예약 (2027년 2월)', False), ('이산수학 기말 범위 정리', False)):
    todos.append({'id': nid('d'), 'title': t, 'done': done})
for i, (t, l, stage, due, st) in enumerate((('이산수학 그래프 이론 정의', 'u12_c7', 2, TODAY, 'ing'), ('수학 2 급수 판정법', 'u12_c1', 1, TODAY + 1, 'ing'),
        ('물리학 2 맥스웰 방정식', 'u12_c3', 3, TODAY + 4, 'ing'), ('뉴런 미적분 급수 단원', 's27_math', 4, None, 'ok'), ('섬세한 개념 완성 유전자 발현', 's27_bio2', 1, None, 'exp'))):
    reviews.append({'id': nid('v'), 'title': t, 'laneId': l, 'stage': stage, 'dueDay': due, 'postponements': 3 if st == 'exp' else 0, 'status': st, 'customIntervals': None})
for (day, l, t, k) in ((TODAY - 2, 'u12_c7', '이산수학 과제 5', '해야 하는 것'), (TODAY - 1, 'u12_c8', '프로그래밍연습 과제 6', '해야 하는 것'), (TODAY - 1, 'h_gym', '근력 등·이두', '시간식 · 1시간')):
    checks.append({'id': nid('c'), 'day': day, 'laneId': l, 'title': t, 'kindLabel': k, 'status': 'pending'})
def exam(name, kind, items): exams.append({'id': nid('x'), 'name': name, 'kind': kind, 'area': '수능', 'items': items})
def it(n, mins, l=None): return {'subjectName': n, 'minutes': mins, 'laneId': l, 'breakMinutes': None, 'breakLabel': None}
def br(mins, lab=None): return {'subjectName': None, 'minutes': 0, 'laneId': None, 'breakMinutes': mins, 'breakLabel': lab}
exam('수능 (전 과목)', '복합', [it('국어', 80, 's28_kor'), br(30), it('수학', 100, 's28_math'), br(50, '점심'), it('영어', 70, 's28_eng'), br(20),
                              it('한국사', 30, 's28_hist'), br(10), it('화학Ⅱ', 30, 's28_chem2'), br(2), it('생명과학Ⅱ', 30, 's28_bio2')])
for n, mins, l in (('국어', 80, 's28_kor'), ('수학', 100, 's28_math'), ('영어', 70, 's28_eng'), ('화학Ⅱ', 30, 's28_chem2'), ('생명과학Ⅱ', 30, 's28_bio2')):
    exam(n, '단일', [it(n, mins, l)])
prios += [
 {'id': 'p25', 'name': '2025년 독학재수', 'startDay': d(2025, 1, 1), 'endDay': d(2025, 12, 31), 'areaOrder': ['A:수능', 'A:건강', 'A:대학'], 'innerLaneOrder': {}},
 {'id': 'p26', 'name': '2026년 1학년', 'startDay': d(2026, 1, 1), 'endDay': d(2026, 12, 31), 'areaOrder': ['A:대학', 'A:수능', 'A:건강'], 'innerLaneOrder': {}},
 {'id': 'p27', 'name': '2027년 2학년', 'startDay': d(2027, 1, 1), 'endDay': d(2027, 12, 31), 'areaOrder': ['A:대학', 'A:수능', 'A:건강'], 'innerLaneOrder': {}},
 {'id': 'p28', 'name': '3·4학년', 'startDay': d(2028, 1, 1), 'endDay': 1000000, 'areaOrder': ['A:대학', 'A:건강', 'A:수능'], 'innerLaneOrder': {}},
]
last = sorted((r for r in recs if not r['isUntimedDid'] and r['day'] >= TODAY - 6 and r['laneId'] != 'h_sleep'), key=lambda r: (r['day'], r['startMin']))
for r in last[-12:]:
    base = dt.datetime.combine(date(r['day']), dt.time()) - dt.timedelta(hours=9)       # 한국 시각 → UTC
    s = int((base - dt.datetime(1970, 1, 1)).total_seconds() * 1000) + r['startMin'] * 60000
    tlogs.append({'id': nid('t'), 'sessionId': f't{_id["t"]}', 'startMs': s, 'endMs': s + (r['endMin'] - r['startMin']) * 60000, 'nodeId': r['laneId'],
                  'barId': r['barId'], 'registered': True, 'kind': '일반', 'title': r['title'], 'isExam': False, 'crashed': False})

out = {'schemaVersion': 19, 'nodes': nodes, 'lanes': lanes, 'goalNodes': {}, 'goalGates': {}, 'goalEdges': [], 'nodeLinks': links,
       'periodPriorities': prios, 'bars': bars, 'schedules': scheds, 'plannerRecords': recs, 'checks': checks, 'reasons': reasons,
       'templates': templates, 'trackerTarget': {'nodeId': 'u12_c7', 'barId': None}, 'trackerLogs': tlogs, 'examTemplates': exams,
       'routines': routines, 'reviews': reviews, 'todos': todos, 'customAnalysisViews': [], 'retros': retros}
json.dump(out, open('app_state_3years.json', 'w'), ensure_ascii=False, separators=(',', ':'))

md = ['# 3년치 계획표 (생성 스크립트가 만든 표)\n', '조사 기록(결정 아님), 2026-12-10\n']
for title, rows in plan_tables:
    md += [f'\n## 수능 {title}\n', '| 과목 | 강사 | 강좌 | 시작 | 끝 | 분량 |', '|---|---|---|---|---|---|']
    md += [f'| {a} | {b} | {c} | {s} | {e} | {t} |' for a, b, c, s, e, t in rows]
md += ['\n## 대학 (서울대학교 컴퓨터공학부, 2026학번 가정)\n', '| 학기 | 기간 | 과목 (구분, 학점) | 학점 합 |', '|---|---|---|---|']
for sem, cs in COURSES.items():
    s, e = SEM[sem]
    md.append(f'| {sem} | {date(s)} ~ {date(e)} | ' + ', '.join(f'{n} ({k}, {c})' for n, k, c in cs) + f' | {sum(c for _, _, c in cs)} |')
md += ['\n### 선수 관계 (지어낸 값: 학부 홈페이지에는 선수 과목 표가 없었다)\n', '| 먼저 | 다음 |', '|---|---|'] + [f'| {a} | {b} |' for a, b in PREREQ]
md += ['\n## 건강\n', '| 무엇 | 계획 | 기록 |', '|---|---|---|',
       '| 근력 | 분기마다 주 3회(39회) | 월·수·금, 한 번에 55~70분 |', '| 달리기 | 분기마다 주 2회(26회) | 화·토, 4~8km |',
       '| 수면 | 계획 없음 | 매일 잠든 시각~일어난 시각 |', '| 체중 | 해마다 목표 체중 | 일요일마다 시간 없는 기록 |', '| 검진·병원 | 해마다 건강검진(2월), 치과(8월) | 간 날에 기록 |']
md += ['\n## 개수\n', '| 항목 | 개수 |', '|---|---|'] + [f'| {k} | {len(v)} |' for k, v in out.items() if isinstance(v, list)]
open('plan_tables.md', 'w').write('\n'.join(md) + '\n')
print({k: len(v) for k, v in out.items() if isinstance(v, list)}, 'today', TODAY)
