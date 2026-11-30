-- Phase 6: collect_order handover and the no-show rule.
\pset tuples_only on
\pset format unaligned
\set T '''99999999-9999-4999-8999-999999999999'''
\set RICE '99999999-0000-4000-8000-000000000001'
\set STUDENT '''aaaaaaaa-0000-4000-8000-000000000001'''
\set STAFF_A '''aaaaaaaa-0000-4000-8000-000000000003'''
\set STAFF_T '''aaaaaaaa-0000-4000-8000-000000000004'''

-- A student orders twice at the test stall.
set role authenticated; set request.jwt.claim.sub = :STUDENT;
select (place_order(:T, (select id from test_slots where n = 7), jsonb_build_array(jsonb_build_object('menu_item_id', :'RICE', 'quantity', 1)))).id as h1 \gset
select (place_order(:T, (select id from test_slots where n = 8), jsonb_build_array(jsonb_build_object('menu_item_id', :'RICE', 'quantity', 1)))).id as h2 \gset
select t('students cannot hand over orders', format('select collect_order(%L)', (select qr_token from orders where id = :'h1')), 'not_staff');
reset role;
select qr_token as tok1, order_no as no1 from orders where id = :'h1' \gset
select qr_token as tok2, order_no as no2 from orders where id = :'h2' \gset

-- Staff of another stall scan it.
set role authenticated; set request.jwt.claim.sub = :STAFF_A;
select t('scanning another stall''s order', format('select collect_order(%L)', :'tok1'), 'other_stall');
select t('typing another stall''s number finds nothing', format('select collect_order(null, %L)', :'no1'), 'order_not_found');
reset role;

set role authenticated; set request.jwt.claim.sub = :STAFF_T;
select t('unknown QR code', 'select collect_order(''not-a-real-token'')', 'order_not_found');
select t('empty code', 'select collect_order(''  '', '''')', 'invalid_code');
select t('not ready yet', format('select collect_order(%L)', :'tok1'), 'not_ready');
select set_order_status(:'h1', 'accepted') is not null as x \gset
select set_order_status(:'h1', 'preparing') is not null as x \gset
select set_order_status(:'h1', 'ready') is not null as x \gset
select t('no-show right after ready is refused', format('select set_order_status(%L, ''no_show'')', :'h1'), 'not_late_yet');
select t('scan a ready order hands it over', format('select collect_order(%L)', :'tok1'));
reset role;
select chk('order is collected', (select status = 'collected' from orders where id = :'h1'));
set role authenticated; set request.jwt.claim.sub = :STAFF_T;
select t('scanning it again', format('select collect_order(%L)', :'tok1'), 'already_collected');

-- Typed fallback, with "#" and lower case.
select set_order_status(:'h2', 'accepted') is not null as x \gset
select set_order_status(:'h2', 'preparing') is not null as x \gset
select set_order_status(:'h2', 'ready') is not null as x \gset
reset role;
-- Pretend it has been waiting for 20 minutes.
update orders set ready_at = now() - interval '20 minutes' where id = :'h2';
set role authenticated; set request.jwt.claim.sub = :STAFF_T;
select t('no-show after 15 minutes', format('select set_order_status(%L, ''no_show'')', :'h2'));
select t('a no-show cannot be handed over', format('select collect_order(null, %L)', '#' || lower(:'no2')), 'order_no_show');
reset role;
update orders set status = 'ready' where id = :'h2';
set role authenticated; set request.jwt.claim.sub = :STAFF_T;
select t('typed number with # and lower case', format('select collect_order(null, %L)', '#' || lower(:'no2')));
reset role;
select chk('typed handover collected it', (select status = 'collected' from orders where id = :'h2'));
