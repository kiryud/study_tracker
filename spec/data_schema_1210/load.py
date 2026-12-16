import json,sqlite3,re,sys,datetime,os
ver=sys.argv[1] if len(sys.argv)>1 else 'v1'
d=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','data_3years_1210','app_state_3years.json')))
BASE=datetime.date(2024,12,30);KST=9*3600
D=lambda i:None if i is None else (BASE+datetime.timedelta(days=i)).isoformat()
MS=lambda day,mn:int((datetime.datetime.combine(BASE+datetime.timedelta(days=day),datetime.time())-datetime.datetime(1970,1,1)).total_seconds()-KST+mn*60)*1000
db=f'st_{ver}.db'
if os.path.exists(db):os.remove(db)
c=sqlite3.connect(db);c.executescript(open(f'schema_{ver}.sql').read())
q=lambda s,*a:c.execute(s,a)
rep={}
ids={n['id'] for n in d['nodes']}
# nodes: parents first
todo=list(d['nodes']);done=set()
while todo:
    n=todo.pop(0)
    if n.get('parentId') and n['parentId'] not in done: todo.append(n);continue
    q('INSERT INTO node(id,parent_id,name,sort,color,start_day,end_day) VALUES(?,?,?,?,?,?,?)',n['id'],n.get('parentId'),n['name'],n.get('order',0),n.get('colorHex'),D(n.get('startDay')),D(n.get('endDay')));done.add(n['id'])
for l in d['lanes']:
    assert l['id'] in ids
    q('UPDATE node SET short_name=?,color=COALESCE(color,?) WHERE id=?',l['shortLabel'],l.get('colorHex'),l['id'])
for l in d['nodeLinks']: q('INSERT INTO node_link(a_id,b_id,kind) VALUES(?,?,?)',l['a'],l['b'],{'rel':'related','same':'same'}[l['kind']])
for p in d['periodPriorities']:
    q('INSERT INTO priority_period VALUES(?,?,?,?)',p['id'],p['name'],D(p['startDay']),D(p['endDay']))
    for k,a in enumerate(p['areaOrder']): q('INSERT INTO priority_item VALUES(?,?,?)',p['id'],a,k)
    for par,ls in p['innerLaneOrder'].items():
        for k,a in enumerate(ls): q('INSERT OR IGNORE INTO priority_item VALUES(?,?,?)',p['id'],a,k)
for k,(i,n,s) in enumerate([('concept','개념',1),('practice','문제풀이',1),('review','복습',1),('exam','시험',0)]): q('INSERT INTO activity VALUES(?,?,?,?)',i,n,s,k)
# templates
unres=0;tot=0
for t in d['templates']:
    q('INSERT INTO period_template(id,name,color,start_day,end_day,note) VALUES(?,?,?,?,?,?)',t['id'],t['name'],t.get('colorHex'),D(t['startDay']),D(t['endDay']),t.get('note'))
    for wd,txt in enumerate(t['days']):
        for part in [x.strip() for x in txt.split('·') if x.strip()]:
            tot+=1;m=re.match(r'(.+?)\s+(\d{1,2})[–-](\d{1,2})$',part);lab=part;s=e=None
            if m: lab=m.group(1);s=int(m.group(2))*60;e=int(m.group(3))*60
            cand=[r[0] for r in q('SELECT id FROM node WHERE name=? AND (start_day IS NULL OR 1)',lab)]
            nid=cand[0] if len(cand)==1 else None
            if nid is None:unres+=1
            q('INSERT INTO template_slot(template_id,weekday,start_min,end_min,node_id,label) VALUES(?,?,?,?,?,?)',t['id'],wd,s,e,nid,lab)
rep['template_slot']=(tot,unres)
KIND={'해야 하는 것':'amount','일정식':'event','시간식':'time'}
for b in d['bars']:
    q('INSERT INTO plan(id,node_id,title,kind,start_day,end_day,total,unit,progress_by,review_on_done) VALUES(?,?,?,?,?,?,?,?,?,?)',b['id'],b['laneId'],b['title'],KIND[b['kind']],D(b['startDay']),D(b['endDay']),b.get('total') or None,b.get('unit') or None,(None if not b.get('total') else 'count' if b.get('unit')=='회' else 'amount'),int(bool(b.get('connectReviewCycle'))))
for s in d['schedules']:
    q('INSERT INTO plan(id,node_id,title,kind,start_at,end_at) VALUES(?,?,?,?,?,?)','sc_'+s['id'],s['laneId'],s['title'],'event',MS(s['day'],s['startMin']),MS(s['day'],s['endMin']))
bars={b['id']:b for b in d['bars']}
amt=0;noparse=0;meas=0
mock={n['id'] for n in d['nodes'] if n['name']=='모의고사'}
for r in d['plannerRecords']:
    act='exam' if r['laneId'] in mock else None
    if r['isUntimedDid']: q('INSERT INTO record(id,node_id,plan_id,activity_id,day,source,title) VALUES(?,?,?,?,?,?,?)',r['id'],r['laneId'],r.get('barId'),act,D(r['day']),'manual',r['title'])
    else:
        e=r['endMin']+(1440 if r['endMin']<r['startMin'] else 0)
        q('INSERT INTO record(id,node_id,plan_id,activity_id,start_at,end_at,source,title) VALUES(?,?,?,?,?,?,?,?)',r['id'],r['laneId'],r.get('barId'),act,MS(r['day'],r['startMin']),MS(r['day'],e),'manual',r['title'])
    a=r.get('amountText')
    if a:
        m=re.match(r'^([\d.]+)\s*(.*)$',a)
        if not m: noparse+=1;continue
        v=float(m.group(1));u=m.group(2)
        b=bars.get(r.get('barId'))
        if u in('kg','점'): q('INSERT INTO measure_entry(node_id,record_id,day,value,unit) VALUES(?,?,?,?,?)',r['laneId'],r['id'],D(r['day']),v,u);meas+=1
        else:
            same=b is not None and (b.get('unit')==u or u in (b.get('unit') or ''))
            q('INSERT INTO amount_entry(record_id,plan_id,node_id,day,value,unit) VALUES(?,?,?,?,?,?)',r['id'],r.get('barId') if same else None,r['laneId'],D(r['day']),v,(b.get('unit') if same else u));amt+=1;rep['amount_unlinked']=rep.get('amount_unlinked',0)+(0 if same else 1)
