# 테스트 선언마다 본문에서 동작과 expect를 나온 순서대로 뽑는다(사람이 읽고 다섯 칸을 판정하기 위한 보기).
#   python3 events.py <app dir> <out txt> <out json>
# 보조 함수(파일 안 함수·main 안 지역 함수)는 그 안에 동작·expect가 있는지 따로 뽑아, 호출 자리에 표시한다.
# 여기서 나온 값은 초안이다. 최종 판정은 judgments.json 에 사람이 읽고 적은 값이다.
import re, glob, json, sys, os

app, out_txt, out_json = sys.argv[1:4]
os.chdir(app)
files = sorted(f for f in glob.glob('test/**/*.dart', recursive=True) + glob.glob('integration_test/**/*.dart', recursive=True) if '/helpers/' not in f)


def match(s, i, o='(', c=')'):
    depth, n, q = 0, len(s), None
    while i < n:
        ch = s[i]
        if q:
            if ch == '\\':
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
            if ch in '\'"':
                q = ch
            elif s.startswith('//', i):
                j = s.find('\n', i)
                i = n if j < 0 else j
                continue
            elif ch == o:
                depth += 1
            elif ch == c:
                depth -= 1
                if depth == 0:
                    return i
        i += 1
    return n - 1


GEST = r'\b(?:t|tester)\.(?:tap|tapAt|enterText|drag|dragFrom|dragUntilVisible|timedDrag|timedDragFrom|longPress|longPressAt|fling|flingFrom|sendKeyEvent|sendKeyDownEvent|sendKeyUpEvent|startGesture|createGesture|scrollUntilVisible|pageBack|sendEventToBinding|trackpadFling)\b|\btestTextInput\.\w+|\b\w+\.(?:moveBy|moveTo|up|down|panZoomStart|panZoomUpdate|panZoomEnd)\(|\bhandlePointerEvent\('
NOTI = r'\b(?:h\d?\.n|n|notifier|h\d?\.read\([^)]*\))\.(\w+)\('
OTHER = r'AppClock\.\w+\s*=|\.(?:relaunch|advance|jumpWallClock|setDeviceTimeBy|reboot)\(|appRouter\.(?:go|push|pop)\(|handleAppLifecycleStateChanged\(|\bsetForTest\(|\.state\s*=[^=]|Navigator\.\w+\([^)]*\)\.pop\('
ACT = re.compile(f'(?P<g>{GEST})|(?P<n>{NOTI})|(?P<o>{OTHER})')
UI = re.compile(r'find\.|\b(?:t|tester)\.(?:get\w+|widget\w*|element\w*|renderObject\w*|firstWidget|any|takeException|binding)|findsOneWidget|findsNothing|findsWidgets|findsNWidgets|findsAtLeast|Finder')
ST = re.compile(r'\bh\d?\.st\b|\bst\(\)|\bst\d?\.|\bstate\b|\.read\(|prefs\.|\bdb\b')


def helpers_of(src):
    """파일 안에서 선언된 함수 이름 → 본문."""
    out = {}
    for m in re.finditer(r'^[ \t]*(?:static\s+)?(?:Future<[^=;{]*?>|void|Finder|String|int|double|bool|Rect|Size|Color|Iterable<[^>]*>|List<[^>]*>|[A-Z]\w*\??|\([^)]*\))\s+(\w+)\s*(?:<[^>]*>)?\(', src, re.M):
        name = m.group(1)
        if name in ('main', 'testWidgets', 'test', 'group', 'expect', 'setUp', 'tearDown'):
            continue
        pe = match(src, m.end() - 1)
        j = pe + 1
        while j < len(src) and src[j] in ' \t\nasync*':
            j += 1
        if j < len(src) and src[j] == '{':
            out[name] = src[j:match(src, j, '{', '}') + 1]
        elif src.startswith('=>', j):
            e = src.find(';', j)
            out[name] = src[j:e + 1]
    return out


