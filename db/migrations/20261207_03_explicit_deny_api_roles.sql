-- Make the deny-all intent explicit: API roles get nothing; service_role bypasses RLS.
do $$
declare t text;
begin
  foreach t in array array['control','ventures','experiments','tasks','messages','metrics','ledger','agent_runs','lessons','decisions'] loop
    execute format('create policy deny_api_roles on public.%I as restrictive for all to anon, authenticated using (false) with check (false)', t);
  end loop;
end $$;
