-- qGo · Phase 1: stalls, profiles, staff invites, role assignment.
-- Phase 3 adds menu items, slots, orders and the booking functions.

create extension if not exists pgcrypto with schema extensions;

-- ---------------------------------------------------------------- types
create type public.user_role as enum ('student', 'staff');

-- ---------------------------------------------------------------- stalls
create table public.stalls (
  id            uuid primary key default gen_random_uuid(),
  name          text not null check (char_length(name) between 1 and 60),
  description   text check (char_length(description) <= 200),
  open_from     time not null default '10:30',
  open_until    time not null default '14:30',
  paused        boolean not null default false,
  prep_minutes  int not null default 10 check (prep_minutes between 0 and 120),
  slot_capacity int not null default 8 check (slot_capacity between 1 and 100),
  sort_order    int not null default 0,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  constraint stalls_hours_valid check (open_from < open_until)
);

-- ---------------------------------------------------------------- profiles
create table public.profiles (
  id           uuid primary key references auth.users (id) on delete cascade,
  role         public.user_role not null default 'student',
  display_name text check (char_length(display_name) <= 40),
  stall_id     uuid references public.stalls (id) on delete set null,
  fcm_token    text,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  -- staff always belong to exactly one stall; students never do
  constraint profiles_staff_has_stall
    check ((role = 'staff') = (stall_id is not null))
);

create index profiles_stall_id_idx on public.profiles (stall_id);

-- ---------------------------------------------------------------- invites
-- The code itself is the secret. No client can list or read this table;
-- it is only consulted inside join_stall() (security definer).
create table public.staff_invites (
  code       text primary key check (code ~ '^[A-HJ-NP-Z2-9]{10}$'),
  stall_id   uuid not null references public.stalls (id) on delete cascade,
  revoked    boolean not null default false,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------- helpers
create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

create trigger stalls_touch before update on public.stalls
  for each row execute function public.touch_updated_at();
create trigger profiles_touch before update on public.profiles
  for each row execute function public.touch_updated_at();

-- Role/stall of the caller, for use in RLS policies (avoids recursive RLS).
create or replace function public.my_role()
returns public.user_role
language sql stable security definer set search_path = '' as $$
  select role from public.profiles where id = auth.uid()
$$;

create or replace function public.my_stall_id()
returns uuid
language sql stable security definer set search_path = '' as $$
  select stall_id from public.profiles where id = auth.uid() and role = 'staff'
$$;

-- Random invite code from an unambiguous alphabet (no 0/O/1/I).
create or replace function public.generate_invite_code()
returns text language plpgsql volatile set search_path = '' as $$
declare
  alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  bytes bytea := extensions.gen_random_bytes(10);
  result text := '';
begin
  for i in 0..9 loop
    result := result || substr(alphabet, (get_byte(bytes, i) % 32) + 1, 1);
  end loop;
  return result;
end $$;

-- ---------------------------------------------------------------- sign-up
-- Every new auth user gets a student profile.
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    left(coalesce(
      nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''),
      nullif(trim(new.raw_user_meta_data ->> 'name'), ''),
      split_part(new.email, '@', 1)
    ), 40)
  );
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------- join_stall
-- The ONLY way to become staff. Errors use stable codes the app maps to copy.
create or replace function public.join_stall(p_code text)
returns public.profiles
language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := auth.uid();
  v_stall uuid;
  v_profile public.profiles;
begin
  if v_uid is null then
    raise exception 'not_authenticated';
  end if;

  select stall_id into v_stall
  from public.staff_invites
  where code = upper(trim(p_code)) and not revoked;

  if v_stall is null then
    raise exception 'invalid_invite';
  end if;

  update public.profiles
     set role = 'staff', stall_id = v_stall
   where id = v_uid
  returning * into v_profile;

  return v_profile;
end $$;

revoke all on function public.join_stall(text) from public, anon;
grant execute on function public.join_stall(text) to authenticated;
revoke all on function public.generate_invite_code() from public, anon, authenticated;

-- ---------------------------------------------------------------- RLS
alter table public.stalls enable row level security;
alter table public.profiles enable row level security;
alter table public.staff_invites enable row level security;

-- Stalls: any signed-in user can read. Staff updates come in phase 4.
create policy "stalls readable by signed-in users"
  on public.stalls for select to authenticated using (true);

-- Profiles: read your own row. Phase 4 lets staff read names on their orders.
create policy "read own profile"
  on public.profiles for select to authenticated
  using (id = (select auth.uid()));

create policy "update own profile"
  on public.profiles for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- Column-level lock: users may only edit their name and push token.
-- role / stall_id change exclusively through join_stall().
revoke insert, update, delete on public.profiles from anon, authenticated;
grant update (display_name, fcm_token) on public.profiles to authenticated;

-- Invites: no policies = no client access at all.
revoke all on public.staff_invites from anon, authenticated;

-- ---------------------------------------------------------------- realtime
alter publication supabase_realtime add table public.profiles;