def classify_expect(e, uiv, stv, hinfo):
    u = bool(UI.search(e)) or any(re.search(r'\b%s\b' % re.escape(x), e) for x in uiv)
    s = bool(ST.search(e)) or any(re.search(r'\b%s\b' % re.escape(x), e) for x in stv)
    for h, info in hinfo.items():
        if re.search(r'\b%s\(' % re.escape(h), e):
            u = u or info['reads_ui']
            s = s or info['reads_st']
    direct = bool(UI.search(e)) or bool(ST.search(e))
    return (('U' if u else '') + ('S' if s else '') or 'V') + ('' if direct else '?')


def events(body, hinfo):
    """본문의 동작·expect·보조 함수 호출을 나온 순서대로."""
    uiv, stv = set(), set()
    assigns = re.findall(r'\b(?:final|var|const|late)\s+(?:[\w<>?, ]+\s+)?\(?(\w+)(?:,\s*\w+)*\)?\s*=\s*([^;]{0,500});', body)
    for _ in range(3):
        for v, rhs in assigns:
            hu = any(re.search(r'\b%s\(' % re.escape(h), rhs) and i['reads_ui'] for h, i in hinfo.items())
            hs = any(re.search(r'\b%s\(' % re.escape(h), rhs) and i['reads_st'] for h, i in hinfo.items())
            if UI.search(rhs) or hu or any(re.search(r'\b%s\b' % re.escape(x), rhs) for x in uiv):
                uiv.add(v)
            if ST.search(rhs) or hs or any(re.search(r'\b%s\b' % re.escape(x), rhs) for x in stv):
                stv.add(v)
    for x in ('h', 't', 'n', 'h2'):
        uiv.discard(x)
        stv.discard(x)
    ev = []
    for m in re.finditer(r'\bexpect(?:Later)?\(', body):
        e = body[m.start():match(body, m.end() - 1) + 1]
        ev.append((m.start(), 'E', classify_expect(e, uiv, stv, hinfo), ' '.join(e.split())[:130]))
    spans = [(p, p + 1) for p, k, _, _ in ev]
    exp_ranges = [(m.start(), match(body, m.end() - 1)) for m in re.finditer(r'\bexpect(?:Later)?\(', body)]

    def in_expect(p):
        return any(a <= p <= b for a, b in exp_ranges)
    for m in ACT.finditer(body):
        if in_expect(m.start()):
            # expect 안에서 부른 상태 바꾸는 호출: 그 expect 바로 앞의 동작으로 친다
            a0 = max(a for a, b in exp_ranges if a <= m.start() <= b)
            ev.append((a0 - 0.5, 'A', '', '(expect 안) ' + ' '.join(body[a0:a0 + 100].split())))
            continue
        ls = body.rfind('\n', 0, m.start()) + 1
        le = body.find('\n', m.start())
        ev.append((m.start(), 'A', '', ' '.join(body[ls:le].split())[:110]))
    for h, info in hinfo.items():
        for m in re.finditer(r'(?<![\w.])%s\(' % re.escape(h), body):
            if in_expect(m.start()):
                continue
            flag = ('A' if info['act'] else '') + ('E' + info['exp'] if info['exp'] else '')
            if flag:
                ls = body.rfind('\n', 0, m.start()) + 1
                le = body.find('\n', m.start())
                ev.append((m.start(), 'H', flag, ' '.join(body[ls:le].split())[:110]))
    ev.sort()
    # 같은 줄에서 겹친 동작은 하나로
    out, last = [], None
    for p, k, f, txt in ev:
        if k == 'A' and last == ('A', txt):
            continue
        out.append((k, f, txt))
        last = (k, txt)
    return out


