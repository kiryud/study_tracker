# spec/tests/logic_tests.md, render_tests.md 를 만든다.
# 순서:
#   1) python3 extract_tests.py <app dir> tests.json          (테스트 선언마다 본문 특징)
#   2) flutter test --machine > vm.jsonl ; python3 results.py vm.jsonl <app dir> inst.json   (선언별 실행 결과)
#   3) python3 gen_docs.py <repo root> tests.json inst.json "<크롬 실행 결과 문장>" [dump.json]
# 근거 규칙(RULES)과 구성 요소(COMPS)는 옮기기 전 파일 이름으로 적혀 있어, split_map_1213.json 으로 새 파일 → 옛 파일을 찾아 맞춘다.
import json, re, sys, collections

root, t2p, instp, chrome_note = sys.argv[1:5]
D = json.load(open(t2p))
INST = json.load(open(instp))
APP = 'frontend/study_tracker/'
import os
_sm = f'{root}/spec/tests/split_map_1213.json'
SM = json.load(open(_sm)) if os.path.exists(_sm) else dict(targets={}, entry={})
OLD_OF = {k: v['old'] for k, v in SM['targets'].items()}
TITLE_OF = {k: v['title'] for k, v in SM['targets'].items()}
# 다섯 칸 판정(본문을 읽어 정한 것). 있으면 글자 규칙으로 낸 값 대신 이 값을 쓴다.
_jp = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'judgments.json')
JUDG = json.load(open(_jp))['tests'] if os.path.exists(_jp) else {}
JCOLS = ('전제', '동작', '안쪽', '바깥쪽')
changed = collections.Counter()
FLOW_ENTRY = next((v[0] for v in SM['entry'].values()), 'test/flows/flows_1210_test.dart')
FEATURE = {
    'dashboard': '대시보드', 'tracker': '트래커', 'planner': '플래너 공통', 'planner_infinite': '플래너 ∞ 보기',
    'planner_calendar': '플래너 캘린더 보기', 'planner_gantt': '플래너 간트', 'planner_area': '플래너 영역 관리',
    'planner_template': '플래너 템플릿', 'reminder': '리마인더', 'analysis': '분석', 'settings': '설정',
    'onboarding': '나에게 맞추기·첫 실행', 'account_sync': '계정·동기화', 'common': '공통',
    'data': '데이터(시드·초기화·저장 형식)', 'flows': '사용 흐름',
}

SRC = {
    'C': ('CLAUDE.md', 'CLAUDE.md'),
    'D': ('spec/decisions.md', 'decisions.md'),
    'B': ('spec/ver.1.0.1/study_tracker 1.0.1 뼈대 설계 (최신).md', '뼈대'),
    'P': ('spec/ver.1.0.1/study_tracker 1.0.1 페이지와 연결 (최신).md', '연결'),
}
LINES = {k: open(f'{root}/{v[0]}').read().split('\n') for k, v in SRC.items()}
used_refs = set()


def ref(r):
    used_refs.add(r)
    return f'{SRC[r[0]][1]}:{r[1:]}'


def refs(rs):
    return ', '.join(ref(r) for r in rs)


def quote(r, n=170):
    s = LINES[r[0]][int(r[1:]) - 1].strip()
    s = re.sub(r'^[-*]\s*', '', s)
    return s if len(s) <= n else s[:n] + '…'


def R(s):
    return s.split()


