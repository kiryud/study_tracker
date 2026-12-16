import sqlite3,sys
c=sqlite3.connect(f'st_{sys.argv[1]}.db')
def show(t,s,n=6):
    r=c.execute(s).fetchall();print('#',t,'| rows',len(r));[print('  ',x) for x in r[:n]]
SUB="WITH RECURSIVE sub(root,id) AS (SELECT id,id FROM node UNION ALL SELECT s.root,n.id FROM node n JOIN sub s ON n.parent_id=s.id)"
show('S1 과목별 공부/시험 시간(26학년도 수능 아래, 시간)',SUB+""" SELECT n.name, round(sum(CASE WHEN COALESCE(a.counts_as_study,1)=1 THEN r.end_at-r.start_at END)/3.6e6,1) study, round(sum(CASE WHEN a.counts_as_study=0 THEN r.end_at-r.start_at END)/3.6e6,1) exam
 FROM node n JOIN sub s ON s.root=n.id JOIN record r ON r.node_id=s.id LEFT JOIN activity a ON a.id=r.activity_id WHERE n.parent_id='s26' AND r.start_at IS NOT NULL GROUP BY n.id ORDER BY n.sort""",8)
show('S2 하루 24시간 분배 2025-03-10 (영역별, 시간)',SUB+""" SELECT n.name, round(sum(r.end_at-r.start_at)/3.6e6,2) FROM node n JOIN sub s ON s.root=n.id JOIN record r ON r.node_id=s.id
 WHERE n.parent_id IS NULL AND date(r.start_at/1000+32400,'unixepoch')='2025-03-10' GROUP BY n.id""")
show('S3 계획 진도의 날짜별 변화 (b1)',"SELECT day, value, sum(value) OVER (ORDER BY day,id) cum, (SELECT total FROM plan WHERE id='b1') FROM amount_entry WHERE plan_id='b1' ORDER BY day LIMIT 4")
show('S3b 옛 done 값과 기록 합의 차이(계획 수)',"SELECT count(*) FROM plan p WHERE kind='amount' AND total IS NOT NULL AND (SELECT COALESCE(sum(value),0) FROM amount_entry e WHERE e.plan_id=p.id) > total")
show('S4 확인 필요(계산): 끝난 지 지났고 판단 없고 다 못 채운 분량 계획',"""SELECT p.id,p.title,p.end_day,p.total,(SELECT COALESCE(sum(value),0) FROM amount_entry e WHERE e.plan_id=p.id) done FROM plan p
 WHERE p.kind='amount' AND p.end_day<'2026-12-10' AND NOT EXISTS(SELECT 1 FROM judgement j WHERE j.plan_id=p.id) AND (SELECT COALESCE(sum(value),0) FROM amount_entry e WHERE e.plan_id=p.id)<p.total ORDER BY p.end_day DESC""",4)
show('S5 연결로 묶은 합(국어: 학년도 사이 연관)',"""WITH g(a,b) AS (SELECT a_id,b_id FROM node_link UNION SELECT b_id,a_id FROM node_link) SELECT n.name, n.id, round((SELECT sum(end_at-start_at) FROM record WHERE node_id=n.id)/3.6e6) own,
 round((SELECT sum(end_at-start_at) FROM record WHERE node_id IN (SELECT b FROM g WHERE a=n.id) OR node_id=n.id)/3.6e6) with_linked FROM node n WHERE n.id='s27_kor'""")
show('S6 우선순위와 실제 노력(2026년 기간)',SUB+""" SELECT pi.rank+1, n.name, round(sum(r.end_at-r.start_at)/3.6e6) h FROM priority_item pi JOIN priority_period pp ON pp.id=pi.period_id JOIN node n ON n.id=pi.node_id JOIN sub s ON s.root=n.id
 LEFT JOIN record r ON r.node_id=s.id AND date(r.start_at/1000+32400,'unixepoch') BETWEEN pp.start_day AND pp.end_day WHERE pp.id='p26' GROUP BY n.id ORDER BY pi.rank""")
show('S7 템플릿 칸: 시각이 있는 칸 / 전체',"SELECT sum(start_min IS NOT NULL), count(*), sum(node_id IS NOT NULL) FROM template_slot")
show('S8 루틴 날짜별(영단어 최근)',"SELECT day,qty FROM routine_log WHERE routine_id='r14' ORDER BY day DESC LIMIT 3")
show('S9 상태 값 추이(체중)',"SELECT day,value,unit FROM measure_entry ORDER BY day DESC LIMIT 3")
show('S10 위젯 껍데기: 고른 영역(대학)의 바로 아래 노드별 이번 주 시간',SUB+""" SELECT n.name, round(sum(r.end_at-r.start_at)/3.6e6,1) FROM node n JOIN sub s ON s.root=n.id JOIN record r ON r.node_id=s.id
 WHERE n.parent_id='A:대학' AND date(r.start_at/1000+32400,'unixepoch') BETWEEN '2026-12-07' AND '2026-12-13' GROUP BY n.id""")
show('S11 시험 템플릿 과목 줄이 노드를 가리킴',"SELECT t.name, i.sort, n.name, i.minutes, i.is_break FROM exam_template_item i JOIN exam_template t ON t.id=i.template_id LEFT JOIN node n ON n.id=i.node_id WHERE t.id='x1' LIMIT 4")
show('S12 글자로 구조를 담은 칸이 남았나(›, {, [ 가 든 값)',"SELECT 'record.title',count(*) FROM record WHERE title LIKE '%›%' OR title LIKE '{%' UNION ALL SELECT 'template_slot.label',count(*) FROM template_slot WHERE label LIKE '%·%'")
show('S13 겹치는 기록(같은 시각에 두 기록)',"SELECT count(*) FROM record a JOIN record b ON a.id<b.id AND a.start_at<b.end_at AND b.start_at<a.end_at WHERE a.start_at>1796000000000")
show('S14 자정을 넘는 기록(수면)이 날짜 계산에서 어느 날로 가나',"SELECT date(start_at/1000+32400,'unixepoch'), date(end_at/1000+32400,'unixepoch'), round((end_at-start_at)/3.6e6,1) FROM record WHERE node_id='h_sleep' LIMIT 2")
