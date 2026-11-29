-- Phase 3: slots, place_order, cancel_order and order privacy.
\pset tuples_only on
\pset format unaligned
\set T '''99999999-9999-4999-8999-999999999999'''
\set RICE '99999999-0000-4000-8000-000000000001'
\set SOUP '99999999-0000-4000-8000-000000000002'
\set GONE '99999999-0000-4000-8000-000000000003'

-- slot generation
select chk('slot generation: Noodle Bar has 24 slots today (10:30-14:20)',
  (select count(*) from slots where stall_id='22222222-2222-4222-8222-222222222222'
     and (slot_time at time zone canteen_tz())::date = canteen_today()) = 24);
select chk('slot generation: first 10:30, last 14:20 local',
  (select min((slot_time at time zone canteen_tz())::time) = '10:30' and max((slot_time at time zone canteen_tz())::time) = '14:20'
     from slots where stall_id='22222222-2222-4222-8222-222222222222'));
select chk('slot generation: capacity copied from stall',
  (select bool_and(capacity = 8) from slots where stall_id='22222222-2222-4222-8222-222222222222'));
select chk('ensure_slots is idempotent', ensure_slots(canteen_today()) = 0);
select chk('transition placed->accepted allowed', order_transition_allowed('placed','accepted'));
select chk('transition placed->ready blocked', not order_transition_allowed('placed','ready'));
select chk('transition ready->cancelled blocked', not order_transition_allowed('ready','cancelled'));
select chk('transition collected->placed blocked', not order_transition_allowed('collected','placed'));

-- as student 1
set role authenticated; set request.jwt.claim.sub='aaaaaaaa-0000-4000-8000-000000000001';
select id as slot1 from test_slots where n=1 \gset
select id as slot2 from test_slots where n=2 \gset
select id as slot3 from test_slots where n=3 \gset
select id as past_slot from slots where stall_id=:T and slot_time < now() order by slot_time desc limit 1 \gset

-- place an order with a tampered price that must be ignored
select (place_order(:T, :'slot1', jsonb_build_array(jsonb_build_object('menu_item_id', :'RICE', 'quantity', 2, 'price_cents', 1), jsonb_build_object('menu_item_id', :'SOUP', 'quantity', 1)), '  no chilli  ', 'bbbbbbbb-0000-4000-8000-000000000001')).id as order1 \gset
select chk('order placed with number T001', (select order_no='T001' from orders where id=:'order1'));
select chk('tampered price ignored: total = 2x4500 + 1500', (select total_cents=10500 from orders where id=:'order1'));
select chk('note trimmed', (select note='no chilli' from orders where id=:'order1'));
select chk('pay at pickup, unpaid, status placed', (select payment_method='pay_at_pickup' and payment_status='unpaid' and status='placed' from orders where id=:'order1'));
select chk('order items saved with menu prices', (select count(*)=2 and sum(unit_price_cents*quantity)=10500 from order_items where order_id=:'order1'));
select chk('slot booked += 1', (select booked=1 from slots where id=:'slot1'));
select chk('retry with same request id returns same order',
  (place_order(:T, :'slot1', jsonb_build_array(jsonb_build_object('menu_item_id', :'RICE', 'quantity', 2)), null, 'bbbbbbbb-0000-4000-8000-000000000001')).id = :'order1');
select chk('retry did not book again', (select booked=1 from slots where id=:'slot1'));