# 근거 규칙: (파일 정규식, 이름 정규식 또는 None, 근거 줄들). 파일 주제·테스트 이름으로 맞춘 것이다.
RULES = [
    (r'flows_1210', r'^F1 ', R('P28 P35 P40 D147')),
    (r'am2_reviews|pure/periodic_review', None, R('B623 B625 B631 B606 D106 D107')),
    (r'app_text_controller_af', None, R('C49 D42')),
    (r'area_node_detail', None, R('B389 B393')),
    (r'audit_stage1', r'일시정지', R('B288')),
    (r'audit_stage1', r'다시 열면', R('B689')),
    (r'audit_stage1', r'#1 쉬는 동안에도 앱 시계', R('C63')),
    (r'audit_stage3', r'우선순위|순서', R('B128 D136')),
    (r'audit_stage3', r'구조 편집', R('B390')),
    (r'audit_stage4', r'하루 시작 시각을 바꿔도|하루 시작 0', R('B681')),
    (r'audit_stage4', r'일요일|주 시작', R('B684')),
    (r'audit_stage4', r'자정을 넘긴', R('C64 B683')),
    (r'audit_stage4', r'앱이 죽', R('B689')),
    (r'audit_stage5', r'기한 창|투두 ↔', R('B609 B359')),
    (r'audit_stage5', r'미루', R('B631')),
    (r'audit_stage6', r'지금 시각 선', R('C63')),
    (r'audit_stage6', r'점유 시간은|글자·숫자는 데이터에서|분량은 사용자가', R('C58 C61')),
    (r'audit_stage6', r'스낵바 글자는 한 줄', R('C43')),
    (r'audit_stage6', r'시트 버튼은 고정', R('C53')),
    (r'audit_stage6', r'결과 창 버튼은 아래 인셋', R('C53 C54')),
    (r'audit_stage6', r'안전 영역', R('C54')),
    (r'audit_stage6', r'전체 메뉴.*프라임', R('C50')),
    (r'audit_stage6', r'원판 크기', R('C24')),
    (r'av_fixes', r'프라임 바탕', R('D40')),
    (r'az_decisions', r'AZ-1', R('D90')),
    (r'az_decisions', r'AZ-2', R('D94 B487 B488')),
    (r'az_decisions', r'AZ-3', R('D98')),
    (r'az_decisions', r'AZ-8', R('D111')),
    (r'bf_week_widget', None, R('D79')),
    (r'bh_no_shadow', None, R('C17 D35 D37')),
    (r'bi_time_wheel', None, R('D49 D50')),
    (r'calendar_day_start|pure/day_window', None, R('B681')),
    (r'calendar_marks', None, R('B534 B536 D96 D98 D99')),
    (r'calendar_redesign_f', r'종일', R('B489 D93')),
    (r'calendar_redesign_f', r'\+N', R('B488')),
    (r'calendar_redesign_f', r'F-5', R('C25 C23')),
    (r'cleanup_j', r'J-1', R('C13 D30')),
    (r'clock_fit_ac', None, R('C24')),
    (r'fullscreen_clock_ratio', None, R('C24 B231')),
    (r'coachmark_', None, R('D110 C13')),
    (r'dashboard_tap_au', None, R('D76')),
    (r'today_study_graphs_an', None, R('D78')),
    (r'date_item_dots_at', None, R('D97 B539')),
    (r'date_time_picker_x', None, R('D51 B684 B540')),
    (r'datetime_unify_t', None, R('C64 C67 B683')),
    (r'first_run', None, R('P26')),
    (r'hierarchy_timer', None, R('B287 B288 B289 B301 B304 B306')),
    (r'holidays_l3|korean_holidays|red_days|red_day_marks', None, R('B540 B512 D95')),
    (r'infinite_ba', None, R('D86 D89 B477')),
    (r'infinite_head_aq', None, R('D83 D84 B460')),
    (r'infinite_head_aw|infinite_labels_ai|calendar_label_groups', None, R('D85')),
    (r'infinite_head_min3_bc', None, R('D87')),
    (r'infinite_lone_area_ar', None, R('D88')),
    (r'pure/infinite_header', r'병합|빈 칸|빈 줄', R('D88')),
    (r'pure/infinite_header', r'3행', R('D87')),
    (r'layout_overflow', None, R('C25 C23 C45 C60')),
    (r'motivation_', None, R('D65')),
    (r'nav_and_wrap', None, R('C50 C51 D39 C46')),
    (r'node_hide|node_hidden', None, R('B122 B392')),
    (r'number_field_be', None, R('D44 D45 D47')),
    (r'onboarding_area_ag', None, R('D58 D59 D60')),
    (r'pure/area_color', None, R('D60')),
    (r'onboarding_kids_ay', None, R('D62')),
    (r'onboarding_exam_preview_bb', None, R('D63')),
    (r'pomodoro_cycle_ah', None, R('D64')),
    (r'period_template_calendar', None, R('B526 B527 B528 B529 B530')),
    (r'period_template_manage', None, R('B523 B524 B525 D132')),
    (r'pure/plan_hours_amount', None, R('B353')),
    (r'planner_design_l2', None, R('B540 B684')),
    (r'pure/app_data', None, R('C57 C61')),
    (r'pure/migration', None, R('C68')),
    (r'pure/time_zone', None, R('B681')),
    (r'web_int_safety', None, R('C26')),
    (r'reason_cover', None, R('B573')),
    (r'seed_and_reset', None, R('C59 C69 C60')),
    (r'unit/seed_integrity', None, R('C59')),
    (r'selection_style_ak', None, R('D40')),
    (r'structure_add_o', None, R('B390')),
    (r'sync_backup', None, R('B690')),
    (r'tracker_skeleton', None, R('C52 C53 C54')),
    (r'tracker_tabs', r'원판|카운트다운', R('B227')),
    (r'wheel_ae', None, R('D43 D57')),
    (r'settings_behavior', r'숫자 입력칸|숫자 입력', R('D44 D47')),
    (r'settings_behavior', r'한 줄 가로 스크롤', R('C48')),
    (r'notification_inbox', r'특이사항 목록|특이사항 머리', R('B483')),
    (r'measurement_rules', r'다른 측정 시작 막힘', R('B287')),
    (r'measurement_rules', r'다시 열기', R('B689')),
]
# 따로 적어 둘 것(테스트 선언 → 문장)
NOTES_BY_NAME = {
    ('az_decisions', 'AZ-8'): '사용자 말 기록 spec/decisions.md:111은 "\'지금 정하는 것\' 상자 유지"인데 이 테스트는 "상자 없음"을 기대한다. 어느 쪽이 맞는지 확인이 필요하다.',
}

NAV = re.compile(r'^(select|open|close|toggle)?\w*(Tab|ViewMode|Branch|Page)$|^selectMainTab$')


def esc(s):
    return s.replace('|', '\\|').replace('\n', ' ')


def widths_of(names):
    ws, hs = [], []
    for n in names:
        m = re.search(r'(?<![\d.-])(\d{3,4})(?:\.0)?\s*[x×]\s*(\d{3,4})', n)
        if m:
            ws.append(int(m.group(1)))
            hs.append((int(m.group(1)), int(m.group(2))))
            continue
        for m in re.finditer(r'(?<![\d.\-/])(\d{3,4})(?:\.0)?(?![\d\-])', n):
            v = int(m.group(1))
            if 300 <= v <= 1999:
                ws.append(v)
                break
    return sorted(set(ws)), sorted(set(hs))


def scales_of(names, t):
    sc = set()
    for n in names:
        for m in re.finditer(r'(?:s=|배율 |글자 |× ?|×)(1\.[03])|(1\.3)배', n):
            sc.add(m.group(1) or m.group(2))
    if not sc:
        sc.add('1.3' if t['scale13'] else '1.0')
    return sorted(sc)


def yn(b):
    return '있음' if b else '없음'


