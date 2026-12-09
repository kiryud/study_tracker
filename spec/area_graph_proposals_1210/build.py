# 영역·목표 그래프 시안 5개를 한 HTML로 만든다(조사용). python3 build.py
import math, html
INK='#16181D'; MUTE='#5B616E'; FAINT='#8A909C'; LINE='#DDE0E6'; PRIME='#50BCDF'; PTEXT='#249FC6'
A_EXAM='#4A5A80'; A_ADM='#AD1457'; A_FIT='#D6790F'; A_UNI='#2E7D5B'
def esc(s): return html.escape(s)

# ── 예시 데이터(시안 설명용). 상태: done 끝냄 / doing 하는 중 / open 할 수 있음 / lock 막힘
N = {
 'kc':('국어 개념','done',1.0),'kg':('국어 기출','doing',.55),
 'mc':('미적분 개념','done',1.0),'mg':('미적분 기출','doing',.4),'mn':('N제','lock',0),'mm':('실전 모의','lock',0),
 'en':('영어 듣기·독해','doing',.7),'hi':('한국사','open',0),
 'c2':('화학Ⅱ 개념','doing',.3),'c2g':('화학Ⅱ 기출','lock',0),
 'b2':('생명과학Ⅱ 개념','open',0),'b2g':('생명과학Ⅱ 기출','lock',0),
 'fin':('파이널','lock',0),
}
E = [('kc','kg'),('mc','mg'),('mg','mn'),('mn','mm'),('c2','c2g'),('b2','b2g'),
     ('kg','fin'),('mm','fin'),('en','fin'),('hi','fin'),('G','fin')]
GATE = ('G','2개 중 2개',['c2g','b2g'])   # 관문: 탐구 n개 중 k개

def node(x,y,key,w=104,h=34,color=A_EXAM,short=False):
    name,st,p = N[key]
    if short: name=name.replace('생명과학Ⅱ','생Ⅱ').replace('화학Ⅱ','화Ⅱ')
    if st=='done':
        box=f'<rect x="{x-w/2}" y="{y-h/2}" width="{w}" height="{h}" rx="{h/2}" fill="{color}"/>'
        fg='#fff'
    elif st=='doing':
        box=(f'<rect x="{x-w/2}" y="{y-h/2}" width="{w}" height="{h}" rx="{h/2}" fill="#fff" stroke="{color}" stroke-width="1.5"/>'
             f'<clipPath id="c{key}"><rect x="{x-w/2}" y="{y-h/2}" width="{w*p}" height="{h}"/></clipPath>'
             f'<rect clip-path="url(#c{key})" x="{x-w/2}" y="{y-h/2}" width="{w}" height="{h}" rx="{h/2}" fill="{color}" fill-opacity=".22"/>')
        fg=INK
    elif st=='open':
        box=f'<rect x="{x-w/2}" y="{y-h/2}" width="{w}" height="{h}" rx="{h/2}" fill="#fff" stroke="{color}" stroke-width="1.5"/>'
        fg=INK
    else:
        box=f'<rect x="{x-w/2}" y="{y-h/2}" width="{w}" height="{h}" rx="{h/2}" fill="#fff" stroke="{FAINT}" stroke-width="1.2" stroke-dasharray="5 4"/>'
        fg=FAINT
    return box+f'<text x="{x}" y="{y+4.5}" text-anchor="middle" font-size="12.5" font-weight="600" fill="{fg}">{esc(name)}</text>'

def gate(x,y,label):
    return (f'<rect x="{x-34}" y="{y-12}" width="68" height="24" rx="5" fill="#fff" stroke="{INK}" stroke-width="1.2"/>'
            f'<text x="{x}" y="{y+4}" text-anchor="middle" font-size="11.5" font-weight="700" fill="{INK}">{esc(label)}</text>')

