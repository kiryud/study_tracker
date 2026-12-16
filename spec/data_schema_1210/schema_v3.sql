-- study_tracker 데이터 스키마 초안 (SQLite). 날짜는 'YYYY-MM-DD' 글자, 일시는 epoch ms 정수.
PRAGMA foreign_keys=ON;
CREATE TABLE node(            -- 영역·노드 (부모 하나인 트리). parent_id가 비면 영역
  id TEXT PRIMARY KEY, parent_id TEXT REFERENCES node(id), name TEXT NOT NULL, short_name TEXT,
  sort INTEGER NOT NULL DEFAULT 0, color TEXT, start_day TEXT, end_day TEXT,
  focus_min INTEGER, break_min INTEGER,            -- 노드별 포모도로 시간(없으면 위에서 물려받음)
  in_header INTEGER NOT NULL DEFAULT 1,            -- ∞ 보기 머리줄에 보일지
  completed_at INTEGER, hidden_at INTEGER, expired_at INTEGER, created_at INTEGER);
CREATE TABLE node_note(id INTEGER PRIMARY KEY, node_id TEXT NOT NULL REFERENCES node(id), at INTEGER, text TEXT NOT NULL);  -- 노드에 남기는 글(explain)
CREATE TABLE node_link(       -- 노드끼리 연결: same(같은 것) / related(연관)
  id INTEGER PRIMARY KEY, a_id TEXT NOT NULL REFERENCES node(id), b_id TEXT NOT NULL REFERENCES node(id),
  kind TEXT NOT NULL CHECK(kind IN('same','related')), UNIQUE(a_id,b_id,kind));
CREATE TABLE gate(            -- 선행 조건: target을 하려면 source들 가운데 need개가 끝나야
  id INTEGER PRIMARY KEY, target_id TEXT NOT NULL REFERENCES node(id), need INTEGER NOT NULL);
CREATE TABLE gate_source(gate_id INTEGER NOT NULL REFERENCES gate(id), source_id TEXT NOT NULL REFERENCES node(id), PRIMARY KEY(gate_id,source_id));
CREATE TABLE priority_period(id TEXT PRIMARY KEY, name TEXT, start_day TEXT NOT NULL, end_day TEXT);
CREATE TABLE priority_item(   -- 그 기간에 같은 부모 아래에서의 순서. 위(rank 작음)가 우선
  period_id TEXT NOT NULL REFERENCES priority_period(id), node_id TEXT NOT NULL REFERENCES node(id), rank INTEGER NOT NULL, PRIMARY KEY(period_id,node_id));
CREATE TABLE activity(        -- 기록의 항목: 개념/문제풀이/복습/시험… 사용자가 고침. counts_as_study=0이면 공부 시간에서 뺌
  id TEXT PRIMARY KEY, name TEXT NOT NULL, counts_as_study INTEGER NOT NULL DEFAULT 1, sort INTEGER NOT NULL DEFAULT 0);
CREATE TABLE period_template(id TEXT PRIMARY KEY, name TEXT NOT NULL, color TEXT, start_day TEXT NOT NULL, end_day TEXT NOT NULL, note TEXT,
  applied_from_day TEXT);                          -- 이 날부터의 계획만 만들었다(지난 날에는 만들지 않음)
CREATE TABLE template_slot(   -- 한 주 틀의 칸
  id INTEGER PRIMARY KEY, template_id TEXT NOT NULL REFERENCES period_template(id), weekday INTEGER NOT NULL CHECK(weekday BETWEEN 0 AND 6),
  start_min INTEGER, end_min INTEGER, node_id TEXT REFERENCES node(id), label TEXT);