tests = []  # 평평한 목록
for x in D:
    f = x['file']
    of = OLD_OF.get(f, f)  # 옮기기 전 파일(근거·구성 요소 규칙은 이 이름으로 맞춘다)
    _seen = collections.Counter()
    for t in x['tests']:
        key = f'{f}:{t["line"]}'
        _jn = t['name'].removesuffix(' (이름이 변수)')  # judgments.json 은 선언 글자 그대로를 키로 쓴다
        _seen[_jn] += 1
        jkey = f"{f}::{_jn}" + (f"#{_seen[_jn]}" if _seen[_jn] > 1 else '')
        inst = INST.get(key, [])
        if f == 'integration_test/flows_1210.dart':
            inst = [i for i in next((v for k, v in INST.items() if k.startswith(FLOW_ENTRY + ':')), []) if i[0].startswith(t['name'].split(' ')[0] + ' ')]
        names = [i[0] for i in inst]
        full = names[0] if len(names) == 1 else t['name']
        if len(names) > 1 and '이름이 변수' in t['name']:
            full = ' / '.join(names)
        elif len(names) > 1:
            # 묶음 이름(공통 앞머리)
            pre = names[0]
            for n in names[1:]:
                while not n.startswith(pre):
                    pre = pre[:-1]
            grp = pre[:pre.rfind(' ') + 1] if ' ' in pre else ''
            if t['name'][:6] and grp and not t['name'].startswith(grp.strip()[:6]) and '$' not in grp:
                full = grp + t['name']
        if '$' in full and names:
            full = names[0] + (f' … (같은 선언이 이름만 바꿔 {len(names)}번 돈다. 마지막: {names[-1]})' if len(names) > 1 else '')
        match_name = ' '.join(names) if names else t['name']
        rs, seen = [], set()
        for fr, nr, rr in RULES:
            if re.search(fr, of) and (nr is None or re.search(nr, match_name)):
                for r in rr:
                    if r not in seen:
                        seen.add(r)
                        rs.append(r)
        # 분류
        exp, ui, st, val, geom = t['exp'], t['ui'], t['st'], t['val'], t['geom']
        helper_note = ''
        if exp == 0 and of.endswith('audit_stage6_test.dart'):
            ui = geom = 1
            exp = 1
            helper_note = '보조 함수(expectOnScreen·expectEdgeToEdge) 안에서 expect'
        if exp == 0 and of.endswith('exam_timeline_h4_test.dart'):
            ui, val, exp = 1, 1, 1
            t['gest'] = True
            helper_note = '보조 함수(_run) 안에서 expect'
        nonnav = [m for m in t['noti'] if not NAV.search(m)]
        ws, whs = widths_of(names)
        scs = scales_of(names, t)
        is_pure = '/pure/' in f or '/unit/' in f
        if exp == 0:
            cls = 'expect 없음'
        elif is_pure:
            cls = '로직'
        elif 'layout_overflow' in f:
            cls = '그리기'
        else:
            rend = geom > 0 or (t['take_exc'] and len(names) > 1 and bool(ws))
            logi = st > 0 or t['gest'] or bool(nonnav) or (val > 0 and ui == 0)
            cls = '둘 다' if rend and logi else '그리기' if rend else '로직' if logi else '그리기'
        mech = dict(분류=cls, 전제=yn(t['pre']), 동작=yn(t['gest'] or bool(nonnav)), 안쪽=yn(st > 0 or val > 0), 바깥쪽=yn(ui > 0))
        if cls == 'expect 없음':
            mech.update(전제='없음', 안쪽='없음', 바깥쪽='없음')
        j = JUDG.get(jkey)
        if JUDG and j is None:
            j = dict(분류=cls, **{c: '판정 없음(judgments.json 에 없음)' for c in JCOLS})
        j = j or mech
        for c in ('분류',) + JCOLS:
            if j[c] != mech[c]:
                changed[c] += 1
        if any(j[c] != mech[c] for c in ('분류',) + JCOLS):
            changed['테스트'] += 1
        changed['애매'] += any(j[c].startswith('애매') for c in JCOLS)
        cls = j['분류']
        if j is not mech:
            helper_note = ''
        res = collections.Counter(i[1] for i in inst)
        if not inst:
            run = '안 돌림'
        else:
            parts = []
            if res.get('success'):
                parts.append(f'통과 {res["success"]}')
            if res.get('skip'):
                parts.append(f'skip {res["skip"]}')
            bad = sum(v for k, v in res.items() if k not in ('success', 'skip'))
            if bad:
                parts.append(f'실패 {bad}')
            run = ' · '.join(parts)
        where = t['screens'] or x['screens'][:4] or [i + '.dart' for i in x['imports'][:3]]
        if f in TITLE_OF and f.split('/')[1] in ('logic', 'render'):
            fo = f.split('/')[2]
            where = [(FEATURE[fo] + ' › ' if fo in FEATURE else '') + TITLE_OF[f]]
        note = next((msg for (fp, npat), msg in NOTES_BY_NAME.items() if fp in of and npat in match_name), '')
        tests.append(dict(
            f=f, of=of, note=note, line=t['line'], name=full, decl=t['name'], names=names, refs=rs, cls=cls, run=run, res=res,
            pre=j['전제'] == '있음', act=j['동작'] == '있음', inner=j['안쪽'] == '있음', outer=j['바깥쪽'] == '있음', judg=j,
            exp=exp, helper_note=helper_note,
            where=' · '.join(where), ws=ws, whs=whs, scs=scs, empty=t['empty'], kw=t['kw'], head=x['head'],
            skipdecl=t['skip'], pure=is_pure, bsizes=[(int(a), int(b)) for a, b in t['sizes']], fsizes=[(int(a), int(b)) for a, b in x['file_sizes']], t=t, noti=t['noti'], ninst=len(names),
        ))

by_file = collections.OrderedDict()
for t in tests:
    by_file.setdefault(t['f'], []).append(t)
HEAD = {x['file']: x['head'] for x in D}


def reftxt(t):
    return refs(t['refs']) if t['refs'] else '근거 못 찾음'


def ref_index(used):
    out = ['| 줄 | 그 줄에 적힌 말 |', '|---|---|']
    order = {'C': 0, 'D': 1, 'B': 2, 'P': 3}
    for r in sorted(used, key=lambda r: (order[r[0]], int(r[1:]))):
        out.append(f'| {SRC[r[0]][1]}:{r[1:]} (`{SRC[r[0]][0]}`) | {esc(quote(r))} |')
    return out


