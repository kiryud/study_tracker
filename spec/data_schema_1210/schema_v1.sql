-- study_tracker 데이터 스키마 초안 (SQLite). 날짜는 'YYYY-MM-DD' 글자, 일시는 epoch ms 정수.
PRAGMA foreign_keys=ON;
CREATE TABLE node(            -- 영역·노드 (부모 하나인 트리). parent_id가 비면 영역
  id TEXT PRIMARY KEY, parent_id TEXT REFERENCES node(id), name TEXT NOT NULL, short_name TEXT,
  sort INTEGER NOT NULL DEFAULT 0, color TEXT, start_day TEXT, end_day TEXT,
  focus_min INTEGER, break_min INTEGER,            -- 노드별 포모도로 시간(없으면 위에서 물려받음)
  completed_at INTEGER, hidden_at INTEGER, expired_at INTEGER, created_at INTEGER);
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
CREATE TABLE period_template(id TEXT PRIMARY KEY, name TEXT NOT NULL, color TEXT, start_day TEXT NOT NULL, end_day TEXT NOT NULL, note TEXT);
CREATE TABLE template_slot(   -- 한 주 틀의 칸
  id INTEGER PRIMARY KEY, template_id TEXT NOT NULL REFERENCES period_template(id), weekday INTEGER NOT NULL CHECK(weekday BETWEEN 0 AND 6),
  start_min INTEGER, end_min INTEGER, node_id TEXT REFERENCES node(id), label TEXT);
CREATE TABLE plan(            -- 계획. kind: todo(할 일) / amount(해야 하는 것: 분량) / time(시간식) / event(일정식)
  id TEXT PRIMARY KEY, node_id TEXT REFERENCES node(id), title TEXT NOT NULL,
  kind TEXT NOT NULL CHECK(kind IN('todo','amount','time','event')),
  start_day TEXT, end_day TEXT, start_at INTEGER, end_at INTEGER,   -- 종일 계획은 day, 시각 있는 계획은 at
  total REAL, unit TEXT, review_on_done INTEGER NOT NULL DEFAULT 0,
  template_id TEXT REFERENCES period_template(id), done_at INTEGER, created_at INTEGER);
CREATE TABLE record(          -- 기록 한 건. 잰 것·적은 것·루틴에서 생긴 것 모두 여기
  id TEXT PRIMARY KEY, node_id TEXT REFERENCES node(id), plan_id TEXT REFERENCES plan(id), activity_id TEXT REFERENCES activity(id),
  start_at INTEGER, end_at INTEGER, day TEXT,       -- 시간 있는 기록은 start_at~end_at, 시간 없는 '한 일'은 day
  source TEXT NOT NULL CHECK(source IN('timer','manual','routine','exam')), title TEXT, note TEXT,
  sitting_id TEXT, CHECK((start_at IS NOT NULL AND end_at IS NOT NULL) OR day IS NOT NULL));
CREATE TABLE lap(id INTEGER PRIMARY KEY, record_id TEXT NOT NULL REFERENCES record(id), at INTEGER NOT NULL, label TEXT);
CREATE TABLE amount_entry(    -- 분량(해냈다): 더해지는 값. 계획의 진도는 이것의 합
  id INTEGER PRIMARY KEY, record_id TEXT REFERENCES record(id), plan_id TEXT REFERENCES plan(id), node_id TEXT REFERENCES node(id),
  day TEXT NOT NULL, value REAL NOT NULL, unit TEXT);
CREATE TABLE state_goal(      -- 되어야 하는 상태. 예: '100분 안에 84점 이상'
  id INTEGER PRIMARY KEY, node_id TEXT NOT NULL REFERENCES node(id), title TEXT NOT NULL,
  unit TEXT, target REAL, compare TEXT CHECK(compare IN('>=','<=','=')), achieved_at INTEGER, created_at INTEGER);
CREATE TABLE measure_entry(   -- 상태 값(되었다): 그때의 값. 더하지 않음. 점수·체중·오답 수·통과
  id INTEGER PRIMARY KEY, node_id TEXT NOT NULL REFERENCES node(id), goal_id INTEGER REFERENCES state_goal(id), record_id TEXT REFERENCES record(id),
  day TEXT NOT NULL, value REAL, unit TEXT, passed INTEGER, note TEXT);