CREATE TABLE plan(            -- 계획. kind: todo(할 일) / amount(해야 하는 것: 분량) / time(시간식) / event(일정식)
  id TEXT PRIMARY KEY, node_id TEXT REFERENCES node(id), title TEXT NOT NULL,
  kind TEXT NOT NULL CHECK(kind IN('todo','amount','time','event')),
  start_day TEXT, end_day TEXT, start_at INTEGER, end_at INTEGER,   -- 종일 계획은 day, 시각 있는 계획은 at
  total REAL, unit TEXT,                           -- 목표량과 단위
  progress_by TEXT CHECK(progress_by IN('amount','count','minutes')),  -- 진도를 무엇으로 세나: 분량 합 / 기록한 날 수 / 기록 시간
  review_on_done INTEGER NOT NULL DEFAULT 0,
  template_id TEXT REFERENCES period_template(id), slot_id INTEGER REFERENCES template_slot(id),
  done INTEGER NOT NULL DEFAULT 0, done_at INTEGER, created_at INTEGER);
CREATE TABLE exam_template(id TEXT PRIMARY KEY, name TEXT NOT NULL, node_id TEXT REFERENCES node(id));
CREATE TABLE exam_template_item(id INTEGER PRIMARY KEY, template_id TEXT NOT NULL REFERENCES exam_template(id), sort INTEGER NOT NULL,
  node_id TEXT REFERENCES node(id), minutes INTEGER NOT NULL, is_break INTEGER NOT NULL DEFAULT 0, label TEXT);
CREATE TABLE exam_sitting(id TEXT PRIMARY KEY, template_id TEXT REFERENCES exam_template(id), started_at INTEGER NOT NULL, ended_at INTEGER);
CREATE TABLE record(          -- 기록 한 건. 잰 것·적은 것·루틴에서 생긴 것 모두 여기
  id TEXT PRIMARY KEY, node_id TEXT REFERENCES node(id), plan_id TEXT REFERENCES plan(id), activity_id TEXT REFERENCES activity(id),
  session_id TEXT,                                  -- 한 번 시작해서 멈출 때까지가 한 묶음(중간에 대상을 옮기면 기록이 나뉨)
  start_at INTEGER, end_at INTEGER, day TEXT,       -- 시간 있는 기록은 start_at~end_at(재는 중이면 end_at 비움), 시간 없는 '한 일'은 day
  utc_offset_min INTEGER NOT NULL DEFAULT 540,     -- 적을 때의 현지 시간대(다른 도구가 현지 시각을 알 수 있게)
  source TEXT NOT NULL CHECK(source IN('timer','manual','routine','exam')), title TEXT, note TEXT,
  registered INTEGER NOT NULL DEFAULT 1,           -- 잰 뒤 '등록 없이 넘기기'면 0
  sitting_id TEXT REFERENCES exam_sitting(id), sitting_item_id INTEGER REFERENCES exam_template_item(id), skipped INTEGER NOT NULL DEFAULT 0, CHECK(start_at IS NOT NULL OR day IS NOT NULL));
CREATE TABLE record_gap(     -- 기록 안에서 세지 않는 구간: 일시정지, 포모도로 휴식
  id INTEGER PRIMARY KEY, record_id TEXT NOT NULL REFERENCES record(id), kind TEXT NOT NULL CHECK(kind IN('pause','break')), start_at INTEGER NOT NULL, end_at INTEGER);
CREATE TABLE lap(id INTEGER PRIMARY KEY, record_id TEXT NOT NULL REFERENCES record(id), at INTEGER NOT NULL, label TEXT);
CREATE TABLE amount_entry(    -- 분량(해냈다): 더해지는 값. 계획의 진도는 이것의 합
  id INTEGER PRIMARY KEY, record_id TEXT REFERENCES record(id), plan_id TEXT REFERENCES plan(id), node_id TEXT REFERENCES node(id),
  day TEXT NOT NULL, value REAL NOT NULL, unit TEXT,
  source TEXT NOT NULL DEFAULT 'record' CHECK(source IN('record','adjust','migrated')));  -- 기록하며 적음 / 기록 없이 고침 / 옛 데이터에서 옮김
CREATE TABLE state_goal(      -- 되어야 하는 상태. 예: '100분 안에 84점 이상'
  id INTEGER PRIMARY KEY, node_id TEXT NOT NULL REFERENCES node(id), title TEXT NOT NULL,
  unit TEXT, target REAL, compare TEXT CHECK(compare IN('>=','<=','=')), achieved_at INTEGER, created_at INTEGER);