# ───────────────────────── logic_tests.md
L = []
logic = [t for t in tests if (t['cls'] in ('로직', '둘 다', 'expect 없음') or t['f'].startswith('test/logic/')) and 'catalog_shots' not in t['f']]
misplaced = [t for t in tests if t['cls'] == '그리기' and t['f'].startswith('test/logic/')]
total_decl = len(tests)
total_inst = sum(t['ninst'] for t in tests)
cnt = collections.Counter(t['cls'] for t in tests)
L += [
    '# 비즈니스 로직 테스트',
    '',
    '2026-12-13에 지금 있는 테스트를 읽어 만든 문서다(`spec/tests/queue_1213.md`). 테스트와 앱 코드는 고치지 않았다.',
    '유지·고침·삭제는 여기서 정하지 않았다. 모두 **사용자 판단 필요**다.',
    '',
    '## 읽는 법',
    '',
    '- 테스트 하나 = `testWidgets(...)`/`test(...)` 선언 하나. 반복문 안의 선언은 여러 번 돌지만 한 줄로 적고 "실행" 칸에 돈 횟수를 적었다.',
    f'- 전체 선언 {total_decl}개(실행 {total_inst}번) 가운데 이 문서에는 분류가 "로직", "둘 다", "expect 없음"인 것과 `test/logic/` 아래 있는 것을 모두, {len(logic)}개 적었다. `test/render/` 아래 "그리기"는 `render_tests.md`에 있다.',
    '- **가정(테스트 이름)**: 테스트 이름이 곧 그 테스트가 맞다고 가정하는 동작이다. 확인해 주실 것은 줄마다 같다: "이 테스트는 이름에 적힌 대로 동작해야 한다고 가정한다. 이 가정이 맞는가?" 이름만으로 뜻을 알 수 없으면 그 줄을 알려 주면 풀어 쓴다.',
    '- **의도**: 파일마다 "머리말"로 옮겨 적었다. 머리말은 옮기기 전 테스트 파일 맨 위 주석이고 테스트를 쓸 때 Claude가 적은 말이다. 사용자 말이 아니다.',
    '- **파일**: 2026-12-13에 기능·화면 단위로 나눴다(`split_map_1213.md`). 로직은 `test/logic/<기능>/`, 그리기는 `test/render/<구성 요소>/`, 순수 계산은 `test/pure/`. **위치** 칸은 새 파일의 기능 이름이다.',
    '- 분류가 "둘 다"인 테스트는 쪼개지 않고 로직 쪽 파일에 두었다. **쪼갤지 사용자 판단 필요.**',
    f'- 폴더는 판정에 맞췄다(`queue_1213d.md` 1번): `test/logic/`에는 "로직"·"둘 다"만, `test/render/`에는 "그리기"와 스크린샷용 "expect 없음" 2개만 있다. `test/logic/` 아래 "그리기" 선언: {len(misplaced)}개.',
    '- **근거**: 사용자 말(`spec/decisions.md`), 설계 문서 (최신), `CLAUDE.md` 가운데 이 테스트의 주제와 맞는 줄. 파일 주제와 테스트 이름으로 맞췄고, 테스트가 기대하는 값 하나하나를 그 줄과 대조하지는 않았다. 맞는 줄을 찾지 못하면 "근거 못 찾음"이다. 머리말이 드는 `issues_1208` 등은 근거로 치지 않았다. "뼈대"는 `뼈대 설계 (최신).md`, "연결"은 `페이지와 연결 (최신).md`다. 줄 내용은 "근거로 든 줄"에 옮겼다.',
    '- 아래 다섯 칸은 테스트 본문을 읽어 판정했다(`queue_1213c.md` 3번). 판정은 `spec/tests/tools/judgments.json`에 있고 이 문서는 그 파일을 읽어 만든다. 판정이 틀린 줄은 알려 주면 그 파일을 고친다. 판정하기 애매한 칸은 "애매: 이유"로 적었다.',
    '  - **분류**: 화면 위치·크기·색·모양만 보면 "그리기", 상태나 동작 뒤 결과(화면에 무엇이 있고 없는지 포함)를 보면 "로직", 한 테스트가 둘을 다 보면 "둘 다". `test/pure`는 모두 "로직". expect가 하나도 없으면 "expect 없음".',
    '  - **전제**: 첫 동작보다 앞에서 시작 상태를 expect로 확인하는가. 보조 함수 안의 expect도 첫 동작보다 앞이면 센다.',
    '  - **동작**: 사용자 동작(누르기·끌기·입력)이나 상태를 바꾸는 호출(notifier 호출, 시간 흐르게 하기, 시각 바꾸기, 다시 띄우기 등)이 있는가. 보조 함수 안에서 해도 센다. 처음 앱을 띄우는 것은 세지 않는다.',
    '  - **안쪽**: 상태·저장 값·함수 결과를 보는 expect가 있는가.',
    '  - **바깥쪽**: 화면에 보이는 것(`find.…`, 위젯 속성, 위치·크기·색)을 보는 expect가 있는가. 상태 객체 값만 보면 바깥쪽이 아니다.',
    f'- **실행**: `flutter test` 결과(2026-12-13). 크롬: {chrome_note}',
    '',
    '## 요약',
    '',
    '| 파일 | 테스트 수 | 실행 횟수 | 근거 못 찾음 | 전제 없음 | 바깥쪽 결과 없음 | 통과·실패·skip |',
    '|---|---|---|---|---|---|---|',
]
lf = collections.OrderedDict()
for t in logic:
    lf.setdefault(t['f'], []).append(t)
tot = collections.Counter()
for f, ts in lf.items():
    r = collections.Counter()
    for t in ts:
        r.update(t['res'])
    nr = sum(1 for t in ts if not t['refs'])
    npre = sum(1 for t in ts if not t['pre'])
    no = sum(1 for t in ts if not t['outer'])
    ni = sum(t['ninst'] for t in ts)
    bad = sum(v for k, v in r.items() if k not in ('success', 'skip'))
    L.append(f'| `{f}` | {len(ts)} | {ni} | {nr} | {npre} | {no} | 통과 {r.get("success", 0)} · 실패 {bad} · skip {r.get("skip", 0)}{" · 안 돌림 " + str(sum(1 for t in ts if not t["ninst"])) if any(not t["ninst"] for t in ts) else ""} |')
    tot.update(n=len(ts), ni=ni, nr=nr, npre=npre, no=no, ok=r.get('success', 0), bad=bad, skip=r.get('skip', 0))
L.append(f'| **합계** | **{tot["n"]}** | **{tot["ni"]}** | **{tot["nr"]}** | **{tot["npre"]}** | **{tot["no"]}** | 통과 {tot["ok"]} · 실패 {tot["bad"]} · skip {tot["skip"]} |')
L += ['', '바깥쪽 결과가 없는 것 가운데 `test/pure`, `test/unit`은 화면 없이 함수만 부르는 테스트다.', '']

