# 테스트를 나눈 뒤 새 파일에 남은, 쓰이지 않는 import·보조 함수·상수를 지운다.
# flutter analyze 결과(unused_import, unnecessary_import, unused_element, unused_local_variable)를 읽어 그 선언만 지운다.
#   python3 prune.py <app dir> <analyze 출력 파일>
# 지운 것이 없을 때까지 analyze → prune 을 되풀이한다. 테스트 본문은 건드리지 않는다.
import re, sys, collections

app, out = sys.argv[1:3]
hits = collections.defaultdict(list)
for l in open(out):
    m = re.search(r'• (test/\S+?):(\d+):(\d+) • (unused_import|unnecessary_import|unused_element|unused_local_variable)\s*$', l)
    if m:
        hits[m.group(1)].append((int(m.group(2)), m.group(4)))


def skip_str(s, i):
    """s[i]가 따옴표면 문자열 끝 다음 위치."""
    q = s[i:i + 3] if s.startswith(("'''", '"""'), i) else s[i]
    i += len(q)
    while i < len(s):
        if s[i] == '\\':
            i += 2
            continue
        if s.startswith(q, i):
            return i + len(q)
        i += 1
    return i


def decl_end(s, i):
    """i(선언 줄 시작)에서 최상위 선언이 끝나는 위치(줄 끝 포함)."""
    depth, seen_eq, n = 0, False, len(s)
    while i < n:
        c = s[i]
        if c in '\'"':
            i = skip_str(s, i)
            continue
        if s.startswith('//', i):
            i = s.find('\n', i)
            continue
        if s.startswith('=>', i) and depth == 0:
            seen_eq = True
            i += 2
            continue
        if c == '=' and depth == 0:
            seen_eq = True
        elif c in '([{':
            depth += 1
        elif c in ')]}':
            depth -= 1
            if c == '}' and depth == 0 and not seen_eq:
                i += 1
                break
        elif c == ';' and depth == 0:
            i += 1
            break
        i += 1
    while i < n and s[i] in ' \t':
        i += 1
    if i < n and s[i] == '\n':
        i += 1
    return i


removed = 0
for path, items in hits.items():
    p = f'{app}/{path}'
    s = open(p).read()
    starts = [0] + [m.end() for m in re.finditer('\n', s)]
    cuts = []
    for ln, code in set(items):
        a = starts[ln - 1]
        line = s[a:starts[ln] if ln < len(starts) else len(s)]
        nested = line[:1] in ' \t'  # 그룹·클래스 안의 보조 선언(값만 만드는 것)도 같은 방법으로 지운다
        # 선언이 윗줄에서 시작하는 경우(반환형만 따로 있는 줄)
        while a > 0 and not nested:
            prev = s[starts[starts.index(a) - 1]:a]
            if prev.strip() and not prev.rstrip().endswith((';', '}', '{')) and not prev.lstrip().startswith(('//', '@')) and prev[:1] not in ' \t':
                a = starts[starts.index(a) - 1]
            else:
                break
        b = decl_end(s, a)
        # 바로 위 주석·어노테이션
        while a > 0:
            pa = starts[starts.index(a) - 1]
            if s[pa:a].lstrip().startswith(('//', '@')):
                a = pa
            else:
                break
        cuts.append((a, b))
    cuts.sort()
    merged = []
    for a, b in cuts:
        if merged and a < merged[-1][1]:
            merged[-1] = (merged[-1][0], max(b, merged[-1][1]))
        else:
            merged.append((a, b))
    for a, b in reversed(merged):
        s = s[:a] + s[b:]
        removed += 1
    open(p, 'w').write(re.sub(r'\n{3,}', '\n\n', s))
print('지운 선언', removed)