CREATE TABLE measure_entry(   -- 상태 값(되었다): 그때의 값. 더하지 않음. 점수·체중·오답 수·통과
  id INTEGER PRIMARY KEY, node_id TEXT NOT NULL REFERENCES node(id), goal_id INTEGER REFERENCES state_goal(id), record_id TEXT REFERENCES record(id),
  day TEXT NOT NULL, value REAL, unit TEXT, passed INTEGER, note TEXT);
CREATE TABLE judgement(       -- 지난 계획에 대한 판단. '확인 필요'는 저장하지 않고 (지난 계획 − 판단)으로 계산
  id INTEGER PRIMARY KEY, plan_id TEXT NOT NULL REFERENCES plan(id), day TEXT NOT NULL, result TEXT NOT NULL CHECK(result IN('done','missed')), judged_at INTEGER, UNIQUE(plan_id,day));
CREATE TABLE reason(id TEXT PRIMARY KEY, start_day TEXT NOT NULL, end_day TEXT NOT NULL, text TEXT NOT NULL,
  node_id TEXT REFERENCES node(id), judgement_id INTEGER REFERENCES judgement(id));
CREATE TABLE date_item(id TEXT PRIMARY KEY, name TEXT NOT NULL, color TEXT, start_day TEXT NOT NULL, end_day TEXT NOT NULL,
  repeat TEXT NOT NULL DEFAULT 'none' CHECK(repeat IN('none','yearly','every_n')), every_n INTEGER);
CREATE TABLE dday(id TEXT PRIMARY KEY, name TEXT NOT NULL, base_day TEXT NOT NULL, direction TEXT NOT NULL DEFAULT 'both');
CREATE TABLE routine(id TEXT PRIMARY KEY, title TEXT NOT NULL, node_id TEXT REFERENCES node(id),
  qty_unit TEXT, qty_goal REAL, start_day TEXT, end_day TEXT,
  start_min INTEGER, end_min INTEGER);             -- 시각이 있는 루틴(수면·등교)은 체크하면 그날의 기록 한 건이 생긴다
CREATE TABLE routine_weekday(routine_id TEXT NOT NULL REFERENCES routine(id), weekday INTEGER NOT NULL CHECK(weekday BETWEEN 0 AND 6), PRIMARY KEY(routine_id,weekday));
CREATE TABLE routine_log(id INTEGER PRIMARY KEY, routine_id TEXT NOT NULL REFERENCES routine(id), day TEXT NOT NULL, qty REAL, record_id TEXT REFERENCES record(id), UNIQUE(routine_id,day));
CREATE TABLE review(id TEXT PRIMARY KEY, title TEXT NOT NULL, node_id TEXT REFERENCES node(id), created_day TEXT, closed_at INTEGER);
CREATE TABLE review_step(     -- 간격 복습의 회차 한 줄: 예정일, 처리한 날, 결과
  id INTEGER PRIMARY KEY, review_id TEXT NOT NULL REFERENCES review(id), stage INTEGER NOT NULL, due_day TEXT NOT NULL,
  result TEXT CHECK(result IN('done','postponed','expired')), acted_day TEXT);
CREATE TABLE review_interval(review_id TEXT REFERENCES review(id), stage INTEGER NOT NULL, days INTEGER NOT NULL);  -- review_id가 비면 기본 간격
CREATE TABLE periodic_review(id INTEGER PRIMARY KEY, kind TEXT NOT NULL CHECK(kind IN('daily','weekly')), day TEXT NOT NULL, node_id TEXT NOT NULL REFERENCES node(id), checked_at INTEGER, postponed_to TEXT);
CREATE TABLE retro(id TEXT PRIMARY KEY, day TEXT NOT NULL, title TEXT);
CREATE TABLE retro_unit(id INTEGER PRIMARY KEY, retro_id TEXT NOT NULL REFERENCES retro(id), sort INTEGER, start_day TEXT, end_day TEXT, thought TEXT);
CREATE TABLE retro_unit_node(unit_id INTEGER NOT NULL REFERENCES retro_unit(id), node_id TEXT NOT NULL REFERENCES node(id));
CREATE TABLE retro_unit_stat(unit_id INTEGER NOT NULL REFERENCES retro_unit(id), key TEXT NOT NULL, value REAL);
CREATE TABLE setting(key TEXT PRIMARY KEY, value TEXT);
CREATE TABLE red_day_rule(kind TEXT PRIMARY KEY CHECK(kind IN('sat','sun','holiday','substitute')), mode TEXT NOT NULL CHECK(mode IN('default','custom','none')), color TEXT);
CREATE TABLE day_start_history(from_day TEXT PRIMARY KEY, minutes INTEGER NOT NULL);
CREATE INDEX ix_record_node ON record(node_id,start_at); CREATE INDEX ix_record_day ON record(day); CREATE INDEX ix_plan_node ON plan(node_id);