CREATE TABLE exam_template(id TEXT PRIMARY KEY, name TEXT NOT NULL, node_id TEXT REFERENCES node(id));
CREATE TABLE exam_template_item(id INTEGER PRIMARY KEY, template_id TEXT NOT NULL REFERENCES exam_template(id), sort INTEGER NOT NULL,
  node_id TEXT REFERENCES node(id), minutes INTEGER NOT NULL, is_break INTEGER NOT NULL DEFAULT 0, label TEXT);
CREATE TABLE exam_sitting(id TEXT PRIMARY KEY, template_id TEXT REFERENCES exam_template(id), started_at INTEGER NOT NULL, ended_at INTEGER);
CREATE TABLE judgement(       -- 지난 계획에 대한 판단. '확인 필요'는 저장하지 않고 (지난 계획 − 판단)으로 계산
  id INTEGER PRIMARY KEY, plan_id TEXT NOT NULL REFERENCES plan(id), day TEXT NOT NULL, result TEXT NOT NULL CHECK(result IN('done','missed')), judged_at INTEGER);
CREATE TABLE reason(id TEXT PRIMARY KEY, start_day TEXT NOT NULL, end_day TEXT NOT NULL, text TEXT NOT NULL,
  node_id TEXT REFERENCES node(id), judgement_id INTEGER REFERENCES judgement(id));
CREATE TABLE date_item(id TEXT PRIMARY KEY, name TEXT NOT NULL, color TEXT, start_day TEXT NOT NULL, end_day TEXT NOT NULL,
  repeat TEXT NOT NULL DEFAULT 'none' CHECK(repeat IN('none','yearly','every_n')), every_n INTEGER);
CREATE TABLE dday(id TEXT PRIMARY KEY, name TEXT NOT NULL, base_day TEXT NOT NULL, direction TEXT NOT NULL DEFAULT 'both');
CREATE TABLE routine(id TEXT PRIMARY KEY, title TEXT NOT NULL, node_id TEXT REFERENCES node(id),
  weekdays TEXT NOT NULL DEFAULT '1111111', qty_unit TEXT, qty_goal REAL, start_day TEXT, end_day TEXT, start_min INTEGER, end_min INTEGER);
CREATE TABLE routine_log(id INTEGER PRIMARY KEY, routine_id TEXT NOT NULL REFERENCES routine(id), day TEXT NOT NULL, qty REAL, record_id TEXT REFERENCES record(id), UNIQUE(routine_id,day));
CREATE TABLE review(id TEXT PRIMARY KEY, title TEXT NOT NULL, node_id TEXT REFERENCES node(id), created_day TEXT, closed_at INTEGER);
CREATE TABLE review_step(     -- 간격 복습의 회차 한 줄: 예정일, 처리한 날, 결과
  id INTEGER PRIMARY KEY, review_id TEXT NOT NULL REFERENCES review(id), stage INTEGER NOT NULL, due_day TEXT NOT NULL,
  result TEXT CHECK(result IN('done','postponed','expired')), acted_day TEXT);
CREATE TABLE periodic_review(id INTEGER PRIMARY KEY, kind TEXT NOT NULL CHECK(kind IN('daily','weekly')), day TEXT NOT NULL, node_id TEXT NOT NULL REFERENCES node(id), checked_at INTEGER, postponed_to TEXT);
CREATE TABLE retro(id TEXT PRIMARY KEY, day TEXT NOT NULL, title TEXT);
CREATE TABLE retro_unit(id INTEGER PRIMARY KEY, retro_id TEXT NOT NULL REFERENCES retro(id), sort INTEGER, start_day TEXT, end_day TEXT, thought TEXT);
CREATE TABLE retro_unit_node(unit_id INTEGER NOT NULL REFERENCES retro_unit(id), node_id TEXT NOT NULL REFERENCES node(id));
CREATE TABLE retro_unit_stat(unit_id INTEGER NOT NULL REFERENCES retro_unit(id), key TEXT NOT NULL, value REAL);
CREATE TABLE setting(key TEXT PRIMARY KEY, value TEXT);
CREATE TABLE day_start_history(from_day TEXT PRIMARY KEY, minutes INTEGER NOT NULL);
CREATE INDEX ix_record_node ON record(node_id,start_at); CREATE INDEX ix_record_day ON record(day); CREATE INDEX ix_plan_node ON plan(node_id);
