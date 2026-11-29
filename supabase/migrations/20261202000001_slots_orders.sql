-- qGo · Phase 3: pickup slots, orders, and booking in one safe step.
--
-- Nobody writes slots or orders directly. Every change goes through the
-- security-definer functions below, which lock rows and check the rules.

-- ---------------------------------------------------------------- timezone
-- Opening hours are wall-clock times at the canteen; slots are timestamptz.
create or replace function public.canteen_tz()
returns text language sql immutable as $$ select 'Asia/Bangkok' $$;

create or replace function public.canteen_today()
returns date language sql stable as $$
  select (now() at time zone public.canteen_tz())::date
$$;

-- ---------------------------------------------------------------- types
create type public.order_status as enum (
  'placed', 'accepted', 'preparing', 'ready', 'collected',
  'cancelled', 'no_show'
);
create type public.payment_method as enum (
  'pay_at_pickup', 'promptpay', 'truemoney'
);
create type public.payment_status as enum (
  'unpaid', 'paid', 'refunded', 'expired'
);

-- Order numbers look like #A042: one letter per stall plus a daily counter.
alter table public.stalls
  add column order_prefix text not null default 'A'
  check (order_prefix ~ '^[A-Z]$');

-- ---------------------------------------------------------------- slots
create table public.slots (
  id         uuid primary key default gen_random_uuid(),
  stall_id   uuid not null references public.stalls (id) on delete cascade,
  slot_time  timestamptz not null,
  capacity   int not null check (capacity between 0 and 100),
  booked     int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint slots_booked_within_capacity
    check (booked between 0 and capacity),
  constraint slots_unique_time unique (stall_id, slot_time)
);

create index slots_time_idx on public.slots (slot_time);

create trigger slots_touch before update on public.slots
  for each row execute function public.touch_updated_at();

-- ---------------------------------------------------------------- orders
create table public.orders (
  id             uuid primary key default gen_random_uuid(),
  order_no       text not null,
  order_day      date not null,
  user_id        uuid not null references auth.users (id) on delete cascade,
  stall_id       uuid not null references public.stalls (id),
  slot_id        uuid not null references public.slots (id),
  slot_time      timestamptz not null,
  status         public.order_status not null default 'placed',
  note           text check (char_length(note) <= 120),
  total_cents    int not null check (total_cents >= 0),
  qr_token       text not null unique
                 default encode(extensions.gen_random_bytes(16), 'hex'),
  ready_at       timestamptz,
  delay_minutes  int not null default 0 check (delay_minutes between 0 and 120),
  payment_method public.payment_method not null default 'pay_at_pickup',
  payment_status public.payment_status not null default 'unpaid',
  -- Sent by the app once per checkout, so a retried request never makes a
  -- second order.
  request_id     uuid,
  cancel_reason  text check (char_length(cancel_reason) <= 120),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  constraint orders_unique_number unique (stall_id, order_day, order_no),
  constraint orders_unique_request unique (user_id, request_id)
);

create index orders_user_idx on public.orders (user_id, created_at desc);
create index orders_stall_slot_idx on public.orders (stall_id, slot_time);

create trigger orders_touch before update on public.orders
  for each row execute function public.touch_updated_at();

create table public.order_items (
  id               uuid primary key default gen_random_uuid(),
  order_id         uuid not null references public.orders (id) on delete cascade,
  menu_item_id     uuid references public.menu_items (id) on delete set null,
  -- Name and price as they were when the order was placed.
  name             text not null,
  unit_price_cents int not null check (unit_price_cents >= 0),
  quantity         int not null check (quantity between 1 and 20)
);

create index order_items_order_idx on public.order_items (order_id);

-- Per-stall, per-day counter behind order numbers. Upserting it is atomic,
-- so two orders can never get the same number.
create table public.order_counters (
  stall_id uuid not null references public.stalls (id) on delete cascade,
  day      date not null,
  last_no  int not null default 0,
  primary key (stall_id, day)
);

-- ---------------------------------------------------------------- statuses
-- placed → accepted → preparing → ready → collected.
-- Exits: cancelled (before ready) and no_show (after ready).
create or replace function public.order_transition_allowed(
  p_from public.order_status,
  p_to public.order_status
) returns boolean language sql immutable as $$
  select (p_from, p_to) in (
    ('placed', 'accepted'), ('placed', 'cancelled'),
    ('accepted', 'preparing'), ('accepted', 'cancelled'),
    ('preparing', 'ready'), ('preparing', 'cancelled'),
    ('ready', 'collected'), ('ready', 'no_show')
  )
$$;