CREATE TABLE analysis_view(id TEXT PRIMARY KEY, name TEXT NOT NULL, start_day TEXT, end_day TEXT);
CREATE TABLE analysis_view_node(view_id TEXT NOT NULL REFERENCES analysis_view(id), node_id TEXT NOT NULL REFERENCES node(id), PRIMARY KEY(view_id,node_id));
CREATE TABLE widget(          -- 위젯 껍데기: 무엇을(kind) 어느 노드 아래에서(node_id) 어느 기간으로(period) 볼지
  id INTEGER PRIMARY KEY, kind TEXT NOT NULL, node_id TEXT REFERENCES node(id), period TEXT CHECK(period IN('day','week','month')), sort INTEGER NOT NULL DEFAULT 0);
-- 다른 도구에서 바로 읽는 보기
CREATE VIEW v_node_path AS WITH RECURSIVE p(id,path,area_id,depth) AS (SELECT id,name,id,0 FROM node WHERE parent_id IS NULL UNION ALL SELECT n.id,p.path||' > '||n.name,p.area_id,p.depth+1 FROM node n JOIN p ON n.parent_id=p.id) SELECT * FROM p;
CREATE VIEW v_record AS SELECT r.id, p.path AS node_path, a.name AS activity, COALESCE(a.counts_as_study,1) AS counts_as_study,
  datetime(r.start_at/1000+r.utc_offset_min*60,'unixepoch') AS start_local, datetime(r.end_at/1000+r.utc_offset_min*60,'unixepoch') AS end_local,
  COALESCE(r.day, date(r.start_at/1000+r.utc_offset_min*60-(SELECT minutes FROM day_start_history h WHERE h.from_day<=date(r.start_at/1000+r.utc_offset_min*60,'unixepoch') ORDER BY from_day DESC LIMIT 1)*60,'unixepoch')) AS app_day,
  round((r.end_at-r.start_at-COALESCE((SELECT sum(g.end_at-g.start_at) FROM record_gap g WHERE g.record_id=r.id),0))/60000.0) AS minutes, r.source, r.title, r.plan_id, r.node_id
  FROM record r LEFT JOIN v_node_path p ON p.id=r.node_id LEFT JOIN activity a ON a.id=r.activity_id;
CREATE VIEW v_plan_progress AS SELECT p.id, p.title, p.kind, p.total, p.unit, p.progress_by,
  CASE p.progress_by WHEN 'amount' THEN (SELECT COALESCE(sum(value),0) FROM amount_entry e WHERE e.plan_id=p.id)
    WHEN 'count' THEN (SELECT count(DISTINCT app_day) FROM v_record r WHERE r.plan_id=p.id)
    WHEN 'minutes' THEN (SELECT COALESCE(sum(minutes),0) FROM v_record r WHERE r.plan_id=p.id) END AS progress
  FROM plan p;
CREATE VIEW v_needs_check AS SELECT p.id, p.title, COALESCE(p.end_day,date(p.end_at/1000+32400,'unixepoch')) AS due_day FROM plan p JOIN v_plan_progress g ON g.id=p.id
  WHERE p.done=0 AND NOT EXISTS(SELECT 1 FROM judgement j WHERE j.plan_id=p.id) AND (p.total IS NULL OR g.progress<p.total);
