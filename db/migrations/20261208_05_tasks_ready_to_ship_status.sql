-- Applied 2026-12-08 by the GM planning run: the Auditor gate uses status 'ready_to_ship'.
alter table public.tasks drop constraint tasks_status_check;
alter table public.tasks add constraint tasks_status_check check (status = any (array['open','in_progress','ready_to_ship','blocked','done','cancelled']));