-- ---------------------------------------------------------------- slots fn
-- Creates the 10-minute slots for every stall on [p_day]. Safe to re-run:
-- existing slots (and their bookings) are left alone.
create or replace function public.ensure_slots(p_day date)
returns int
language plpgsql security definer set search_path = '' as $$
declare
  v_count int;
begin
  insert into public.slots (stall_id, slot_time, capacity)
  select s.id,
         t at time zone public.canteen_tz(),
         s.slot_capacity
  from public.stalls s
  cross join lateral generate_series(
    p_day + s.open_from,
    p_day + s.open_until - interval '10 minutes',
    interval '10 minutes'
  ) as t
  on conflict (stall_id, slot_time) do nothing;
  get diagnostics v_count = row_count;
  return v_count;
end $$;

-- The app calls this before showing slots, so ordering works even if the
-- daily pg_cron job isn't set up yet. It can only create today's slots.
create or replace function public.ensure_today_slots()
returns void
language sql security definer set search_path = '' as $$
  select public.ensure_slots(public.canteen_today());
$$;

-- ---------------------------------------------------------------- place_order
-- Books a slot and creates the order, all in one transaction.
--
-- p_items: [{"menu_item_id": "...", "quantity": 2}, ...]
-- Prices always come from menu_items; anything the app sends is ignored.
-- Errors use stable codes the app maps to friendly copy.
create or replace function public.place_order(
  p_stall_id uuid,
  p_slot_id uuid,
  p_items jsonb,
  p_note text default null,
  p_request_id uuid default null
) returns public.orders
language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := auth.uid();
  v_now timestamptz := now();
  v_local time := (v_now at time zone public.canteen_tz())::time;
  v_today date := public.canteen_today();
  v_stall public.stalls;
  v_slot public.slots;
  v_order public.orders;
  v_note text := nullif(trim(coalesce(p_note, '')), '');
  v_lines int;
  v_bad_name text;
  v_total int;
  v_no int;
begin
  if v_uid is null then
    raise exception 'not_authenticated';
  end if;

  -- A retry of a request that already went through returns that order.
  if p_request_id is not null then
    select * into v_order from public.orders
     where user_id = v_uid and request_id = p_request_id;
    if found then
      return v_order;
    end if;
  end if;

  -- Shape of the cart.
  if p_items is null or jsonb_typeof(p_items) <> 'array' then
    raise exception 'invalid_order';
  end if;
  v_lines := jsonb_array_length(p_items);
  if v_lines = 0 or v_lines > 30 then
    raise exception 'invalid_order';
  end if;
  -- CASE guards the cast: SQL doesn't promise to evaluate OR left to right.
  if exists (
    select 1 from jsonb_array_elements(p_items) e
     where case
             when jsonb_typeof(e -> 'quantity') = 'number'
              and jsonb_typeof(e -> 'menu_item_id') = 'string'
             then (e ->> 'quantity')::numeric not between 1 and 20
               or (e ->> 'quantity')::numeric
                  <> trunc((e ->> 'quantity')::numeric)
             else true
           end
  ) then
    raise exception 'invalid_order';
  end if;
  if (select count(distinct e ->> 'menu_item_id')
        from jsonb_array_elements(p_items) e) <> v_lines then
    raise exception 'invalid_order';
  end if;
  if char_length(v_note) > 120 then
    raise exception 'note_too_long';
  end if;

  -- Stall: open and taking orders. Locked so a pause can't slip in between.
  select * into v_stall from public.stalls where id = p_stall_id for share;
  if not found then
    raise exception 'stall_not_found';
  end if;
  if v_local < v_stall.open_from or v_local >= v_stall.open_until then
    raise exception 'stall_closed';
  end if;
  if v_stall.paused then
    raise exception 'stall_paused';
  end if;

  -- Slot: locked, so two people can never take the same last place.
  select * into v_slot from public.slots
   where id = p_slot_id and stall_id = p_stall_id
   for update;
  if not found then
    raise exception 'slot_not_found';
  end if;
  if (v_slot.slot_time at time zone public.canteen_tz())::date <> v_today then
    raise exception 'slot_not_found';
  end if;
  if v_slot.slot_time < v_now + make_interval(mins => v_stall.prep_minutes) then
    raise exception 'slot_too_soon';
  end if;
  if v_slot.booked >= v_slot.capacity then
    raise exception 'slot_full';
  end if;

  -- Items: on this stall's menu and available. Prices from the menu.
  if exists (
    select 1 from jsonb_array_elements(p_items) e
     where not exists (
       select 1 from public.menu_items m
        where m.id::text = e ->> 'menu_item_id'
          and m.stall_id = p_stall_id)
  ) then
    raise exception 'item_unavailable';
  end if;

  select m.name into v_bad_name
    from jsonb_array_elements(p_items) e
    join public.menu_items m on m.id::text = e ->> 'menu_item_id'
   where not m.available
   order by m.sort_order
   limit 1;
  if v_bad_name is not null then
    raise exception 'item_sold_out' using detail = v_bad_name;
  end if;

  select sum(m.price_cents * (e ->> 'quantity')::int)::int into v_total
    from jsonb_array_elements(p_items) e
    join public.menu_items m on m.id::text = e ->> 'menu_item_id';

  -- Order number for this stall and day.
  insert into public.order_counters (stall_id, day, last_no)
  values (p_stall_id, v_today, 1)
  on conflict (stall_id, day)
    do update set last_no = public.order_counters.last_no + 1
  returning last_no into v_no;

  insert into public.orders (
    order_no, order_day, user_id, stall_id, slot_id, slot_time,
    note, total_cents, request_id
  ) values (
    v_stall.order_prefix || lpad(v_no::text, 3, '0'), v_today, v_uid,
    p_stall_id, p_slot_id, v_slot.slot_time,
    v_note, v_total, p_request_id
  )
  returning * into v_order;

  insert into public.order_items (
    order_id, menu_item_id, name, unit_price_cents, quantity
  )
  select v_order.id, m.id, m.name, m.price_cents, (e ->> 'quantity')::int
    from jsonb_array_elements(p_items) e
    join public.menu_items m on m.id::text = e ->> 'menu_item_id'
   order by m.sort_order;

  update public.slots set booked = booked + 1 where id = p_slot_id;

  return v_order;
