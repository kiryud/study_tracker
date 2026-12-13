# 테스트 선언마다 본문을 읽어 특징을 뽑는다. 실행: python3 extract_tests.py <app dir> <out json>
import re, glob, json, sys, os

app = sys.argv[1]
os.chdir(app)
files = sorted(
    f for f in glob.glob('test/**/*.dart', recursive=True) + glob.glob('integration_test/**/*.dart', recursive=True)
    if '/helpers/' not in f
)
DECL = re.compile(r'^(\s*)(testWidgets|test)\(')


def match_paren(s, i):
    """s[i] == '(' 에서 짝이 맞는 ')' 위치. 문자열 안은 건너뛴다(대략)."""
    depth = 0
    n = len(s)
    q = None
    while i < n:
        c = s[i]
        if q:
            if c == '\\':
                i += 2
                continue
            if s.startswith(q, i):
                i += len(q)
                q = None
                continue
        else:
            if s.startswith("'''", i) or s.startswith('"""', i):
                q = s[i:i + 3]
                i += 3
                continue
            if c in '\'"':
                q = c
            elif s.startswith('//', i):
                j = s.find('\n', i)
                i = n if j < 0 else j
                continue
            elif c == '(':
                depth += 1
            elif c == ')':
                depth -= 1
                if depth == 0:
                    return i
        i += 1
    return n - 1


def expects(body):
    out = []
    for m in re.finditer(r'\bexpect(?:Later)?\(', body):
        e = match_paren(body, m.end() - 1)
        out.append((m.start(), body[m.start():e + 1]))
    return out


UI = re.compile(r'find\.|\bt\.(get|widget|element|render|firstWidget|any|takeException)|tester\.|\.evaluate\(\)|_bg\(|Finder|findsOneWidget|findsNothing|findsWidgets|findsNWidgets|findsAtLeast')
STATE = re.compile(r'\bh\.st\b|\bst\(\)|\bst\.|\bstate\b|\.read\(|\bstAfter|\bafter\.|\bbefore\.|\bst2\b|\bs\(\)\.|\brun\b|\bdb\b|prefs')
GEOM = re.compile(r'getRect|getSize|getTopLeft|getBottomRight|getBottomLeft|getTopRight|getCenter|\.color\b|decoration|boxShadow|elevation|fontWeight|maxLines|TextOverflow|\.width\b|\.height\b|\.left\b|\.right\b|\.top\b|\.bottom\b|Rect\b|errors, isEmpty|opacity')
ACT = re.compile(r'\bt\.(tap|tapAt|enterText|drag|dragFrom|dragUntilVisible|longPress|longPressAt|fling|flingFrom|sendKeyEvent|sendKeyDownEvent|startGesture|createGesture|scrollUntilVisible|pageBack)\b|\b(?:h\.n|n|notifier)\.(\w+)\(|testTextInput|_tap\w*\(|_type\(|_key\(|_tip\(')
NOTI = re.compile(r'\b(?:h\.n|n|notifier)\.(\w+)\(')
SCREEN = [
    (r'selectMainTab\(\s*(?:MainTab)?\.(\w+)', '탭 {}'),
    (r'setPlannerSubTab\(\s*(?:PlannerSubTab)?\.(\w+)', '플래너 {}'),
    (r'setTrackerSubTab\(\s*(?:TrackerSubTab)?\.(\w+)', '트래커 {}'),
    (r'setCalendarViewMode\(\s*(?:CalendarViewMode)?\.(\w+)', '보기 {}'),
    (r'setReminderBranch\(\s*(?:ReminderBranch)?\.(\w+)', '리마인더 {}'),
    (r'AppPage\.(\w+)', '페이지 {}'),
]

