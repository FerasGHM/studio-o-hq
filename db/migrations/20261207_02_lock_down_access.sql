-- Agents use the service role (bypasses RLS). No access for anon/authenticated API roles.
do $$
declare t text;
begin
  foreach t in array array['control','ventures','experiments','tasks','messages','metrics','ledger','agent_runs','lessons','decisions'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
  end loop;
end $$;

revoke usage, select on all sequences in schema public from anon, authenticated;

-- New objects created later in public stay closed to the API roles by default.
alter default privileges in schema public revoke all on tables from anon, authenticated;
alter default privileges in schema public revoke all on sequences from anon, authenticated;
alter default privileges in schema public revoke all on functions from anon, authenticated;
