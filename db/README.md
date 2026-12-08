# Database

Supabase project `studio-o` (ref `agfgiypyauefdpynvuab`, region ap-south-1 Mumbai, free tier).
API URL: https://agfgiypyauefdpynvuab.supabase.co

Applied migrations, in order:
1. `initial_schema` = `schema.sql`
2. `lock_down_access` = `migrations/20261207_02_lock_down_access.sql`
3. `explicit_deny_api_roles` = `migrations/20261207_03_explicit_deny_api_roles.sql`
4. `index_foreign_keys` = `migrations/20261207_04_index_foreign_keys.sql`

Access model: RLS is on and forced on every table, and anon/authenticated have no grants
plus a restrictive deny policy. Agents connect with the service role key, which bypasses RLS.
Keys and connection strings never go in this repo: they live in the runtime's secret store.
New tables must get the same treatment (enable + force RLS, deny policy).