noexp = [t for t in tests if t['cls'] == 'expect 없음']
L += ['## 따로 확인할 것', '', '### expect가 없는 테스트', '']
for t in noexp:
    why = ''
    if 'flows_1210' in t['f']:
        why = '`_expect`는 기대와 다르면 그 흐름을 "막힘"으로 `spec/flow_test_1210.jsonl`에 적고 넘어간다. 테스트는 실패하지 않는다.' if '_expect' in t['t']['helpers'] else '기대를 확인하는 줄이 없다. 누를 것이 화면에 없으면 "막힘"으로 적고 넘어간다.'
    elif 'catalog_shots' in t['f']:
        why = '스크린샷을 찍는 용도다. `CATALOG_SHOTS=1`일 때만 돈다.'
    L.append(f'- `{t["f"]}:{t["line"]}` {esc(t["name"])} — {why} ({t["run"]})')
L += ['', '### 사용자 말과 어긋나 보이는 테스트', '']
for t in tests:
    if t['note']:
        L.append(f'- `{t["f"]}:{t["line"]}` — {t["note"]}')
L += ['', '### 돌리지 않은 테스트', '']
for t in tests:
    if not t['ninst']:
        why = '기기가 있어야 도는 통합 테스트라 `flutter test`에 들지 않는다.' if 'integration_test/app_test' in t['f'] else '`CATALOG_SHOTS=1`일 때만 돈다.' if 'catalog_shots' in t['f'] else ''
        L.append(f'- `{t["f"]}:{t["line"]}` {esc(t["name"])} — {why}')
L.append('')

body = []
for f, ts in lf.items():
    body += [f'## `{f}`', '']
    hd = HEAD.get(f, '')
    if f in TITLE_OF:
        body.append(f'- 기능: {esc(TITLE_OF[f])}')
        body.append(f'- 옮기기 전: `{OLD_OF[f]}`')
        hd = hd.split('옮기기 전 머리말:', 1)[1].strip() if '옮기기 전 머리말:' in hd else ''
    body.append(f'- 머리말(옮기기 전 테스트 파일에 적혀 있던 말): {esc(hd)}' if hd else '- 머리말 없음')
    body += ['', '| 줄 | 가정(테스트 이름) | 분류 | 위치 | 근거 | 전제 | 동작 | 안쪽 | 바깥쪽 | 실행 |', '|---|---|---|---|---|---|---|---|---|---|']
    for t in ts:
        name = esc(t['name'])
        if t['helper_note']:
            name += f' ({t["helper_note"]})'
        if bool(t['note']):
            name += ' **(따로 확인할 것 참고)**'
        jd = t['judg']
        body.append(f'| {t["line"]} | {name} | {t["cls"]} | {esc(t["where"])} | {reftxt(t)} | ' + ' | '.join(esc(jd[c]) for c in JCOLS) + f' | {t["run"]} |')
    body.append('')
logic_used = set(used_refs)
L += ['## 근거로 든 줄', ''] + ref_index(logic_used) + ['']
L += body
open(f'{root}/spec/tests/logic_tests.md', 'w').write('\n'.join(L))

# ───────────────────────── render_tests.md
used_refs.clear()
rend = [t for t in tests if t['cls'] in ('그리기', '둘 다')]


def has(t, *kws):
    return any(k in t['kw'] for k in kws)


def N(t, pat):
    return re.search(pat, ' '.join(t['names']) or t['name']) is not None


def F(t, pat):
    return re.search(pat, t['of']) is not None


