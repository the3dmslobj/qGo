-- Phase 4: staff order board, delays, menu and capacity controls.
\pset tuples_only on
\pset format unaligned
\set T '''99999999-9999-4999-8999-999999999999'''
\set RICE '99999999-0000-4000-8000-000000000001'
\set STUDENT '''aaaaaaaa-0000-4000-8000-000000000001'''
\set STAFF_A '''aaaaaaaa-0000-4000-8000-000000000003'''
\set STAFF_T '''aaaaaaaa-0000-4000-8000-000000000004'''

update profiles set display_name = 'Somchai' where id = :STUDENT;

-- A student places three orders at the test stall.
set role authenticated; set request.jwt.claim.sub = :STUDENT;
select (place_order(:T, (select id from test_slots where n = 4), jsonb_build_array(jsonb_build_object('menu_item_id', :'RICE', 'quantity', 1)))).id as o1 \gset
select (place_order(:T, (select id from test_slots where n = 5), jsonb_build_array(jsonb_build_object('menu_item_id', :'RICE', 'quantity', 1)))).id as o2 \gset
select (place_order(:T, (select id from test_slots where n = 6), jsonb_build_array(jsonb_build_object('menu_item_id', :'RICE', 'quantity', 1)))).id as o3 \gset
select chk('order carries the student''s display name', (select customer_name = 'Somchai' from orders where id = :'o1'));
select t('students cannot change order status', format('select set_order_status(%L, ''accepted'')', :'o1'), 'not_staff');
select t('students cannot delay orders', format('select delay_order(%L, 5)', :'o1'), 'not_staff');
reset role;

-- Staff of another stall see and change nothing.
set role authenticated; set request.jwt.claim.sub = :STAFF_A;
select chk('staff of stall A cannot see stall T orders', (select count(*) = 0 from orders where stall_id = :T));
select chk('staff of stall A cannot see stall T items', (select count(*) = 0 from order_items where order_id = :'o1'));
select t('staff of stall A cannot update stall T orders', format('select set_order_status(%L, ''accepted'')', :'o1'), 'order_not_found');
select t('staff of stall A cannot delay stall T orders', format('select delay_order(%L, 5)', :'o1'), 'order_not_found');
update stalls set paused = true where id = :T;
reset role;
select chk('staff of stall A cannot pause stall T', (select not paused from stalls where id = :T));

-- Staff of the test stall run the board.
set role authenticated; set request.jwt.claim.sub = :STAFF_T;
select chk('staff see their own stall''s orders', (select count(*) >= 3 from orders where stall_id = :T));
select chk('staff see items of their orders', (select count(*) = 1 from order_items where order_id = :'o1'));
select chk('staff cannot read student profiles', (select count(*) = 0 from profiles where id = :STUDENT));
select t('skipping a step is rejected', format('select set_order_status(%L, ''ready'')', :'o1'), 'invalid_transition');
select t('accept', format('select set_order_status(%L, ''accepted'')', :'o1'));
select t('start preparing', format('select set_order_status(%L, ''preparing'')', :'o1'));
select t('going backwards is rejected', format('select set_order_status(%L, ''accepted'')', :'o1'), 'invalid_transition');
select t('delay +5', format('select delay_order(%L, 5)', :'o1'));
select t('delay +15', format('select delay_order(%L, 15)', :'o1'));
select chk('delays add up', (select delay_minutes = 20 from orders where id = :'o1'));
select t('odd delay rejected', format('select delay_order(%L, 7)', :'o1'), 'invalid_delay');
select t('mark ready', format('select set_order_status(%L, ''ready'')', :'o1'));
select chk('ready sets ready_at', (select ready_at is not null from orders where id = :'o1'));
select t('cannot delay once ready', format('select delay_order(%L, 5)', :'o1'), 'cannot_delay');
select t('cannot cancel once ready', format('select set_order_status(%L, ''cancelled'', ''x'')', :'o1'), 'invalid_transition');
select t('hand over', format('select set_order_status(%L, ''collected'')', :'o1'));
select t('collected is final', format('select set_order_status(%L, ''ready'')', :'o1'), 'invalid_transition');

select t('cancel without a reason rejected', format('select set_order_status(%L, ''cancelled'', ''  '')', :'o2'), 'reason_required');
select t('cancel with a reason', format('select set_order_status(%L, ''cancelled'', ''Out of chicken'')', :'o2'));
reset role;
select chk('cancel reason saved', (select cancel_reason = 'Out of chicken' from orders where id = :'o2'));
select chk('cancel gave the slot place back', (select booked = 0 from slots where id = (select id from test_slots where n = 5)));
set role authenticated; set request.jwt.claim.sub = :STAFF_T;

select t('delay limit of 120 minutes', format('select delay_order(%L, 15) from generate_series(1, 9)', :'o3'), 'delay_too_long');
reset role;
select chk('a failed delay batch changed nothing', (select delay_minutes = 0 from orders where id = :'o3'));

-- Stall settings.
set role authenticated; set request.jwt.claim.sub = :STAFF_T;
select t('staff can pause their stall', format('update stalls set paused = true where id = %L', :T));
select t('staff can change prep time', format('update stalls set prep_minutes = 15 where id = %L', :T));
select t('staff cannot rename their stall', format('update stalls set name = ''x'' where id = %L', :T), 'permission denied for table stalls');
select t('staff cannot change opening hours', format('update stalls set open_until = ''23:00'' where id = %L', :T), 'permission denied for table stalls');
select t('staff cannot insert stalls', 'insert into stalls (name) values (''x'')', 'permission denied for table stalls');
reset role;
select chk('pause and prep time saved', (select paused and prep_minutes = 15 from stalls where id = :T));
update stalls set paused = false, prep_minutes = 0 where id = :T;

-- o3 holds one place in slot 6; raise capacity to 3, then lower it to 1.
set role authenticated; set request.jwt.claim.sub = :STAFF_T;
update stalls set slot_capacity = 3 where id = :T;
reset role;
select chk('capacity change reaches future slots', (select bool_and(capacity = 3) from slots where stall_id = :T and slot_time > now()));
select chk('past slots keep their capacity', (select bool_and(capacity = 1) from slots where stall_id = :T and slot_time < now() - interval '10 minutes'));
set role authenticated; set request.jwt.claim.sub = :STAFF_T;
update stalls set slot_capacity = 1 where id = :T;
select t('staff cannot write slots directly', 'update slots set booked = 0', 'permission denied for table slots');
reset role;
select chk('capacity never drops below what is booked', (select bool_and(capacity >= booked) from slots where stall_id = :T));
select chk('booked counts are untouched', (select booked = 1 from slots where id = (select id from test_slots where n = 6)));
