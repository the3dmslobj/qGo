-- Admin dashboard (admin/ web app).
--
-- Admins are listed in public.admins, separate from the student/staff role,
-- so the mobile app is unaffected. Nobody can add themselves: the table has
-- no policies or grants, and the first admin is added in the SQL Editor:
--
--   insert into public.admins (user_id)
--   select id from auth.users where email = 'you@example.com';
--
-- Every admin_* function checks is_admin() first and raises 'not_admin'
-- otherwise. They're security definer, so they can write tables that app
-- users can't, after that check.

create table public.admins (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.admins enable row level security;
revoke all on public.admins from anon, authenticated;

create or replace function public.is_admin()
returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.admins where user_id = auth.uid())
$$;

create or replace function public._require_admin()
returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;
  if not public.is_admin() then
    raise exception 'not_admin';
  end if;
end $$;

-- ---------------------------------------------------------------- stalls

-- Every stall with the numbers the dashboard lists.
create or replace function public.admin_stalls()
returns table (
  id uuid,
  name text,
  description text,
  open_from time,
  open_until time,
  paused boolean,
  prep_minutes int,
  slot_capacity int,
  order_prefix text,
  sort_order int,
  menu_count int,
  staff_count int,
  active_invites int,
  order_count int
)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public._require_admin();
  return query
    select s.id, s.name, s.description, s.open_from, s.open_until, s.paused,
           s.prep_minutes, s.slot_capacity, s.order_prefix, s.sort_order,
           (select count(*)::int from public.menu_items m where m.stall_id = s.id),
           (select count(*)::int from public.profiles p
             where p.stall_id = s.id and p.role = 'staff'),
           (select count(*)::int from public.staff_invites i
             where i.stall_id = s.id and not i.revoked),
           (select count(*)::int from public.orders o where o.stall_id = s.id)
      from public.stalls s
     order by s.sort_order, s.name;
end $$;

-- Today's and tomorrow's slots for one stall, matching its hours: adds the
-- missing ones and drops future, unbooked ones that are now outside them.
create or replace function public._resync_stall_slots(p_stall uuid)
returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_stall public.stalls;
  v_tz text := public.canteen_tz();
begin
  select * into v_stall from public.stalls where id = p_stall;

  delete from public.slots sl
   where sl.stall_id = p_stall
     and sl.slot_time > now()
     and sl.booked = 0
     and ((sl.slot_time at time zone v_tz)::time < v_stall.open_from
       or (sl.slot_time at time zone v_tz)::time
            > v_stall.open_until - interval '10 minutes');

  perform public.ensure_slots(public.canteen_today());
  perform public.ensure_slots(public.canteen_today() + 1);
end $$;

-- Creates a stall (p_id null) or updates one. A new stall also gets its
-- pickup slots and a first invite code. Returns the stall id and, for a new
-- stall, that code.
create or replace function public.admin_save_stall(
  p_id uuid,
  p_name text,
  p_description text,
  p_open_from time,
  p_open_until time,
  p_prep_minutes int,
  p_slot_capacity int,
  p_order_prefix text,
  p_paused boolean default false
) returns table (stall_id uuid, invite_code text)
language plpgsql security definer set search_path = '' as $$
declare
  v_id uuid := p_id;
  v_name text := trim(coalesce(p_name, ''));
  v_prefix text := upper(trim(coalesce(p_order_prefix, '')));
  v_code text;
begin
  perform public._require_admin();

  if char_length(v_name) not between 1 and 60 then
    raise exception 'invalid_name';
  end if;
  if char_length(coalesce(p_description, '')) > 200 then
    raise exception 'description_too_long';
  end if;
  if p_open_from is null or p_open_until is null
     or p_open_from >= p_open_until
     or p_open_until - p_open_from < interval '10 minutes' then
    raise exception 'invalid_hours';
  end if;
  if p_prep_minutes is null or p_prep_minutes not between 0 and 120 then
    raise exception 'invalid_prep';
  end if;
  if p_slot_capacity is null or p_slot_capacity not between 1 and 100 then
    raise exception 'invalid_capacity';
  end if;
  if v_prefix !~ '^[A-Z]$' then
    raise exception 'invalid_prefix';
  end if;
  if exists (select 1 from public.stalls s
              where s.order_prefix = v_prefix and s.id is distinct from v_id) then
    raise exception 'prefix_taken' using detail = v_prefix;
  end if;
  if exists (select 1 from public.stalls s
              where lower(s.name) = lower(v_name) and s.id is distinct from v_id) then
    raise exception 'name_taken';
  end if;

  if v_id is null then
    insert into public.stalls (
      name, description, open_from, open_until, prep_minutes,
      slot_capacity, order_prefix, paused, sort_order
    ) values (
      v_name, nullif(trim(p_description), ''), p_open_from, p_open_until,
      p_prep_minutes, p_slot_capacity, v_prefix, coalesce(p_paused, false),
      coalesce((select max(s.sort_order) + 1 from public.stalls s), 0)
    ) returning id into v_id;
    v_code := public._add_stall_invite(v_id, null);
  else
    update public.stalls s
       set name = v_name,
           description = nullif(trim(p_description), ''),
           open_from = p_open_from,
           open_until = p_open_until,
           prep_minutes = p_prep_minutes,
           slot_capacity = p_slot_capacity,
           order_prefix = v_prefix,
           paused = coalesce(p_paused, s.paused)
     where s.id = v_id;
    if not found then
      raise exception 'stall_not_found';
    end if;
  end if;

  perform public._resync_stall_slots(v_id);
  return query select v_id, v_code;