# (제목, 근거, 파일 정규식, 이름 정규식, 본문 위젯 이름, 따로 보는 조건)
COMPS = [
    ('창 크기 구간별 overflow', R('C25 C22'), 'layout_overflow', r'overflow|오류 없음|넘치지|넘침 없음|잘리지 않', [], lambda t: t['t']['take_exc'] and t['ninst'] > 1 and bool(t['ws'])),
    ('글자 배율 1.3', R('C23'), 'layout_overflow', None, [], lambda t: '1.3' in t['scs']),
    ('한 줄 + 말줄임, 줄바꿈 허용 구역(AllowWrap)', R('C41 C42 C43 C45'), 'layout_overflow', r'한 줄|말줄임|줄바꿈|두 줄', ['maxLines', 'TextOverflow', 'AllowWrap'], None),
    ('잘린 글자 전체 보기(TruncatedTextReveal)', R('C46 C47'), None, r'전체 보기|길게 누|잘린 글자', ['TruncatedTextReveal'], None),
    ('ChipRow(한 줄, 모자라면 가로 스크롤)', R('C48'), None, r'가로 스크롤', ['ChipRow'], None),
    ('입력칸(AppTextEditingController, 한글 조합 밑줄)', R('C49 D42'), 'app_text_controller', None, ['AppTextEditingController'], None),
    ('내비게이션 선택 표시(NavTabBar·NavCapsuleBar)', R('C50 C51 D39'), r'nav_and_wrap|drawer_q|side_nav_fit', r'내비|미니 탭|캡슐|전체 메뉴', ['NavTabBar', 'NavCapsuleBar'], None),
    ('고르기 표시(프라임 바탕 + 흰 글자)', R('D40 D90'), 'selection_style', r'프라임', [], None),
    ('공통 골격(같은 역할은 같은 자리·같은 크기)', R('C52'), None, r'골격|자리 같음|같은 자리|제자리|같은 위젯', ['TrackerSkeleton'], None),
    ('버튼 고정, 내용만 스크롤', R('C53'), None, r'버튼은 고정|버튼.*고정|버튼이 보이고|버튼이 화면 안|목록만 스크롤|목록 안에서만 스크롤|내용만 스크롤', [], None),
    ('안전 영역(본문은 끝까지, 누르는 요소만 인셋을 피함)', R('C54'), None, r'안전 영역|인셋|끝까지', ['viewPadding', 'SafeArea'], None),
    ('그림자 없음', R('C17 D35 D36 D37'), 'bh_no_shadow', r'그림자', ['boxShadow'], None),
    ('회색 처리(회색 바탕·회색 사각형을 멋대로 쓰지 않음)', R('C18 D38 D50 D79'), None, r'회색', [], None),
    ('비율로 크기가 정해지는 요소(시계·원판)', R('C24'), r'clock_fit|fullscreen_clock_ratio', r'원판 크기|짧은 변|시계는 칸의|칸 안:', [], None),
    ('상시 설명 문구 없음', R('C12 C13 C14 C15 D29 D30 D31 D32 D33'), None, r'안내 문장 없음|안내 글자 없음|문구 없음|글자가 없|글자 없음|설명.*없', [], None),
    ('처음 사용 안내와 ? 도움말', R('D110 C13'), 'coachmark', r'도움말|코치마크|설명 상자', [], None),
    ('스낵바(토스트 아님, 한 줄)', R('C16 C43 D34'), None, r'스낵바', ['SnackBar'], None),
    ('형태는 창 크기 구간마다 고정(다음 줄로 내리지 않음)', R('C40'), None, r'같은 구조|다음 줄|겹치지 않고 툴바 안', [], None),
    ('시각 휠', R('D43 D48 D49 D50 D57'), r'bi_time_wheel|wheel_ae', None, [], None),
    ('숫자 입력칸(숫자 휠 없음)', R('D44 D45 D47'), 'number_field_be', r'숫자 입력칸', [], None),
    ('날짜 입력 미니 달력', R('D51'), 'date_time_picker_x', None, [], None),
    ('∞ 보기 머리(3줄, 병합, 1·3·7, 최소 3줄, 빈 칸 병합)', R('D83 D84 D85 D86 D87 D88'), r'test/infinite_head|test/infinite_header|infinite_labels|infinite_lone_area|infinite_ba', None, [], None),
    ('∞ 보기 노란 점', R('D89 D37'), None, r'노란 점', [], None),
    ('∞ 보기 고른 날(프라임 채움)', R('D90'), None, r'AZ-1', [], None),
    ('연·월 보기 날짜를 누르면 작은 창', R('D94'), None, r'작은 창', [], None),
    ('주·일 보기 종일 줄 없음', R('D93'), None, r'종일', [], None),
    ('빨간 날', R('D95'), r'red_day_marks|holidays_l3|planner_design_l2', r'빨간 날', [], None),
    ('날짜 항목 점(칸 오른쪽 위, 3개까지, 그다음 +)', R('D97'), 'date_item_dots', None, [], None),
    ('기간 템플릿의 캘린더 표시', R('B526 B527 B528 B529 B530'), 'period_template_calendar', None, [], None),
    ('사유가 든 날 덮기', R('B573'), 'reason_cover', None, [], None),
    ('나에게 맞추기 화면(미리보기, x 삭제, 색, 하위 3개, 시험 미리보기, 포모도로 막대, 힌트)', R('D57 D58 D59 D60 D62 D63 D64 D65'), r'test/onboarding_|pomodoro_cycle_ah|motivation_', None, [], None),
    ('대시보드 일주일 기록 기준선', R('D79'), 'bf_week_widget', None, [], None),
    ("대시보드 '오늘 공부 시간' 그래프 3종", R('D78'), 'today_study_graphs_an', None, [], None),
    ('루틴 수량 시트(숫자 스크롤)', R('D102'), None, r'루틴 수량|수량 시트', [], None),
    ('시간 범위 입력(DateTimeRangeFields)', R('C67'), r'test/datetime_unify_t', None, ['DateTimeRangeFields'], None),
    ('습관 권유 알약 삭제', R('D77'), None, r'습관 권유', [], None),
    ('D-day(양방향)', R('D99 B536'), None, r'D-day|D-n|D\+', [], None),
    ('빈 상태(데이터가 없어도 깨지지 않음)', R('C60'), None, r'빈 상태|빈 데이터|빈 화면', [], lambda t: 'layout_overflow' in t['f'] and bool(t['names']) and t['names'][0].startswith('빈 상태')),
]
SCEN = sorted({re.sub(r'^빈 상태 ', '', re.sub(r' (w=\d+|크기 \d+x\d+|가로 \d+x\d+) s=1\.\d$', '', n)) for t in tests if 'layout_overflow' in t['f'] for n in t['names'] if ' s=' in n})
CAND = [t for t in tests if not t['pure'] and t['cls'] != 'expect 없음']


def make_sel(fp, npat, kws, extra):
    def sel(t):
        lo = 'layout_overflow' in t['f']
        if fp and re.search(fp, t['of']):
            return True
        if lo:
            return bool(extra and extra(t))
        if npat and N(t, npat):
            return True
        if kws and has(t, *kws):
            return True
        return bool(extra and extra(t))
    return sel


COMPS = [(a, b, make_sel(c, d, e, g), d) for a, b, c, d, e, g in COMPS]

O = []
rcnt = collections.Counter(t['cls'] for t in rend)
O += [
    '# 그리기 테스트',
    '',
    '2026-12-13에 지금 있는 테스트를 읽어 만든 문서다(`spec/tests/queue_1213.md`). 테스트와 앱 코드는 고치지 않았다.',
    '유지·고침·삭제는 여기서 정하지 않았다. 모두 **사용자 판단 필요**다.',
    '',
    '## 읽는 법',
    '',
    f'- 사용자가 말한 디자인 구성 요소별로, 그 구성 요소를 다루는 테스트를 묶었다. 분류가 "로직"인 테스트도 그 구성 요소를 다루면 넣었다(분류 칸에 표시). 분류 규칙은 `logic_tests.md` "읽는 법"과 같다. 분류가 "그리기"인 선언은 {rcnt["그리기"]}개, "둘 다"는 {rcnt["둘 다"]}개다.',
    '- 구성 요소 목록은 `CLAUDE.md` "지켜야 할 것"과 `spec/decisions.md`에서 뽑았다. 사용자가 한 말은 맨 아래 "근거로 든 줄"에 줄 그대로 옮겼다.',
    '- 테스트를 구성 요소에 넣는 일은 파일 이름·테스트 이름·본문에 나오는 위젯 이름으로 했다. 한 테스트가 여러 구성 요소에 들어갈 수 있다. 잘못 들어간 줄은 알려 달라.',
    '- **뜻**: 테스트 이름을 그대로 적었다. 이름이 곧 그 테스트가 확인하는 내용이다.',
    '- 파일은 2026-12-13에 나눴다(`split_map_1213.md`). `test/render/<구성 요소>/`에는 "그리기"만(스크린샷용 "expect 없음" 2개 제외), `test/logic/<기능>/`에는 "로직"·"둘 다"만 있다(`queue_1213d.md` 1번에서 판정에 맞춰 옮김). "둘 다"는 쪼개지 않았다(쪼갤지 사용자 판단 필요).',
    '- **범위**: 테스트 이름과 본문에 적힌 창 크기·글자 배율이다. 파일 어디에도 크기가 없으면 테스트 기본값 390×844, 배율 1.0이다. 이름·본문에는 없고 파일의 보조 함수가 크기를 정하는 테스트는 "이름·본문에 크기 없음"으로 적고 아래 표의 칸에는 세지 않았다. "빈"은 데이터 없이 띄운다는 뜻이다.',
    '- **빠진 칸**: 폭 320·600·840·1280 × 배율 1.0·1.3 × 데이터 있음·없음 가운데 그 구성 요소의 테스트가 하나도 돌지 않은 칸이다. `CLAUDE.md:25`가 네 폭을, `CLAUDE.md:23`이 배율 1.3을, `CLAUDE.md:60`이 빈 상태를 말한다.',
    f'- **실행**: `flutter test` 결과(2026-12-13).',
    '',
]


