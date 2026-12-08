-- Studio O company database (Postgres / Supabase)
-- What the company is doing. Knowledge lives in the repo.

create table if not exists control (
  id int primary key default 1 check (id = 1),
  kill_switch boolean not null default false,
  kill_reason text,
  updated_at timestamptz not null default now()
);
insert into control (id) values (1) on conflict do nothing;

create table if not exists ventures (
  id text primary key,                         -- slug, matches ventures/<id>/ in the repo
  name text not null,
  kind text not null check (kind in ('studio','experiment')),
  stage text not null check (stage in ('research','plan','create','test','succeeded','replicating','killed')),
  monthly_cost_cap_usd numeric(10,2) not null default 0,
  created_at timestamptz not null default now(),
  closed_at timestamptz
);

create table if not exists experiments (
  id bigserial primary key,
  venture_id text not null references ventures(id),
  name text not null,
  stage text not null check (stage in ('research','plan','create','test','succeeded','killed','replicating')),
  gate jsonb not null,                         -- pass numbers written before the test starts
  quality_bar_path text,                       -- repo path to the written bar
  started_at timestamptz,
  decided_at timestamptz,
  outcome text check (outcome in ('succeeded','killed')),
  replica_of bigint references experiments(id)
);

create table if not exists tasks (
  id bigserial primary key,
  venture_id text references ventures(id),
  title text not null,
  detail text,
  owner text not null,                         -- gm | auditor | builder:<product> | worker:<skill> | feras
  status text not null default 'open' check (status in ('open','in_progress','ready_to_ship','blocked','done','cancelled')),
  risk text not null default 'low' check (risk in ('low','medium','high')),
  due_at timestamptz,
  depends_on bigint references tasks(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists messages (
  id bigserial primary key,
  from_agent text not null,
  to_agent text not null,
  task_id bigint references tasks(id),
  body text not null,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists metrics (
  id bigserial primary key,
  venture_id text not null references ventures(id),
  experiment_id bigint references experiments(id),
  metric text not null,                        -- e.g. installs, d1_retention, conversion, revenue_usd, views
  value numeric not null,
  measured_on date not null,
  source text not null,                        -- where the number came from (dashboard, API, export)
  unique (experiment_id, metric, measured_on)
);

create table if not exists ledger (
  id bigserial primary key,
  venture_id text references ventures(id),
  occurred_on date not null,
  amount_usd numeric(12,2) not null,           -- positive = income, negative = spend
  category text not null,                      -- tool, ads, store_fee, revenue, refund, ...
  description text not null,
  approved_by text,                            -- feras for any spend
  evidence_url text
);

create table if not exists agent_runs (
  id bigserial primary key,
  agent text not null,
  skill text,
  venture_id text references ventures(id),
  started_at timestamptz not null default now(),
  ended_at timestamptz,
  cost_usd numeric(10,4),
  outcome text check (outcome in ('ok','failed','stopped_by_cap','stopped_by_kill_switch')),
  summary text,
  error text
);

create table if not exists lessons (
  id bigserial primary key,
  domain text not null,                        -- games, apps, commerce, services, distribution, ...
  lesson text not null,
  evidence_url text not null,
  filed_by text not null,
  status text not null default 'candidate' check (status in ('candidate','approved','rejected','merged')),
  reviewed_by text,
  created_at timestamptz not null default now()
);

create table if not exists decisions (
  id bigserial primary key,
  tier int not null check (tier between 0 and 3),
  title text not null,
  repo_path text,                              -- board/decisions/<file>.md
  recommended text,
  default_at timestamptz,                      -- tier 1: recommended option runs at this time
  status text not null default 'open' check (status in ('open','decided','defaulted','withdrawn')),
  decided_by text,
  decided_at timestamptz
);