end $$;

-- Deletes a stall that has never had an order (orders are kept for
-- history). Its menu, slots and codes go with it; its staff become students.
create or replace function public.admin_delete_stall(p_id uuid)
returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public._require_admin();
  if exists (select 1 from public.orders where stall_id = p_id) then
    raise exception 'stall_has_orders';
  end if;
  update public.profiles set role = 'student', stall_id = null
   where stall_id = p_id;
  delete from public.order_counters where stall_id = p_id;
  delete from public.stalls where id = p_id;
  if not found then
    raise exception 'stall_not_found';
  end if;
end $$;

-- ---------------------------------------------------------------- menu

-- Adds (p_id null) or updates a dish. Returns its id.
create or replace function public.admin_save_menu_item(
  p_id uuid,
  p_stall_id uuid,
  p_name text,
  p_description text,
  p_price_cents int,
  p_category text,
  p_available boolean default true
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_id uuid := p_id;
  v_name text := trim(coalesce(p_name, ''));
  v_category text := coalesce(nullif(trim(p_category), ''), 'Mains');
begin
  perform public._require_admin();
  if char_length(v_name) not between 1 and 60 then
    raise exception 'invalid_name';
  end if;
  if char_length(coalesce(p_description, '')) > 200 then
    raise exception 'description_too_long';
  end if;
  if p_price_cents is null or p_price_cents not between 0 and 1000000 then
    raise exception 'invalid_price';
  end if;
  if char_length(v_category) > 30 then
    raise exception 'invalid_category';
  end if;

  if v_id is null then
    if not exists (select 1 from public.stalls where id = p_stall_id) then
      raise exception 'stall_not_found';
    end if;
    insert into public.menu_items (
      stall_id, name, description, price_cents, category, available, sort_order
    ) values (
      p_stall_id, v_name, nullif(trim(p_description), ''), p_price_cents,
      v_category, coalesce(p_available, true),
      coalesce((select max(m.sort_order) + 1 from public.menu_items m
                 where m.stall_id = p_stall_id), 0)
    ) returning id into v_id;
  else
    update public.menu_items
       set name = v_name,
           description = nullif(trim(p_description), ''),
           price_cents = p_price_cents,
           category = v_category,
           available = coalesce(p_available, available)
     where id = v_id;
    if not found then
      raise exception 'item_not_found';
    end if;
  end if;
  return v_id;
end $$;

-- Removes a dish. Past orders keep its name and price (copied at order time).
create or replace function public.admin_delete_menu_item(p_id uuid)
returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public._require_admin();
  delete from public.menu_items where id = p_id;
  if not found then
    raise exception 'item_not_found';
  end if;
end $$;

-- ---------------------------------------------------------------- invites

create or replace function public.admin_list_invites(p_stall_id uuid)
returns table (code text, created_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public._require_admin();
  return query
    select i.code, i.created_at from public.staff_invites i
     where i.stall_id = p_stall_id and not i.revoked
     order by i.created_at desc, i.code;
end $$;

create or replace function public.admin_create_invite(
  p_stall_id uuid,
  p_code text default null
) returns text
language plpgsql security definer set search_path = '' as $$
begin
  perform public._require_admin();
  if not exists (select 1 from public.stalls where id = p_stall_id) then
    raise exception 'stall_not_found';
  end if;
  return public._add_stall_invite(p_stall_id, p_code);
end $$;

create or replace function public.admin_revoke_invite(p_code text)
returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public._require_admin();
  update public.staff_invites set revoked = true
   where code = public.normalize_invite_code(p_code) and not revoked;
  if not found then
    raise exception 'invite_not_found';
  end if;
end $$;

-- ---------------------------------------------------------------- staff

create or replace function public.admin_stall_staff(p_stall_id uuid)
returns table (user_id uuid, display_name text, email text)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform public._require_admin();
  return query
    select p.id, p.display_name, u.email::text
      from public.profiles p
      join auth.users u on u.id = p.id
     where p.stall_id = p_stall_id and p.role = 'staff'
     order by coalesce(p.display_name, u.email::text);
end $$;

-- Takes someone off their stall; they're a student again.
create or replace function public.admin_remove_staff(p_user_id uuid)
returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform public._require_admin();
  update public.profiles set role = 'student', stall_id = null
   where id = p_user_id and role = 'staff';
  if not found then
    raise exception 'staff_not_found';
  end if;
end $$;

-- ---------------------------------------------------------------- grants

revoke all on function public._require_admin() from public, anon, authenticated;
revoke all on function public._resync_stall_slots(uuid) from public, anon, authenticated;
revoke all on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

do $$
declare
  f text;
begin
  foreach f in array array[
    'admin_stalls()',
    'admin_save_stall(uuid, text, text, time, time, int, int, text, boolean)',
    'admin_delete_stall(uuid)',
    'admin_save_menu_item(uuid, uuid, text, text, int, text, boolean)',
    'admin_delete_menu_item(uuid)',
    'admin_list_invites(uuid)',
    'admin_create_invite(uuid, text)',
    'admin_revoke_invite(text)',
    'admin_stall_staff(uuid)',
    'admin_remove_staff(uuid)'
  ] loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end $$;