def edge(x1,y1,x2,y2,on=True,vertical=True):
    c = A_EXAM if on else LINE
    if vertical:
        m=(y1+y2)/2; d=f'M{x1},{y1} C{x1},{m} {x2},{m} {x2},{y2}'
    else:
        m=(x1+x2)/2; d=f'M{x1},{y1} C{m},{y1} {m},{y2} {x2},{y2}'
    return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="1.4"/>'

def capsules(sel=0, items=None):
    items = items or [('수능',A_EXAM),('대학',A_UNI),('입시',A_ADM),('운동',A_FIT)]
    out=['<div class="caps">']
    for i,(n,c) in enumerate(items):
        cls='cap on' if i==sel else 'cap'
        out.append(f'<span class="{cls}"><i style="background:{c}"></i>{n}</span>')
    out.append('</div>'); return ''.join(out)

def phone(body, title='영역 관리'):
    return f'''<div class="phone"><div class="bar"><b>{title}</b><span class="q">?</span></div>{body}
<div class="nav"><span>대시보드</span><span>트래커</span><span class="on">플래너</span><span>리마인더</span><span>분석</span></div></div>'''

def on(a): return N[a][1] in ('done',)

# ── 시안 1: 세로 줄기 ──
def p1():
    X={'kc':52,'mc':150,'kg':52,'mg':150,'en':52,'mn':150,'hi':52,'mm':150}
    Y={'kc':40,'mc':40,'c2':40,'kg':110,'mg':110,'b2':110,'en':180,'mn':180,'c2g':180,'hi':250,'mm':250,'b2g':250}
    # 탐구 두 줄기를 나란히: c2→c2g, b2→b2g
    X.update({'c2':244,'c2g':244,'b2':318,'b2g':318}); Y.update({'c2':40,'c2g':145,'b2':40,'b2g':145})
    s=[]
    for a,b in [('kc','kg'),('mc','mg'),('mg','mn'),('mn','mm'),('c2','c2g'),('b2','b2g')]:
        s.append(edge(X[a],Y[a]+17,X[b],Y[b]-17,on(a)))
    gx,gy=281,235
    for a in ('c2g','b2g'): s.append(edge(X[a],Y[a]+17,gx,gy-12,False))
    fx,fy=150,345
    for a in ('kg','en','hi','mm'): s.append(edge(X[a],Y[a]+17,fx,fy-17,False))
    s.append(edge(gx,gy+12,fx,fy-17,False))
    for k in X:
        t=k in('c2','c2g','b2','b2g'); s.append(node(X[k],Y[k],k,w=(68 if t else 92),short=t))
    # 좁은 칸 이름은 줄임
    s.append(gate(gx,gy,GATE[1])); s.append(node(fx,fy,'fin',w=120))
    svg=f'<svg viewBox="0 0 356 400" width="356" height="400">{"".join(s)}</svg>'
    crumb='<div class="crumb">27학년도 <em>D-340</em></div>'
    sheet='<div class="chip1"><i style="background:%s"></i><b>미적분 기출</b><span>12 / 30회</span><span class="go">측정</span></div>'%A_EXAM
    return phone(capsules(0)+crumb+f'<div class="canvas">{svg}</div>'+sheet)