select t('full slot rejected', format('select place_order(%L, %L, %L)', :T, :'slot1', '[{"menu_item_id":"'||:'RICE'||'","quantity":1}]'), 'slot_full');
select t('sold-out item rejected', format('select place_order(%L, %L, %L)', :T, :'slot2', '[{"menu_item_id":"'||:'GONE'||'","quantity":1}]'), 'item_sold_out');
select t('item from another stall rejected', format('select place_order(%L, %L, %L)', :T, :'slot2', (select '[{"menu_item_id":"'||id||'","quantity":1}]' from menu_items where name='Khao Man Gai')), 'item_unavailable');
select t('past slot rejected', format('select place_order(%L, %L, %L)', :T, :'past_slot', '[{"menu_item_id":"'||:'RICE'||'","quantity":1}]'), 'slot_too_soon');
select t('slot of another stall rejected', format('select place_order(%L, %L, %L)', :T, (select id from slots where stall_id<>:T limit 1), '[{"menu_item_id":"'||:'RICE'||'","quantity":1}]'), 'slot_not_found');
select t('quantity 0 rejected', format('select place_order(%L, %L, %L)', :T, :'slot2', '[{"menu_item_id":"'||:'RICE'||'","quantity":0}]'), 'invalid_order');
select t('quantity 21 rejected', format('select place_order(%L, %L, %L)', :T, :'slot2', '[{"menu_item_id":"'||:'RICE'||'","quantity":21}]'), 'invalid_order');
select t('fractional quantity rejected', format('select place_order(%L, %L, %L)', :T, :'slot2', '[{"menu_item_id":"'||:'RICE'||'","quantity":1.5}]'), 'invalid_order');
select t('text quantity rejected', format('select place_order(%L, %L, %L)', :T, :'slot2', '[{"menu_item_id":"'||:'RICE'||'","quantity":"abc"}]'), 'invalid_order');
select t('duplicate lines rejected', format('select place_order(%L, %L, %L)', :T, :'slot2', '[{"menu_item_id":"'||:'RICE'||'","quantity":1},{"menu_item_id":"'||:'RICE'||'","quantity":1}]'), 'invalid_order');
select t('empty cart rejected', format('select place_order(%L, %L, %L)', :T, :'slot2', '[]'), 'invalid_order');
select t('note over 120 rejected', format('select place_order(%L, %L, %L, %L)', :T, :'slot2', '[{"menu_item_id":"'||:'RICE'||'","quantity":1}]', repeat('x',121)), 'note_too_long');
select t('closed stall rejected', format('select place_order(%L, %L, %L)', '88888888-8888-4888-8888-888888888888', (select id from slots where stall_id='88888888-8888-4888-8888-888888888888' limit 1), '[{"menu_item_id":"'||:'RICE'||'","quantity":1}]'), 'stall_closed');
select t('direct insert into orders denied', format('insert into orders (order_no, order_day, user_id, stall_id, slot_id, slot_time, total_cents) values (''X'', current_date, auth.uid(), %L, %L, now(), 0)', :T, :'slot2'), 'permission denied for table orders');
select t('direct slot update denied', format('update slots set booked = 0 where id = %L', :'slot1'), 'permission denied for table slots');
select t('direct order status update denied', format('update orders set status = ''ready'' where id = %L', :'order1'), 'permission denied for table orders');
select t('ensure_slots(date) not callable by users', 'select ensure_slots(current_date + 5)', 'permission denied for function ensure_slots');
select t('ensure_today_slots callable', 'select ensure_today_slots()');
reset role;

-- paused stall
update stalls set paused = true where id = :T;
set role authenticated; set request.jwt.claim.sub='aaaaaaaa-0000-4000-8000-000000000001';
select t('paused stall rejected', format('select place_order(%L, %L, %L)', :T, :'slot2', '[{"menu_item_id":"'||:'RICE'||'","quantity":1}]'), 'stall_paused');
reset role;
update stalls set paused = false where id = :T;

-- student 2: privacy and cancel rules
set role authenticated; set request.jwt.claim.sub='aaaaaaaa-0000-4000-8000-000000000002';
select chk('student 2 cannot read student 1''s order', (select count(*)=0 from orders where id=:'order1'));
select chk('student 2 cannot read student 1''s items', (select count(*)=0 from order_items where order_id=:'order1'));
select t('student 2 cannot cancel student 1''s order', format('select cancel_order(%L)', :'order1'), 'order_not_found');
select (place_order(:T, :'slot2', jsonb_build_array(jsonb_build_object('menu_item_id', :'SOUP', 'quantity', 1)))).order_no = 'T002' as second_number_ok \gset
select chk('next order gets T002', :'second_number_ok'::boolean);
select chk('student 2 sees own order', (select count(*)=1 from orders));
reset role;

-- student 1 cancels: place given back, then the slot can be booked again
set role authenticated; set request.jwt.claim.sub='aaaaaaaa-0000-4000-8000-000000000001';
select t('cancel own placed order', format('select cancel_order(%L)', :'order1'));
select chk('cancel gave the place back', (select booked=0 from slots where id=:'slot1'));
select t('cancelling twice rejected', format('select cancel_order(%L)', :'order1'), 'cannot_cancel');
select t('freed slot can be booked again', format('select place_order(%L, %L, %L)', :T, :'slot1', '[{"menu_item_id":"'||:'RICE'||'","quantity":1}]'));
reset role;
-- staff moved it on; student can no longer cancel
update orders set status='accepted' where order_no='T003' and stall_id=:T;
set role authenticated; set request.jwt.claim.sub='aaaaaaaa-0000-4000-8000-000000000001';
select t('cannot cancel once accepted', format('select cancel_order(%L)', (select id from orders where order_no='T003')), 'cannot_cancel');
reset role;
set role anon;
select t('anon cannot place orders', format('select place_order(%L, %L, %L)', :T, :'slot3', '[]'), 'permission denied for function place_order');
reset role;
select chk('booked never exceeds capacity anywhere', (select bool_and(booked <= capacity) from slots));