def rng(t):
    parts = []
    if t['whs']:
        parts.append(', '.join(f'{w}×{h}' for w, h in t['whs']))
    extra = [w for w in t['ws'] if w not in [a for a, _ in t['whs']]]
    if extra:
        parts.append('폭 ' + ', '.join(str(w) for w in extra))
    if not t['ws']:
        if t['bsizes']:
            parts.append(', '.join(f'{w}×{h}' for w, h in t['bsizes']))
        elif t['fsizes']:
            parts.append('이름·본문에 크기 없음(파일에 적힌 크기: ' + ', '.join(f'{w}×{h}' for w, h in t['fsizes'][:6]) + ')')
        else:
            parts.append('기본 390×844')
    parts.append('배율 ' + ', '.join(t['scs']))
    if t['empty']:
        parts.append('빈')
    return ' / '.join(parts)


STD = [320, 600, 840, 1280]


def cells(ts):
    """(폭, 배율, 데이터) 칸 가운데 돈 것."""
    got = set()
    for t in ts:
        if 'layout_overflow' in t['f']:
            for n in t['names']:
                m = re.search(r'w=(\d+) s=(1\.\d)', n)
                if m:
                    got.add((int(m.group(1)), m.group(2), '없음' if n.startswith('빈 상태') else '있음'))
            continue
        if not t['ws'] and not t['bsizes'] and t['fsizes']:
            continue
        dflt = sorted({w for w, _ in t['bsizes']}) or [390]
        ws = t['ws'] or dflt
        # 이름마다 폭·배율이 함께 적힌 경우는 이름 단위로 센다
        pairs = set()
        for n in t['names']:
            w, _ = widths_of([n])
            s = scales_of([n], t['t'])
            for a in (w or dflt):
                for b in s:
                    pairs.add((a, b))
        if not pairs:
            pairs = {(a, b) for a in ws for b in t['scs']}
        dn = '없음' if t['empty'] and not re.search(r'예시 데이터', ' '.join(t['names'])) else '있음'
        for a, b in pairs:
            got.add((a, b, dn))
            if re.search(r'빈 데이터', ' '.join(t['names'])):
                got.add((a, b, '없음'))
    return got


def matrix(ts):
    got = cells(ts)
    out = ['| 폭 | 1.0 · 데이터 있음 | 1.3 · 데이터 있음 | 1.0 · 데이터 없음 | 1.3 · 데이터 없음 |', '|---|---|---|---|---|']
    miss = 0
    for w in STD:
        row = [str(w)]
        for d in ('있음', '없음'):
            for s in ('1.0', '1.3'):
                ok = (w, s, d) in got
                miss += 0 if ok else 1
                row.append('돎' if ok else '**빠짐**')
        out.append('| ' + ' | '.join(row) + ' |')
    others = sorted({w for w, _, _ in got if w not in STD})
    return out, miss, others


assigned = set()
comp_rows = []
sections = []
for title, rr, sel, npat in COMPS:
    ts = [t for t in CAND if sel(t)]
    scen = [x for x in SCEN if npat and re.search(npat, x)]
    for t in ts:
        assigned.add((t['f'], t['line']))
    sec = [f'## {title}', '', f'- 사용자가 한 말(근거): {refs(rr)}']
    if not ts:
        sec += ['- **테스트 없음**' + ((' (overflow 검사가 띄우는 관련 화면: ' + ', '.join(esc(x) for x in scen) + ')') if scen else ''), '']
        comp_rows.append((title, 0, 0, '—'))
        sections.append(sec)
        continue
    mx, miss, others = matrix(ts)
    ninst = sum(t['ninst'] for t in ts)
    sec += [f'- 테스트 {len(ts)}개(실행 {ninst}번)', '', '확인 범위:' + (' (이 구성 요소는 "데이터 없음" 두 칸만 해당한다)' if title.startswith('빈 상태') else ''), ''] + mx
    if others:
        sec += ['', f'그 밖에 돈 폭: {", ".join(str(o) for o in others)}']
    if any('layout_overflow' in t['f'] for t in ts):
        sec += ['', '`layout_overflow_test.dart`가 화면마다 도는 범위는 아래 "overflow 검사가 도는 화면"에 따로 적었다.']
    elif scen:
        sec += ['', 'overflow 검사(`layout_overflow_test.dart`)가 띄우는 화면 가운데 이름이 이 구성 요소와 맞는 것: ' + ', '.join(esc(x) for x in scen) + '. 이 화면들은 레이아웃 오류와 두 줄 글자만 본다. 범위는 아래 "overflow 검사가 도는 화면" 참고.']
    sec += ['', '| 테스트 | 뜻(테스트 이름) | 분류 | 범위 | 실행 |', '|---|---|---|---|---|']
    for t in ts:
        nm = esc(t['name'])
        if t['ninst'] > 1 and 'layout_overflow' in t['f']:
            n0 = t['names'][0]
            kind = 'empty' if n0.startswith('빈 상태') else 'sheet' if ' 크기 ' in n0 else 'land' if ' 가로 ' in n0 else 'extra' if t['ninst'] <= 6 else 'main'
            nm = dict(empty='빈 상태: 화면마다 레이아웃 오류·허용 구역 밖 두 줄 글자가 없다', main='예시 데이터: 화면마다 레이아웃 오류·허용 구역 밖 두 줄 글자가 없다', extra='설정 화면 좁은 폭 360·375·395', sheet='시트·입력 화면: 가로 폰과 좁은 폰 크기', land='가로로 눕힌 폰')[kind]
            r = dict(empty='폭 320, 600, 840, 1280 / 배율 1.0, 1.3 / 빈', main='폭 320, 600, 840, 1280 / 배율 1.0, 1.3', extra='폭 360, 375, 395 / 배율 1.0, 1.3', sheet='780×360, 844×390, 320×640 / 배율 1.0, 1.3', land='844×390, 780×360, 740×360 / 배율 1.0, 1.3')[kind]
        else:
            r = rng(t)
        if t['helper_note']:
            nm += f' ({t["helper_note"]})'
        if bool(t['note']):
            nm += ' **(logic_tests.md "따로 확인할 것" 참고)**'
        sec.append(f'| `{(t["f"][5:] if t["f"].startswith("test/") else t["f"])}:{t["line"]}` | {nm} | {t["cls"]} | {r} | {t["run"]} |')
    sec.append('')
    comp_rows.append((title, len(ts), ninst, f'{miss}/16'))
    sections.append(sec)