# ── 시안 2: 동심원 ──
def p2():
    cx,cy=178,205; s=[]
    for r,c in ((54,LINE),(104,LINE),(154,LINE)):
        s.append(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{c}" stroke-width="1"/>')
    def pos(r,deg): 
        a=math.radians(deg); return cx+r*math.cos(a), cy+r*math.sin(a)
    P={'kc':pos(54,205),'mc':pos(54,270),'c2':pos(54,335),'b2':pos(54,35),'en':pos(54,150),'hi':pos(54,95),
       'kg':pos(104,205),'mg':pos(104,270),'c2g':pos(104,335),'b2g':pos(104,30),
       'mn':pos(154,255),'mm':pos(154,285)}
    for a,b in [('kc','kg'),('mc','mg'),('mg','mn'),('mn','mm'),('c2','c2g'),('b2','b2g')]:
        (x1,y1),(x2,y2)=P[a],P[b]; s.append(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{A_EXAM if on(a) else LINE}" stroke-width="1.4"/>')
    for k,(x,y) in P.items():
        name,st,p=N[k]; r=11
        if st=='done': s.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{A_EXAM}"/>')
        elif st=='doing':
            s.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff" stroke="{LINE}" stroke-width="3"/>')
            ang=2*math.pi*p; ex=x+r*math.sin(ang); ey=y-r*math.cos(ang)
            s.append(f'<path d="M{x},{y-r} A{r},{r} 0 {1 if p>.5 else 0} 1 {ex},{ey}" fill="none" stroke="{A_EXAM}" stroke-width="3"/>')
        elif st=='open': s.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff" stroke="{A_EXAM}" stroke-width="1.5"/>')
        else: s.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#fff" stroke="{FAINT}" stroke-width="1.2" stroke-dasharray="4 3"/>')
        short=name.replace('생명과학Ⅱ','생Ⅱ').replace('화학Ⅱ','화Ⅱ').replace(' 듣기·독해','')
        s.append(f'<text x="{x}" y="{y+25}" text-anchor="middle" font-size="10.5" fill="{INK if st!="lock" else FAINT}">{esc(short)}</text>')
    s.append(f'<circle cx="{cx}" cy="{cy}" r="24" fill="{A_EXAM}"/><text x="{cx}" y="{cy+4}" text-anchor="middle" font-size="12" font-weight="700" fill="#fff">27학년도</text>')
    svg=f'<svg viewBox="0 0 356 410" width="356" height="410">{"".join(s)}</svg>'
    return phone(capsules(0)+'<div class="crumb">3 / 13 끝냄</div>'+f'<div class="canvas">{svg}</div>')

# ── 시안 3: 기간 띠(학기·학년도가 세로 축) ──
def p3():
    terms=[('1-1',['컴퓨터의 개념 및 실습','수학 1','물리학 1'],'done'),
           ('1-2',['컴퓨터프로그래밍','이산수학','수학 2'],'done'),
           ('2-1',['자료구조','논리설계','선형대수학'],'doing'),
           ('2-2',['컴퓨터구조','알고리즘','시스템프로그래밍'],'lock'),
           ('3-1',['운영체제','프로그래밍언어'],'lock')]
    s=[]; y=0; pos={}
    for ti,(t,cs,st) in enumerate(terms):
        h=62; s.append(f'<line x1="0" y1="{y}" x2="356" y2="{y}" stroke="{LINE}"/>')
        s.append(f'<text x="8" y="{y+35}" font-size="13" font-weight="700" fill="{INK if st!="lock" else FAINT}">{t}</text>')
        for i,cname in enumerate(cs):
            w=98; x=48+i*103; yy=y+14
            if st=='done': r=f'<rect x="{x}" y="{yy}" width="{w}" height="34" rx="6" fill="{A_UNI}"/>'; fg='#fff'
            elif st=='doing': r=f'<rect x="{x}" y="{yy}" width="{w}" height="34" rx="6" fill="#fff" stroke="{A_UNI}" stroke-width="1.5"/>'; fg=INK
            else: r=f'<rect x="{x}" y="{yy}" width="{w}" height="34" rx="6" fill="#fff" stroke="{FAINT}" stroke-dasharray="5 4"/>'; fg=FAINT
            nm=cname if len(cname)<=7 else cname[:6]+'…'
            s.append(r+f'<text x="{x+w/2}" y="{yy+21}" text-anchor="middle" font-size="11.5" font-weight="600" fill="{fg}">{esc(nm)}</text>')
            pos[cname]=(x+w/2,yy)
        y+=h
    pre=[('컴퓨터프로그래밍','자료구조'),('이산수학','자료구조'),('자료구조','알고리즘'),('논리설계','컴퓨터구조'),
         ('자료구조','시스템프로그래밍'),('컴퓨터구조','운영체제'),('시스템프로그래밍','운영체제'),('컴퓨터의 개념 및 실습','컴퓨터프로그래밍'),('수학 1','수학 2'),('자료구조','프로그래밍언어')]
    lines=[]
    for a,b in pre:
        (x1,y1),(x2,y2)=pos[a],pos[b]; lines.append(edge(x1,y1+34,x2,y2,True).replace(A_EXAM,A_UNI))
    svg=f'<svg viewBox="0 0 356 320" width="356" height="320">{"".join(lines)}{"".join(s)}</svg>'
    caps=capsules(1)
    return phone(caps+'<div class="crumb">컴퓨터공학부 전공 <em>2-1 9주차</em></div>'+f'<div class="canvas">{svg}</div>')

# ── 시안 4: 목록 + 선행 레일 ──
def p4():
    rows=[(0,'국어',None,None),(1,'국어 개념','done','kc'),(1,'국어 기출','doing','kg'),
          (0,'수학',None,None),(1,'미적분 개념','done','mc'),(1,'미적분 기출','doing','mg'),(1,'N제','lock','mn'),(1,'실전 모의','lock','mm'),
          (0,'탐구  2개 중 2개',None,None),(1,'화학Ⅱ 개념','doing','c2'),(1,'화학Ⅱ 기출','lock','c2g'),(1,'생명과학Ⅱ 개념','open','b2'),(1,'생명과학Ⅱ 기출','lock','b2g')]
    out=['<div class="list">']
    for i,(d,name,st,k) in enumerate(rows):
        if d==0: out.append(f'<div class="row head"><span class="nm">{esc(name)}</span><span class="plus">+</span></div>'); continue
        nxt = rows[i+1] if i+1<len(rows) else None
        prev = rows[i-1]
        up = prev[0]==1 and (prev[3],k) in E
        down = nxt and nxt[0]==1 and (k,nxt[3]) in E
        dot={'done':f'background:{A_EXAM};border-color:{A_EXAM}','doing':f'background:linear-gradient(90deg,{A_EXAM} 50%,#fff 50%);border-color:{A_EXAM}','open':f'border-color:{A_EXAM}','lock':f'border-color:{FAINT};border-style:dashed'}[st]
        rail=f'<span class="rail">{"<u class=up></u>" if up else ""}{"<u class=dn></u>" if down else ""}<i style="{dot}"></i></span>'
        pr=N[k][2]; meta = '끝' if st=='done' else (f'{int(pr*100)}%' if st=='doing' else '')
        out.append(f'<div class="row {"dim" if st=="lock" else ""}">{rail}<span class="nm">{esc(name)}</span><span class="meta">{meta}</span></div>')
    out.append('</div>')
    return phone(capsules(0)+'<div class="crumb">27학년도 <em>D-340</em></div>'+''.join(out))

# ── 시안 5: 지금 할 수 있는 것 ──
def p5():
    def row(k,sub=''):
        name,st,p=N[k]
        bar=f'<span class="pbar"><b style="width:{int(p*100)}%"></b></span>' if st=='doing' else ''
        return f'<div class="row2 {"dim" if st=="lock" else ""}"><span class="nm">{esc(name)}</span>{bar}<span class="meta">{sub}</span></div>'
    out=['<div class="list">']
    out.append('<div class="sec">할 수 있는 것 6</div>')
    for k in ('mg','kg','en','c2'): out.append(row(k,f'{int(N[k][2]*100)}%'))
    for k in ('b2','hi'): out.append(row(k,'시작 전'))
    out.append('<div class="sec">막힌 것 5</div>')
    for k,why in (('mn','미적분 기출 다음'),('mm','N제 다음'),('c2g','화학Ⅱ 개념 다음'),('b2g','생명과학Ⅱ 개념 다음'),('fin','5개 남음')): out.append(row(k,why))
    out.append('<div class="sec">끝낸 것 2</div>')
    out.append('</div>')
    return phone(capsules(0)+'<div class="crumb">27학년도 <em>D-340</em></div>'+''.join(out))

P=[
 ('세로 줄기','위에서 아래로 내려가는 선행 순서. 과목마다 한 줄기, 관문은 "n개 중 k개" 상자.',p1,
  ['참고 그림(Robotics Roadmap)과 뼈대 설계의 "세로 스킬 트리"에 가장 가깝다.',
   '계층을 층으로 나눠 그리는 방식은 힘으로 펼치는 방식보다 읽기 쉽다는 사용자 연구가 있다(arXiv 2201.09392).',
   '폰 세로 화면의 스크롤 방향과 선행 방향이 같다.'],
  ['한 영역에 줄기가 4개를 넘으면 가로로 넘친다(이 그림도 탐구 두 줄기는 "화Ⅱ", "생Ⅱ"로 줄여야 들어갔다). 가로 스크롤이나 줄기 접기가 필요하다.',
   '선이 줄기를 가로지르는 연결(과목 간 선행)이 많으면 엉킨다(간선이 많으면 따라가기 어렵다, Prodigy).'],
  '좌표를 저장하지 않는다. 트리 + 시퀀스 연결에서 층(선행 깊이)과 줄기(부모)를 계산해 놓는다.'),
 ('동심원','가운데가 영역(또는 학년도), 바깥 고리로 갈수록 뒤 단계.',p2,
  ['뼈대 설계가 이름으로 든 42 홀리그래프의 모양. 가운데에서 시작해 바깥으로 나간다.',
   '전체가 한 화면에 들어와 "얼마나 왔나"가 한눈에 보인다.'],
  ['이름을 원 아래에 써야 해서 폰에서는 줄여야 한다(이 그림도 "생Ⅱ", "화Ⅱ"로 줄였다). 한 줄 + 말줄임 규칙과 가장 많이 부딪친다.',
   '고리 하나에 노드가 8개쯤 넘으면 겹친다. "n개 중 k개" 관문을 놓을 자리가 마땅치 않다.',
   '42는 노드 수와 고리가 학교가 정한 고정 값이다. 사용자가 짜는 구조는 고리마다 수가 들쭉날쭉하다.'],
  '층(선행 깊이) = 고리 번호, 부모 = 각도 구간. 계산으로 놓는다.'),
 ('기간 띠','세로 축이 기간(학기·학년도). 띠 안에 그 기간의 노드, 띠 사이에 선행 선.',p3,
  ['뼈대 설계 395줄: "4년제 대학처럼 과목마다 선수 과목이 있고 학년별로 해야 하는 것이 정해진 경우 … 영역 관리의 시퀀스 설정 대상".',
   '대학이 쓰는 교과과정 분석 도구(Curricular Analytics)가 과목을 노드, 선수 관계를 화살표로 두고 학기별로 늘어놓는다. 그 도구의 "막는 수"(이 과목을 못 끝내면 못 듣는 과목 수)와 "늦추는 길이"(가장 긴 선수 사슬)를 그대로 보여 줄 수 있다.',
   '노드에 이미 있는 기간(startDay~endDay)을 쓰므로 새 데이터가 필요 없다. ∞ 보기의 기간 구간과 같은 기준이다.'],
  ['기간이 없는 노드(운동, 취미 같은 무기한 영역)는 놓을 띠가 없다. 그런 영역은 다른 시안으로 보여야 한다.',
   '한 띠에 과목이 3개를 넘으면 가로 스크롤.'],
  '띠 = 노드 기간이 같은 묶음(바로 아래 노드의 기간). 띠 안 순서는 우선순위.'),
 ('목록과 선행 레일','구조 편집의 목록 그대로, 왼쪽에 선행을 잇는 레일. 목표 그래프와 구조 편집을 한 화면으로.',p4,
  ['이름이 가로 한 줄을 다 쓴다. 한 줄 + 말줄임 규칙에 가장 잘 맞고 글자 배율 1.3에서도 버틴다.',
   '지금 구현은 목표 그래프 칸(goalNodes)과 트리 노드(nodes)가 따로라서 사용자가 만든 노드는 그래프에 나오지 않는다. 이 시안은 목록이 곧 그래프라 그 문제가 생기지 않는다.',
   '만들기(+), 순서 끌기, 상세 열기가 같은 줄에 있다. 뼈대 설계 393줄 "목표 그래프와 구조 편집 어디서든 같다"가 저절로 된다.'],
  ['같은 부모 안의 앞뒤 선행만 레일로 보인다. 부모가 다른 노드 사이 선행(예: 이산수학 → 자료구조)은 줄에 "← 이산수학" 같은 꼬리표로 적어야 한다.',
   '그래프 모양이 주는 "전체 지도" 느낌은 없다.'],
  '새 데이터 없음. 트리 순서 + 시퀀스 연결.'),
 ('지금 할 수 있는 것','그림 대신 상태로 나눈 목록: 할 수 있는 것 / 막힌 것(무엇 다음인지) / 끝낸 것.',p5,
  ['그래프를 보는 까닭이 "다음에 무엇을 할 수 있나"라면 그 답만 꺼낸다. 듀오링고가 2022년에 트리를 한 줄 길로 바꾼 것도 다음 할 것을 정해 주려는 것이었다(다만 고를 자유가 없어졌다는 반발이 컸다. 이 시안은 고를 수 있는 것을 전부 보인다).',
   '막힌 줄마다 무엇이 막는지 적혀 있어 관문("5개 남음")을 따로 그리지 않아도 된다.',
   '계획 입력·측정 대상 고르기로 바로 이어 붙이기 쉽다.'],
  ['구조를 짜는 화면은 아니다. 연결을 만드는 곳이 따로 있어야 한다(시안 1·3·4와 짝).',
   '전체 모양과 순서가 보이지 않는다.'],
  '새 데이터 없음. 시퀀스 연결과 진도에서 계산.'),
]

css=f'''
*{{box-sizing:border-box}} body{{margin:0;background:#fff;color:{INK};font-family:"Noto Sans KR","Apple SD Gothic Neo","Malgun Gothic",sans-serif;line-height:1.6}}
main{{max-width:1040px;margin:0 auto;padding:40px 24px 80px}}
h1{{font-size:30px;line-height:1.25;margin:0 0 6px;letter-spacing:-.02em}} .lead{{color:{MUTE};max-width:62ch;margin:0 0 8px}}
h2{{font-size:22px;margin:0 0 4px;letter-spacing:-.01em}} h3{{font-size:13px;color:{MUTE};margin:18px 0 4px;font-weight:700}}
section{{display:grid;grid-template-columns:392px 1fr;gap:36px;padding:36px 0;border-top:1px solid {LINE}}}
@media(max-width:860px){{section{{grid-template-columns:1fr}}}}
.note p{{margin:0 0 6px;color:{MUTE}}} .note ul{{margin:0;padding-left:18px}} .note li{{margin:0 0 6px;max-width:60ch}}
.num{{font-size:13px;font-weight:700;color:{PTEXT}}}
.phone{{width:392px;max-width:100%;border:1px solid {INK};border-radius:28px;overflow:hidden;background:#fff;display:flex;flex-direction:column;height:690px}}
.bar{{display:flex;justify-content:space-between;align-items:center;padding:16px 18px 10px;font-size:17px}} .q{{width:26px;height:26px;border:1px solid {LINE};border-radius:13px;text-align:center;font-size:13px;line-height:24px;color:{MUTE}}}
.caps{{display:flex;gap:6px;padding:0 14px 8px;overflow:hidden;white-space:nowrap}}
.cap{{display:inline-flex;align-items:center;gap:6px;height:32px;padding:0 12px;border:1px solid {LINE};border-radius:16px;font-size:13px;font-weight:600}}
.cap i{{width:9px;height:9px;border-radius:5px;display:inline-block}} .cap.on{{background:{PRIME};border-color:{PRIME};color:#fff}} .cap.on i{{outline:1.5px solid #fff}}
.crumb{{padding:2px 18px 8px;font-size:13px;font-weight:700}} .crumb em{{font-style:normal;color:{MUTE};font-weight:500;margin-left:6px}}
.canvas{{flex:1;overflow:hidden;padding:6px 18px 0}}
.chip1{{margin:0 14px 10px;border:1px solid {LINE};border-radius:12px;height:46px;display:flex;align-items:center;gap:8px;padding:0 12px;font-size:13px;white-space:nowrap}}
.chip1 i{{width:9px;height:9px;border-radius:5px}} .chip1 span{{color:{MUTE}}} .chip1 .go{{margin-left:auto;background:{PRIME};color:#fff;border-radius:14px;padding:4px 12px;font-weight:700}}
.nav{{display:flex;border-top:1px solid {LINE};padding:8px 6px 12px;margin-top:auto}} .nav span{{flex:1;text-align:center;font-size:11px;color:{MUTE};padding:8px 0;border-radius:10px}} .nav .on{{background:{PRIME};color:#fff;font-weight:700}}
.list{{flex:1;overflow:hidden;padding:0 14px}}
.row,.row2{{display:flex;align-items:center;height:40px;gap:10px;font-size:14px;white-space:nowrap}} .row .nm,.row2 .nm{{flex:1;overflow:hidden;text-overflow:ellipsis}}
.row.head{{font-weight:700;border-top:1px solid {LINE};padding-left:4px}} .row.head:first-child{{border-top:0}} .plus{{color:{PTEXT};font-size:18px;width:28px;text-align:center}}
.meta{{color:{MUTE};font-size:12px}} .dim .nm{{color:{FAINT}}}
.rail{{position:relative;width:28px;height:40px;flex:none}} .rail i{{position:absolute;left:8px;top:14px;width:12px;height:12px;border-radius:6px;border:1.5px solid;background:#fff}}
.rail u{{position:absolute;left:13px;width:0;border-left:1.5px solid {A_EXAM}}} .rail .up{{top:0;height:14px}} .rail .dn{{top:26px;height:14px}}
.sec{{font-size:12px;font-weight:700;color:{MUTE};padding:12px 4px 2px;border-top:1px solid {LINE}}} .sec:first-child{{border-top:0}}
.row2{{padding:0 4px}} .pbar{{width:64px;height:6px;border-radius:3px;border:1px solid {A_EXAM};overflow:hidden;flex:none}} .pbar b{{display:block;height:100%;background:{A_EXAM}}}
table{{border-collapse:collapse;width:100%;font-size:14px;margin-top:8px}} th,td{{border-top:1px solid {LINE};text-align:left;padding:8px 10px 8px 0;vertical-align:top}} th{{color:{MUTE};font-weight:700}}
a{{color:{PTEXT}}}
'''
secs=[]
for i,(t,sub,fn,pro,con,data) in enumerate(P,1):
    secs.append(f'''<section><div>{fn()}</div><div class="note"><div class="num">시안 {i}</div><h2>{t}</h2><p>{sub}</p>
<h3>근거</h3><ul>{"".join(f"<li>{esc(x)}</li>" for x in pro)}</ul>
<h3>안 맞는 곳</h3><ul>{"".join(f"<li>{esc(x)}</li>" for x in con)}</ul>
<h3>데이터</h3><p>{esc(data)}</p></div></section>''')
page=f'''<!doctype html><html lang="ko"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>영역과 목표 그래프 시안 5개</title><style>{css}</style><main>
<h1>영역과 목표 그래프는 어떤 모양이어야 했나</h1>
<p class="lead">조사 기록(결정 아님), 2026-12-10. 다섯 시안 모두 같은 예시(수능 27학년도: 미적분·화학Ⅱ·생명과학Ⅱ, 대학: 컴퓨터공학부 전공)를 그렸다. 근거와 비교는 같은 폴더의 README.md에 있다.</p>
{"".join(secs)}
</main></html>'''
open('proposals.html','w').write(page)
print(len(page))