out = []
for f in files:
    src = open(f).read()
    L = src.split('\n')
    head = []
    for l in L:
        if l.startswith('//'):
            head.append(l[2:].strip())
        else:
            break
    offs = [0]
    for l in L:
        offs.append(offs[-1] + len(l) + 1)
    imports = sorted(set(re.findall(r"package:study_tracker/(?:models|core/utils|feature/\w+/\w+)/(\w+)\.dart", src)))
    file_scr = []
    for pat, lab in SCREEN:
        for m in re.finditer(pat, src):
            v = lab.format(m.group(1))
            if v not in file_scr:
                file_scr.append(v)
    tests = []
    for i, l in enumerate(L):
        m = DECL.match(l)
        if not m:
            continue
        start = offs[i] + l.index('(')
        end = match_paren(src, start)
        whole = src[offs[i]:end + 1]
        nm = re.match(r"\s*(?:testWidgets|test)\(\s*((?:r?(?:'(?:[^'\\\n]|\\.)*'|\"(?:[^\"\\\n]|\\.)*\")\s*)+)", whole, re.S)
        if nm:
            parts = re.findall(r"r?'((?:[^'\\\n]|\\.)*)'|r?\"((?:[^\"\\\n]|\\.)*)\"", nm.group(1))
            name = ''.join(a or b for a, b in parts)
            body = whole[nm.end():]
        else:
            name = whole.split('\n')[0].strip()[:80] + ' (이름이 변수)'
            body = whole
        ex = expects(body)
        nui = nst = nval = ngeom = 0
        # 변수 대입을 따라간다: 화면에서 읽은 값, 상태에서 읽은 값
        uiv, stv, gev = set(), set(), set()
        assigns = re.findall(r'\b(?:final|var|const)\s+(?:[\w<>?, ]+\s+)?(\w+)\s*=\s*([^;]{0,400});', body)
        for _ in range(3):
            for v, rhs in assigns:
                if UI.search(rhs) or re.search(r'\b_\w+\(t\b', rhs) or any(re.search(r'\b%s\b' % re.escape(x), rhs) for x in uiv):
                    uiv.add(v)
                if STATE.search(rhs) or any(re.search(r'\b%s\b' % re.escape(x), rhs) for x in stv):
                    stv.add(v)
                if GEOM.search(rhs) or any(re.search(r'\b%s\b' % re.escape(x), rhs) for x in gev):
                    gev.add(v)
        uiv -= {'h', 't', 'n'}
        stv -= {'h', 't', 'n'}
        gev -= {'h', 't', 'n'}

        def mentions(e, vs):
            return any(re.search(r'\b%s\b' % re.escape(x), e) for x in vs)

        for _, e in ex:
            u = bool(UI.search(e)) or bool(re.search(r'\b_\w+\(t\b', e)) or mentions(e, uiv)
            s = bool(STATE.search(e)) or mentions(e, stv)
            if mentions(e, gev):
                ngeom += 1
                if not GEOM.search(e):
                    pass
            elif GEOM.search(e):
                ngeom += 1
            if u:
                nui += 1
            if s:
                nst += 1
            if not u and not s:
                nval += 1
        acts = [a for a in ACT.finditer(body)]
        first_act = acts[0].start() if acts else None
        first_exp = ex[0][0] if ex else None
        pre = bool(ex) and (first_act is None or first_exp < first_act) if False else (first_exp is not None and first_act is not None and first_exp < first_act)
        helpers = sorted(set(re.findall(r'\b(expect[A-Z]\w*|_expect\w*|_check\w*|_assert\w*|_run)\(', body)))
        helpers = [h for h in helpers if h not in ('expectLater',)]
        noti = []
        for m2 in NOTI.finditer(body):
            if m2.group(1) not in noti:
                noti.append(m2.group(1))
        scr = []
        for pat, lab in SCREEN:
            for m2 in re.finditer(pat, body):
                v = lab.format(m2.group(1))
                if v not in scr:
                    scr.append(v)
        ui_acts = sorted(set(a.group(1) for a in acts if a.group(1)))
        sizes = sorted(set(re.findall(r'Size\((\d+), (\d+)\)', body)))
        # 앞 주석
        k = i - 1
        prec = []
        while k >= 0 and L[k].strip().startswith('//'):
            prec.insert(0, L[k].strip()[2:].strip())
            k -= 1
        # 묶음(group) 이름: 들여쓰기가 더 얕은 가장 가까운 group
        grp = ''
        ind = len(m.group(1))
        for k in range(i - 1, -1, -1):
            g = re.match(r"^(\s*)group\(\s*'([^']*)'", L[k])
            if g and len(g.group(1)) < ind:
                grp = g.group(2)
                break
        tests.append(dict(
            line=i + 1, kind=m.group(2), name=name, group=grp, nlines=whole.count('\n') + 1,
            exp=len(ex), ui=nui, st=nst, val=nval, geom=ngeom, pre=pre,
            acts=len(acts), ui_acts=ui_acts, noti=noti[:8], screens=scr, helpers=helpers,
            skip='skip:' in whole, sizes=sizes,
            scale='textScaleFactorTestValue' in body or 'textScale' in body or 'scale' in name,
            empty=bool(re.search(r'appSeedLoaderProvider|_openEmpty|_launchEmpty|empty: true|resetAllData|AppState\.initial\(\)', body)),
            take_exc='takeException' in body,
            gest=any(a.group(0).startswith(('t.', '_', 'testTextInput')) for a in acts),
            kw=sorted(set(re.findall(r'boxShadow|elevation|maxLines|TextOverflow|AllowWrap|ChipRow|NavTabBar|NavCapsuleBar|viewPadding|SafeArea|TruncatedTextReveal|Tooltip|SnackBar|TrackerSkeleton|AppTextEditingController|DateTimeRangeFields|primary|Colors\.white', body))),
            scale13='= 1.3' in body or 'scale: 1.3' in body, prec=' '.join(prec)[:240],
        ))
    out.append(dict(file=f, head=' '.join(head)[:1500], imports=imports, screens=file_scr,
                    file_empty=bool(re.search(r'appSeedLoaderProvider|_openEmpty|_launchEmpty', src)),
                    file_sizes=sorted(set(re.findall(r'Size\((\d+), (\d+)\)', src))),
                    file_scale=bool(re.search(r'textScaleFactorTestValue', src)),
                    tests=tests))
json.dump(out, open(sys.argv[2], 'w'), ensure_ascii=False, indent=1)
n = sum(len(x['tests']) for x in out)
print(len(out), 'files', n, 'tests', sum(1 for x in out for t in x['tests'] if t['exp'] == 0), 'no direct expect')