rest = [t for t in rend if (t['f'], t['line']) not in assigned]

O += ['## 요약', '', '| 구성 요소 | 테스트 수 | 실행 횟수 | 빠진 칸 |', '|---|---|---|---|']
for title, n, ni, miss in comp_rows:
    O.append(f'| {title} | {"**테스트 없음**" if n == 0 else n} | {ni if n else "—"} | {miss} |')
O.append(f'| 어느 구성 요소에도 묶지 못한 것 | {len(rest)} | {sum(t["ninst"] for t in rest)} | — |')
O.append('')

none = [c[0] for c in comp_rows if c[1] == 0]
O += ['### 테스트가 없는 구성 요소', '']
O += [f'- {x}' for x in none] if none else ['위 구성 요소 가운데 테스트가 하나도 없는 것은 없다. 다만 테스트가 있어도 "빠진 칸"이 16/16인 구성 요소는 네 폭 가운데 어느 것에서도 돌지 않는다(다른 크기 하나에서만 돈다).']
O.append('')
for sec in sections:
    O += sec

# overflow 화면별 범위
ov = collections.defaultdict(lambda: collections.defaultdict(set))
for t in tests:
    if 'layout_overflow' not in t['f']:
        continue
    for n in t['names']:
        m = re.match(r'(빈 상태 )?(.+?) (w=(\d+)|크기 (\d+x\d+)|가로 (\d+x\d+)) s=(1\.\d)$', n)
        if not m:
            continue
        sc = m.group(2)
        kind = '빈' if m.group(1) else '예시'
        size = m.group(4) or m.group(5) or m.group(6)
        ov[sc][kind].add((size, m.group(7)))
O += ['## overflow 검사가 도는 화면', '',
      '`layout_overflow_test.dart`가 띄우는 화면 하나하나와 그 화면이 돈 범위다. 모든 줄은 배율 1.0과 1.3 둘 다 돈다.',
      '"빈 상태"가 **없음**인 화면은 데이터가 없을 때의 모습을 이 검사가 보지 않는다.', '',
      '| 화면 | 예시 데이터에서 돈 폭·크기 | 빈 상태에서 돈 폭 |', '|---|---|---|']


def sizes_txt(s):
    ws = sorted({a for a, _ in s if 'x' not in a}, key=int)
    xs = sorted({a for a, _ in s if 'x' in a})
    both = all(((a, '1.0') in s and (a, '1.3') in s) for a, _ in s)
    return ', '.join(ws + xs) + ('' if both else ' (배율 한쪽만)')


n_noempty = 0
for sc, kinds in ov.items():
    e = sizes_txt(kinds['빈']) if kinds.get('빈') else '**없음**'
    n_noempty += 0 if kinds.get('빈') else 1
    O.append(f'| {esc(sc)} | {sizes_txt(kinds["예시"])} | {e} |')
O += ['', f'화면 {len(ov)}개 가운데 빈 상태로 돌지 않는 화면 {n_noempty}개.', '']

O += ['## 어느 구성 요소에도 묶지 못한 그리기 테스트', '',
      '사용자가 말한 구성 요소 가운데 어디에 넣을지 이름으로 정하지 못한 것이다. 근거 칸은 `logic_tests.md`와 같은 방식으로 찾았다.', '',
      '| 테스트 | 뜻(테스트 이름) | 분류 | 근거 | 범위 | 실행 |', '|---|---|---|---|---|---|']
for t in rest:
    O.append(f'| `{(t["f"][5:] if t["f"].startswith("test/") else t["f"])}:{t["line"]}` | {esc(t["name"])} | {t["cls"]} | {reftxt(t)} | {rng(t)} | {t["run"]} |')
O += ['', '## expect가 없는 것', '']
for t in noexp:
    if 'catalog_shots' in t['f']:
        O.append(f'- `{t["f"]}:{t["line"]}` {esc(t["name"])} — 스크린샷을 찍는 용도다. `CATALOG_SHOTS=1`일 때만 돈다. ({t["run"]})')
O += ['', '## 근거로 든 줄', ''] + ref_index(set(used_refs)) + ['']
open(f'{root}/spec/tests/render_tests.md', 'w').write('\n'.join(O))

# ───────────────────────── 보고용 숫자
print('판정이 글자 규칙과 다른 수', dict(changed))
print('선언', total_decl, '실행', total_inst, dict(cnt))
print('근거 못 찾음(전체)', sum(1 for t in tests if not t['refs']), '로직 문서 안', tot['nr'])
print('바깥쪽 없음(로직 문서)', tot['no'], '전제 없음', tot['npre'])
print('expect 없음', [(t['f'], t['line']) for t in noexp])
print('테스트 없는 구성 요소', [c[0] for c in comp_rows if c[1] == 0])
print('묶지 못한 그리기', len(rest))
for c in comp_rows:
    print('  ', c)

# 분리 작업용: 선언별 분류와 첫 구성 요소
def _first_comp(t):
    for title, rr, sel, npat in COMPS[3:] + COMPS[:3]:
        if sel(t):
            return title
    return ''
json.dump([dict(f=t['f'], line=t['line'], name=t['name'], decl=t['decl'], cls=t['cls'], comp=_first_comp(t), refs=t['refs'], ninst=t['ninst'], names=t['names']) for t in tests], open(sys.argv[5], 'w'), ensure_ascii=False) if len(sys.argv) > 5 else None
