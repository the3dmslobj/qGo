-- Test users, helper functions and an always-open test stall.
-- Runs after the migrations and seed.

insert into auth.users (id, email) values
  ('aaaaaaaa-0000-4000-8000-000000000001', 's1@uni.ac.th'),
  ('aaaaaaaa-0000-4000-8000-000000000002', 's2@uni.ac.th'),
  ('aaaaaaaa-0000-4000-8000-000000000003', 'staff@uni.ac.th'),
  ('aaaaaaaa-0000-4000-8000-000000000004', 'teststaff@uni.ac.th');

-- Staff of Khao Man Gai Corner.
update public.profiles
   set role = 'staff', stall_id = '11111111-1111-4111-8111-111111111111'
 where id = 'aaaaaaaa-0000-4000-8000-000000000003';

-- Always open, one place per slot, no prep time.
insert into public.stalls
  (id, name, open_from, open_until, prep_minutes, slot_capacity, order_prefix)
values
  ('99999999-9999-4999-8999-999999999999', 'Test Stall', '00:00', '23:59', 0, 1, 'T'),
  ('88888888-8888-4888-8888-888888888888', 'Night Stall', '00:00', '00:30', 0, 5, 'N');

insert into public.menu_items
  (id, stall_id, name, price_cents, available, sort_order)
values
  ('99999999-0000-4000-8000-000000000001', '99999999-9999-4999-8999-999999999999', 'Rice', 4500, true, 1),
  ('99999999-0000-4000-8000-000000000002', '99999999-9999-4999-8999-999999999999', 'Soup', 1500, true, 2),
  ('99999999-0000-4000-8000-000000000003', '99999999-9999-4999-8999-999999999999', 'Gone', 9900, false, 3);

-- Staff of the test stall.
update public.profiles
   set role = 'staff', stall_id = '99999999-9999-4999-8999-999999999999'
 where id = 'aaaaaaaa-0000-4000-8000-000000000004';

select public.ensure_slots(public.canteen_today());

-- t(label, sql, expected_error): runs sql and reports PASS/FAIL.
-- expected 'ok' means it must succeed.
create function public.t(label text, stmt text, expected text default 'ok')
returns text language plpgsql as $$
begin
  execute stmt;
  return case when expected = 'ok' then 'PASS ' else 'FAIL ' end || label
      || case when expected <> 'ok'
              then '  (no error, expected ' || expected || ')' else '' end;
exception when others then
  return case when sqlerrm = expected then 'PASS ' else 'FAIL ' end
      || label || '  -> ' || sqlerrm;
end $$;

create function public.chk(label text, ok boolean)
returns text language sql as $$
  select case when coalesce(ok, false) then 'PASS ' else 'FAIL ' end || label
$$;

-- Future slots of the test stall, numbered 1, 2, 3...
create view public.test_slots as
  select id, row_number() over (order by slot_time) as n
    from public.slots
   where stall_id = '99999999-9999-4999-8999-999999999999'
     and slot_time >= now() + interval '15 minutes';
grant select on public.test_slots to authenticated;
