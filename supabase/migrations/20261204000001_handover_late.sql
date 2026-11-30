-- qGo · Phase 6: QR handover and late pickups.

-- ---------------------------------------------------------------- handover
-- Hands an order over at the counter: scan its QR token, or type its number
-- when the camera isn't available. Only "ready" orders of the caller's own
-- stall can be collected. Errors are stable codes; the order number comes
-- back in `detail` where it helps staff ("#A042 isn't ready yet").
create or replace function public.collect_order(
  p_qr_token text default null,
  p_order_no text default null
) returns public.orders
language plpgsql security definer set search_path = '' as $$
declare
  v_stall uuid := public.my_stall_id();
  v_token text := nullif(trim(coalesce(p_qr_token, '')), '');
  v_no text := nullif(ltrim(upper(trim(coalesce(p_order_no, ''))), '#'), '');
  v_order public.orders;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;
  if v_stall is null then
    raise exception 'not_staff';
  end if;

  if v_token is not null then
    select * into v_order from public.orders where qr_token = v_token
      for update;
  elsif v_no is not null then
    -- Typed numbers only make sense for today's orders at this stall.
    select * into v_order from public.orders
     where stall_id = v_stall
       and order_day = public.canteen_today()
       and order_no = v_no
       for update;
  else
    raise exception 'invalid_code';
  end if;

  if not found then
    raise exception 'order_not_found';
  end if;
  if v_order.stall_id <> v_stall then
    raise exception 'other_stall';
  end if;

  case v_order.status
    when 'ready' then
      null;
    when 'collected' then
      raise exception 'already_collected' using detail = v_order.order_no;
    when 'cancelled' then
      raise exception 'order_cancelled' using detail = v_order.order_no;
    when 'no_show' then
      raise exception 'order_no_show' using detail = v_order.order_no;
    else
      raise exception 'not_ready' using detail = v_order.order_no;
  end case;

  update public.orders set status = 'collected'
   where id = v_order.id
  returning * into v_order;

  return v_order;
end $$;

revoke all on function public.collect_order(text, text) from public, anon;
grant execute on function public.collect_order(text, text) to authenticated;

-- ---------------------------------------------------------------- no-show
-- Same as Phase 4, plus: an order can only be marked "no_show" once it has
-- waited 15 minutes after being ready.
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
  if p_status = 'no_show'
     and (v_order.ready_at is null
          or v_order.ready_at > now() - interval '15 minutes') then
    raise exception 'not_late_yet';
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
