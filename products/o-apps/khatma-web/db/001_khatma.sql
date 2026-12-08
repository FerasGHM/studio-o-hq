-- Khatma backend for the SEPARATE products Supabase project (never the company database).
-- Browser holds only the publishable key. Tables are closed to API roles; all access goes
-- through SECURITY DEFINER functions that validate input. A member's id is a random secret
-- generated in their browser; it is never returned to other members.

create table public.khatma (
  id text primary key,
  title text not null check (char_length(title) between 1 and 60),
  intent text not null default '' check (char_length(intent) <= 80),
  deadline date,
  owner_secret text not null,
  created_at timestamptz not null default now()
);
create table public.khatma_part (
  khatma_id text not null references public.khatma(id) on delete cascade,
  n smallint not null check (n between 1 and 30),
  holder_secret text,
  holder_name text check (char_length(holder_name) <= 30),
  done boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (khatma_id, n)
);
create table public.khatma_interest (
  khatma_id text not null references public.khatma(id) on delete cascade,
  member_secret text not null,
  contact text not null check (char_length(contact) between 5 and 60),
  created_at timestamptz not null default now(),
  primary key (khatma_id, member_secret)
);

alter table public.khatma enable row level security;
alter table public.khatma_part enable row level security;
alter table public.khatma_interest enable row level security;
alter table public.khatma force row level security;
alter table public.khatma_part force row level security;
alter table public.khatma_interest force row level security;
revoke all on public.khatma, public.khatma_part, public.khatma_interest from anon, authenticated;

create or replace function public.khatma_create(p_title text, p_intent text, p_deadline date, p_secret text)
returns text language plpgsql security definer set search_path = public as $$
declare v_id text := substr(md5(random()::text || clock_timestamp()::text), 1, 10);
begin
  if char_length(p_secret) < 12 then raise exception 'bad secret'; end if;
  insert into khatma(id, title, intent, deadline, owner_secret) values (v_id, trim(p_title), coalesce(trim(p_intent), ''), p_deadline, p_secret);
  insert into khatma_part(khatma_id, n) select v_id, g from generate_series(1, 30) g;
  return v_id;
end $$;

create or replace function public.khatma_get(p_id text, p_secret text)
returns json language sql security definer set search_path = public stable as $$
  select json_build_object(
    'id', k.id, 'title', k.title, 'intent', k.intent, 'deadline', k.deadline,
    'is_owner', k.owner_secret = p_secret,
    'noted', exists(select 1 from khatma_interest i where i.khatma_id = k.id and i.member_secret = p_secret),
    'parts', (select json_agg(json_build_object('n', p.n, 'name', p.holder_name, 'done', p.done,
               'held', p.holder_secret is not null, 'mine', p.holder_secret = p_secret,
               'holder_key', case when p.holder_secret is null then null else md5(p.holder_secret) end) order by p.n)
              from khatma_part p where p.khatma_id = k.id))
  from khatma k where k.id = p_id;
$$;

-- Atomic claim: succeeds only if the juz' is free or already mine.
create or replace function public.khatma_claim(p_id text, p_n int, p_secret text, p_name text)
returns boolean language plpgsql security definer set search_path = public as $$
begin
  if char_length(p_secret) < 12 or char_length(trim(p_name)) not between 1 and 30 then raise exception 'bad input'; end if;
  update khatma_part set holder_secret = p_secret, holder_name = trim(p_name), updated_at = now()
   where khatma_id = p_id and n = p_n and (holder_secret is null or holder_secret = p_secret);
  return found;
end $$;

create or replace function public.khatma_release(p_id text, p_n int, p_secret text)
returns boolean language plpgsql security definer set search_path = public as $$
begin
  update khatma_part p set holder_secret = null, holder_name = null, done = false, updated_at = now()
   where p.khatma_id = p_id and p.n = p_n
     and (p.holder_secret = p_secret or exists(select 1 from khatma k where k.id = p_id and k.owner_secret = p_secret));
  return found;
end $$;

create or replace function public.khatma_set_done(p_id text, p_n int, p_secret text, p_done boolean)
returns boolean language plpgsql security definer set search_path = public as $$
begin
  update khatma_part set done = p_done, updated_at = now() where khatma_id = p_id and n = p_n and holder_secret = p_secret;
  return found;
end $$;

create or replace function public.khatma_interest_add(p_id text, p_secret text, p_contact text)
returns boolean language plpgsql security definer set search_path = public as $$
begin
  insert into khatma_interest(khatma_id, member_secret, contact) values (p_id, p_secret, trim(p_contact))
  on conflict (khatma_id, member_secret) do update set contact = excluded.contact;
  return true;
end $$;

revoke all on function public.khatma_create, public.khatma_get, public.khatma_claim, public.khatma_release,
  public.khatma_set_done, public.khatma_interest_add from public;
grant execute on function public.khatma_create, public.khatma_get, public.khatma_claim, public.khatma_release,
  public.khatma_set_done, public.khatma_interest_add to anon;
