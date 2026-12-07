create index if not exists agent_runs_venture_id_idx on public.agent_runs (venture_id);
create index if not exists experiments_replica_of_idx on public.experiments (replica_of);
create index if not exists experiments_venture_id_idx on public.experiments (venture_id);
create index if not exists ledger_venture_id_idx on public.ledger (venture_id);
create index if not exists messages_task_id_idx on public.messages (task_id);
create index if not exists metrics_venture_id_idx on public.metrics (venture_id);
create index if not exists tasks_depends_on_idx on public.tasks (depends_on);
create index if not exists tasks_venture_id_idx on public.tasks (venture_id);