end $$;

-- ---------------------------------------------------------------- cancel
-- A student may cancel their own order while it's still "placed".
-- The slot place is given back.
create or replace function public.cancel_order(p_order_id uuid)
returns public.orders
language plpgsql security definer set search_path = '' as $$
declare
  v_order public.orders;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;

  select * into v_order from public.orders
   where id = p_order_id and user_id = auth.uid()
   for update;
  if not found then
    raise exception 'order_not_found';
  end if;
  if v_order.status <> 'placed' then
    raise exception 'cannot_cancel';
  end if;

  update public.orders
     set status = 'cancelled', cancel_reason = 'Cancelled by student'
   where id = p_order_id
  returning * into v_order;

  update public.slots
     set booked = greatest(booked - 1, 0)
   where id = v_order.slot_id;

  return v_order;
end $$;

-- ---------------------------------------------------------------- grants
revoke all on function public.ensure_slots(date) from public, anon, authenticated;
revoke all on function public.ensure_today_slots() from public, anon;
revoke all on function public.place_order(uuid, uuid, jsonb, text, uuid) from public, anon;
revoke all on function public.cancel_order(uuid) from public, anon;
grant execute on function public.ensure_today_slots() to authenticated;
grant execute on function public.place_order(uuid, uuid, jsonb, text, uuid) to authenticated;
grant execute on function public.cancel_order(uuid) to authenticated;

-- ---------------------------------------------------------------- RLS
alter table public.slots enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.order_counters enable row level security;

create policy "slots readable by signed-in users"
  on public.slots for select to authenticated using (true);

-- Students see only their own orders. Staff access arrives in Phase 4.
create policy "read own orders"
  on public.orders for select to authenticated
  using (user_id = (select auth.uid()));

create policy "read own order items"
  on public.order_items for select to authenticated
  using (exists (
    select 1 from public.orders o
     where o.id = order_id and o.user_id = (select auth.uid())
  ));

-- No direct writes at all: only the functions above change these tables.
revoke insert, update, delete on public.slots from anon, authenticated;
revoke insert, update, delete on public.orders from anon, authenticated;
revoke insert, update, delete on public.order_items from anon, authenticated;
revoke all on public.order_counters from anon, authenticated;

-- ---------------------------------------------------------------- realtime
-- "3 left" on the slot chips and the live order status update instantly.
alter publication supabase_realtime add table public.slots;
alter publication supabase_realtime add table public.orders;

-- ---------------------------------------------------------------- pg_cron
-- Create today's and tomorrow's slots shortly after midnight in Bangkok
-- (17:05 UTC). Skipped where pg_cron isn't available; see docs/SETUP.md.
do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule(
      'qgo-ensure-slots',
      '5 17 * * *',
      $job$
        select public.ensure_slots(public.canteen_today());
        select public.ensure_slots(public.canteen_today() + 1);
      $job$
    );
  end if;
end $$;