rep['amount']=(amt,meas,noparse)
for t in d['trackerLogs']:
    dup=q('SELECT id FROM record WHERE node_id IS ? AND start_at=? AND end_at=?',t.get('nodeId'),t['startMs'],t['endMs']).fetchone()
    if dup:
        q("UPDATE record SET source='timer' WHERE id=?",dup[0]);rep['dedup']=rep.get('dedup',0)+1;continue
    q('INSERT INTO record(id,node_id,plan_id,activity_id,start_at,end_at,source,title) VALUES(?,?,?,?,?,?,?,?)','tl_'+t['id'],t.get('nodeId'),t.get('barId'),'exam' if t.get('isExam') else None,t['startMs'],t['endMs'],'timer',t.get('title'))
for x in d['examTemplates']:
    root=[r[0] for r in q('SELECT id FROM node WHERE name=? AND parent_id IS NULL',x['area'])]
    q('INSERT INTO exam_template VALUES(?,?,?)',x['id'],x['name'],root[0] if root else None)
    for k,it in enumerate(x['items']):
        br=it.get('breakMinutes') is not None
        q('INSERT INTO exam_template_item(template_id,sort,node_id,minutes,is_break,label) VALUES(?,?,?,?,?,?)',x['id'],k,it.get('laneId'),it['breakMinutes'] if br else it['minutes'],int(br),it.get('breakLabel') if br else None)
for ck in d['checks']:
    if ck['status'] not in('pending','need'): pass
for r in d['reasons']: q('INSERT INTO reason(id,start_day,end_day,text) VALUES(?,?,?,?)',r['id'],D(r['startDay']),D(r['endDay']),r['text'])
WK={'매일':'1111111','평일':'1111100','주말':'0000011'}
for r in d['routines']:
    q('INSERT INTO routine(id,title,qty_unit,qty_goal) VALUES(?,?,?,?)',r['id'],r['title'],r.get('qtyUnit'),r.get('qtyGoal'))
    for k,ch in enumerate(WK.get(r['dayRule'],'1111111')):
        if ch=='1': q('INSERT INTO routine_weekday VALUES(?,?)',r['id'],k)
    for dd in r['doneDays']: q('INSERT INTO routine_log(routine_id,day) VALUES(?,?)',r['id'],D(dd))
for v in d['reviews']:
    q('INSERT INTO review(id,title,node_id) VALUES(?,?,?)',v['id'],v['title'],v.get('laneId'))
    if v.get('dueDay') is not None: q('INSERT INTO review_step(review_id,stage,due_day) VALUES(?,?,?)',v['id'],v['stage'],D(v['dueDay']))
    else: q('UPDATE review SET closed_at=0 WHERE id=?',v['id']);rep['review_no_due']=rep.get('review_no_due',0)+1
for t in d['todos']:
    q('INSERT INTO plan(id,title,kind,done) VALUES(?,?,?,?)','td_'+t['id'],t['title'],'todo',int(t['done']))
[q('INSERT INTO review_interval VALUES(NULL,?,?)',k+1,dd) for k,dd in enumerate([1,3,7])];q("INSERT INTO day_start_history VALUES('2000-01-01',240)");q("INSERT INTO setting VALUES('week_start','mon')")
# carry-over: old done value with no supporting entries -> one adjust entry on the plan's end (or today)
for b in d['bars']:
    if b.get('total') and b.get('unit')!='회':
        have=q('SELECT COALESCE(sum(value),0) FROM amount_entry WHERE plan_id=?',b['id']).fetchone()[0]
        if (b.get('done') or 0)>have: q("INSERT INTO amount_entry(plan_id,node_id,day,value,unit,source) VALUES(?,?,?,?,?,'migrated')",b['id'],b['laneId'],D(min(b['endDay'],710)),b['done']-have,b['unit']);rep['carry']=rep.get('carry',0)+1
# simulate one exam sitting from template x1 (per-subject records on the subject node, activity=exam)
q("INSERT INTO exam_sitting VALUES('sit1','x1',?,?)",MS(700,520),MS(700,1000));t0=MS(700,520)
for iid,nid,mins,br in q("SELECT id,node_id,minutes,is_break FROM exam_template_item WHERE template_id='x1' ORDER BY sort").fetchall():
    if not br: q("INSERT INTO record(id,node_id,activity_id,start_at,end_at,source,title,sitting_id,sitting_item_id) VALUES(?,?,?,?,?,?,?,?,?)",'ex_'+str(iid),nid,'exam',t0,t0+mins*60000,'exam','수능 (전 과목)','sit1',iid)
    t0+=mins*60000
c.commit()
print(rep);print({t:c.execute(f'SELECT count(*) FROM {t}').fetchone()[0] for (t,) in c.execute("SELECT name FROM sqlite_master WHERE type='table'")})
print('fk',c.execute('PRAGMA foreign_key_check').fetchall()[:3])