res, lines = [], []
for f in files:
    src = open(f).read()
    hb = helpers_of(src)
    hinfo = {h: dict(act=False, exp='', reads_ui=False, reads_st=False) for h in hb}
    for _ in range(3):
        for h, b in hb.items():
            inner = b[1:]
            a = bool(ACT.search(inner)) or any(hinfo[o]['act'] and re.search(r'(?<![\w.])%s\(' % re.escape(o), inner) for o in hb if o != h)
            ex = ''
            for m in re.finditer(r'\bexpect(?:Later)?\(', inner):
                ex += classify_expect(inner[m.start():match(inner, m.end() - 1) + 1], set(), set(), {})
            for o in hb:
                if o != h and hinfo[o]['exp'] and re.search(r'(?<![\w.])%s\(' % re.escape(o), inner):
                    ex += hinfo[o]['exp']
            hinfo[h] = dict(act=a, exp=''.join(sorted(set(ex))), reads_ui=bool(UI.search(inner)) and not ex, reads_st=bool(ST.search(inner)) and not ex)
    L = src.split('\n')
    offs = [0]
    for l in L:
        offs.append(offs[-1] + len(l) + 1)
    tests = []
    for i, l in enumerate(L):
        m = re.match(r'^(\s*)(testWidgets|test)\(', l)
        if not m:
            continue
        a = offs[i] + l.index('(')
        whole = src[offs[i]:match(src, a) + 1]
        nm = re.match(r"\s*(?:testWidgets|test)\(\s*((?:r?(?:'(?:[^'\\\n]|\\.)*'|\"(?:[^\"\\\n]|\\.)*\")\s*)+)", whole, re.S)
        name = ''.join(x or y for x, y in re.findall(r"r?'((?:[^'\\\n]|\\.)*)'|r?\"((?:[^\"\\\n]|\\.)*)\"", nm.group(1))) if nm else whole.split('\n')[0].strip()[:70]
        body = whole[nm.end():] if nm else whole
        ev = events(body, hinfo)
        first_act = next((k for k, e in enumerate(ev) if e[0] == 'A' or (e[0] == 'H' and 'A' in e[1])), None)
        exps = [(k, e) for k, e in enumerate(ev) if e[0] == 'E' or (e[0] == 'H' and 'E' in e[1])]
        kinds = ''.join(e[1] for _, e in exps)
        pre = first_act is not None and any(k < first_act or (k == first_act and ev[k][0] == 'H' and False) for k, _ in exps)
        tests.append(dict(line=i + 1, name=name, pre=pre, act=first_act is not None,
                          inner='S' in kinds or 'V' in kinds, outer='U' in kinds, nexp=len(exps), ev=ev))
    if tests:
        lines.append(f'## {f}')
        used = {h for h, i in hinfo.items() if i['act'] or i['exp']}
        if used:
            lines.append('  보조: ' + ', '.join(f"{h}[{'A' if hinfo[h]['act'] else ''}{'E' + hinfo[h]['exp'] if hinfo[h]['exp'] else ''}]" for h in sorted(used)))
        for t in tests:
            lines.append(f"T {t['line']} 전제={'Y' if t['pre'] else 'N'} 동작={'Y' if t['act'] else 'N'} 안={'Y' if t['inner'] else 'N'} 밖={'Y' if t['outer'] else 'N'} | {t['name'][:90]}")
            # 순서 한 줄(A=동작, E=expect, H=보조 함수) + 판정이 확실하지 않은 줄만 본문 그대로
            seq, run = [], 0
            for k, fl, txt in t['ev']:
                if k == 'A':
                    run += 1
                    continue
                if run:
                    seq.append(f'A{run}' if run > 1 else 'A')
                    run = 0
                seq.append(k + fl)
            if run:
                seq.append(f'A{run}' if run > 1 else 'A')
            lines.append('   ' + ' '.join(seq))
            fa = next((i for i, e in enumerate(t['ev']) if e[0] == 'A' or (e[0] == 'H' and 'A' in e[1])), None)
            for i, (k, fl, txt) in enumerate(t['ev']):
                unsure = (k == 'E' and '?' in fl) or (k == 'H' and 'E' in fl) or (k == 'E' and fa is not None and i < fa)
                if unsure and '/pure/' not in f:
                    lines.append(f'     {k}{fl:4} {txt[:105]}')
    res.append(dict(file=f, tests=[{k: v for k, v in t.items() if k != 'ev'} | dict(nev=len(t['ev'])) for t in tests]))
open(out_txt, 'w').write('\n'.join(lines) + '\n')
json.dump(res, open(out_json, 'w'), ensure_ascii=False, indent=1)
print(sum(len(x['tests']) for x in res), '선언', len(lines), '줄')
