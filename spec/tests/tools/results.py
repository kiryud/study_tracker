# flutter test --machine 출력에서 선언(파일:줄)마다 돈 이름과 결과를 모은다.
#   python3 results.py <vm.jsonl> <app dir(절대 경로)> <out json>
import json, sys, collections

src, app, out = sys.argv[1:4]
root = app.rstrip('/') + '/'
tests, suites = {}, {}
for l in open(src):
    try:
        e = json.loads(l)
    except ValueError:
        continue
    for x in (e if isinstance(e, list) else [e]):
        if not isinstance(x, dict):
            continue
        ty = x.get('type')
        if ty == 'suite':
            suites[x['suite']['id']] = x['suite']['path']
        elif ty == 'testStart':
            tests[x['test']['id']] = x['test']
        elif ty == 'testDone':
            t = tests[x['testID']]
            t['result'], t['skipped'], t['hidden'] = x['result'], x['skipped'], x['hidden']
inst = collections.defaultdict(list)
cnt = collections.Counter()
for t in tests.values():
    if t.get('hidden'):
        continue
    ln = t.get('root_line') or t.get('line')
    p = suites[t['suiteID']].replace(root, '')
    r = 'skip' if t.get('skipped') else t.get('result', '끝나지 않음')
    inst[f'{p}:{ln}'].append((t['name'], r))
    cnt[r] += 1
json.dump(inst, open(out, 'w'), ensure_ascii=False)
print(dict(cnt), '합', sum(cnt.values()))
