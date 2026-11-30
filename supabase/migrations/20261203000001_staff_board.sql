-- qGo · Phase 4: staff manage their own stall's orders, menu and capacity.
--
-- Staff never write orders directly: set_order_status() and delay_order()
-- check the stall, the status rules and the inputs.

-- ---------------------------------------------------------------- names
-- Staff see the student's display name on the board, and nothing else about
-- them: the name is copied onto the order, so staff need no access to
-- profiles at all.
alter table public.orders
  add column customer_name text check (char_length(customer_name) <= 40);

create or replace function public.set_order_customer_name()
returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  select display_name into new.customer_name
    from public.profiles where id = new.user_id;
  return new;
end $$;

create trigger orders_customer_name before insert on public.orders
  for each row execute function public.set_order_customer_name();

update public.orders o
   set customer_name = p.display_name
  from public.profiles p
 where p.id = o.user_id and o.customer_name is null;

-- ---------------------------------------------------------------- status
-- Moves an order of the caller's stall one step along the status flow.
-- Cancelling needs a reason and gives the slot place back.
create or replace function public.set_order_status(
  p_order_id uuid,
  p_status public.order_status,
  p_reason text default null
) returns public.orders
language plpgsql security definer set search_path = '' as $$
declare
  v_stall uuid := public.my_stall_id();
  v_reason text := nullif(trim(coalesce(p_reason, '')), '');
  v_order public.orders;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;
  if v_stall is null then
    raise exception 'not_staff';
  end if;

  select * into v_order from public.orders
   where id = p_order_id and stall_id = v_stall
   for update;
  if not found then
    raise exception 'order_not_found';
  end if;
  if not public.order_transition_allowed(v_order.status, p_status) then
    raise exception 'invalid_transition';
  end if;
  if p_status = 'cancelled' and v_reason is null then
    raise exception 'reason_required';
  end if;

  update public.orders
     set status = p_status,
         ready_at = case when p_status = 'ready' then now() else ready_at end,
         cancel_reason = case
           when p_status = 'cancelled' then left(v_reason, 120)
           else cancel_reason
         end
   where id = p_order_id
  returning * into v_order;

  if p_status = 'cancelled' then
    update public.slots
       set booked = greatest(booked - 1, 0)
     where id = v_order.slot_id;
  end if;

  return v_order;
end $$;

-- Pushes the ready time back by 5, 10 or 15 minutes (120 in total at most),
-- while the order is still being made.
create or replace function public.delay_order(
  p_order_id uuid,
  p_minutes int
) returns public.orders
language plpgsql security definer set search_path = '' as $$
declare
  v_stall uuid := public.my_stall_id();
  v_order public.orders;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;
  if v_stall is null then
    raise exception 'not_staff';
  end if;
  if p_minutes is null or p_minutes not in (5, 10, 15) then
    raise exception 'invalid_delay';
  end if;

  select * into v_order from public.orders
   where id = p_order_id and stall_id = v_stall
   for update;
  if not found then
    raise exception 'order_not_found';
  end if;
  if v_order.status not in ('placed', 'accepted', 'preparing') then
    raise exception 'cannot_delay';
  end if;
  if v_order.delay_minutes + p_minutes > 120 then
    raise exception 'delay_too_long';
  end if;

  update public.orders
     set delay_minutes = delay_minutes + p_minutes
   where id = p_order_id
  returning * into v_order;

  return v_order;
end $$;

revoke all on function public.set_order_status(uuid, public.order_status, text)
  from public, anon;
revoke all on function public.delay_order(uuid, int) from public, anon;
grant execute on function public.set_order_status(uuid, public.order_status, text)
  to authenticated;
grant execute on function public.delay_order(uuid, int) to authenticated;
revoke all on function public.set_order_customer_name()
  from public, anon, authenticated;

-- ---------------------------------------------------------------- capacity
-- When staff change "orders per slot", today's and later slots follow, but
-- never drop below what's already booked.
create or replace function public.sync_slot_capacity()
returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.slots
     set capacity = greatest(new.slot_capacity, booked)
   where stall_id = new.id and slot_time > now();
  return new;
end $$;

create trigger stalls_sync_slot_capacity
  after update of slot_capacity on public.stalls
  for each row
  when (new.slot_capacity is distinct from old.slot_capacity)
  execute function public.sync_slot_capacity();

revoke all on function public.sync_slot_capacity()
  from public, anon, authenticated;

-- ---------------------------------------------------------------- RLS
-- Staff read their own stall's orders and items (students keep reading
-- only their own, from Phase 3).
create policy "staff read own stall orders"
  on public.orders for select to authenticated
  using (stall_id = (select public.my_stall_id()));

create policy "staff read own stall order items"
  on public.order_items for select to authenticated
  using (exists (
    select 1 from public.orders o
     where o.id = order_id and o.stall_id = (select public.my_stall_id())
  ));

-- Staff may pause their stall and change prep time and orders per slot.
-- Names, hours and order letters stay dashboard-only.
create policy "staff update own stall"
  on public.stalls for update to authenticated
  using (id = (select public.my_stall_id()))
  with check (id = (select public.my_stall_id()));

revoke insert, update, delete on public.stalls from anon, authenticated;
grant update (paused, prep_minutes, slot_capacity)
  on public.stalls to authenticated;
