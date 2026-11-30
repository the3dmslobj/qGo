-- Admin dashboard functions. Runs first (alphabetical), so everything it
-- creates is removed again at the end.
\pset tuples_only on
\pset format unaligned
\set T '''99999999-9999-4999-8999-999999999999'''
\set STUDENT '''aaaaaaaa-0000-4000-8000-000000000001'''
\set ADMIN '''aaaaaaaa-0000-4000-8000-000000000002'''
\set STAFF_T '''aaaaaaaa-0000-4000-8000-000000000004'''

-- Nobody is an admin by default, and nobody can make themselves one.
set role authenticated; set request.jwt.claim.sub = :STUDENT;
select chk('a student is not an admin', not is_admin());
select t('students cannot list stalls for admin', 'select admin_stalls()', 'not_admin');
select t('students cannot create stalls', 'select admin_save_stall(null, ''X'', null, ''10:00'', ''14:00'', 10, 8, ''X'')', 'not_admin');
select t('students cannot edit menus', format('select admin_save_menu_item(null, %L, ''X'', null, 100, null)', :T), 'not_admin');
select t('students cannot make invite codes', format('select admin_create_invite(%L)', :T), 'not_admin');
select t('students cannot list staff', format('select admin_stall_staff(%L)', :T), 'not_admin');
select t('students cannot add admins', format('insert into admins (user_id) values (%L)', :STUDENT), 'permission denied for table admins');
reset role;

set role authenticated; set request.jwt.claim.sub = :STAFF_T;
select t('staff are not admins either', 'select admin_stalls()', 'not_admin');
reset role;

insert into admins (user_id) values (:ADMIN);
set role authenticated; set request.jwt.claim.sub = :ADMIN;
select chk('an admin is an admin', is_admin());
select chk('admins see every stall with counts', (select count(*) >= 6 and bool_and(menu_count >= 0) from admin_stalls()));

-- A brand-new stall.
select stall_id as new_stall, invite_code as first_code
  from admin_save_stall(null, '  Thai Desserts ', 'Mango sticky rice', '11:00', '13:00', 5, 6, 'e') \gset
select chk('a new stall gets a first invite code', :'first_code' ~ '^[A-HJ-NP-Z2-9]{10}$');
select chk('the new stall is saved tidily', (select name = 'Thai Desserts' and order_prefix = 'E' and slot_capacity = 6 from stalls where id = :'new_stall'));
select chk('the new stall gets today''s and tomorrow''s slots', (select count(*) = 24 from slots where stall_id = :'new_stall'));
select chk('its first code is active', (select count(*) = 1 from admin_list_invites(:'new_stall') where code = :'first_code'));
select t('closing before opening is refused', 'select admin_save_stall(null, ''Bad'', null, ''14:00'', ''10:00'', 10, 8, ''Q'')', 'invalid_hours');
select t('a letter used by another stall is refused', 'select admin_save_stall(null, ''Bad'', null, ''10:00'', ''14:00'', 10, 8, ''T'')', 'prefix_taken');
select t('a name used by another stall is refused', 'select admin_save_stall(null, ''thai desserts'', null, ''10:00'', ''14:00'', 10, 8, ''Q'')', 'name_taken');
select t('a two-letter prefix is refused', 'select admin_save_stall(null, ''Bad'', null, ''10:00'', ''14:00'', 10, 8, ''QQ'')', 'invalid_prefix');
select t('zero capacity is refused', 'select admin_save_stall(null, ''Bad'', null, ''10:00'', ''14:00'', 10, 0, ''Q'')', 'invalid_capacity');

-- Shorter hours drop the slots outside them; capacity follows.
select t('edit the stall''s hours and capacity', format('select admin_save_stall(%L, ''Thai Desserts'', null, ''11:00'', ''12:00'', 5, 9, ''E'')', :'new_stall'));
select chk('future slots outside the new hours are gone', (select count(*) = 0 from slots where stall_id = :'new_stall' and slot_time > now() and (slot_time at time zone canteen_tz())::time > '11:50'));
select chk('tomorrow has exactly the new hours'' slots', (select count(*) = 6 from slots where stall_id = :'new_stall' and (slot_time at time zone canteen_tz())::date = canteen_today() + 1));
select chk('the remaining future slots use the new capacity', (select bool_and(capacity = 9) from slots where stall_id = :'new_stall' and slot_time > now()));

-- Menu.
select admin_save_menu_item(null, :'new_stall', ' Mango sticky rice ', 'With coconut cream', 6500, 'Desserts') as dish \gset
select chk('a dish is added', (select name = 'Mango sticky rice' and price_cents = 6500 and available from menu_items where id = :'dish'));
select t('edit the dish', format('select admin_save_menu_item(%L, %L, ''Mango sticky rice'', null, 7000, ''Desserts'', false)', :'dish', :'new_stall'));
select chk('the edit is saved', (select price_cents = 7000 and not available and description is null from menu_items where id = :'dish'));
select t('a negative price is refused', format('select admin_save_menu_item(null, %L, ''X'', null, -1, null)', :'new_stall'), 'invalid_price');
select t('delete the dish', format('select admin_delete_menu_item(%L)', :'dish'));
select chk('the dish is gone', (select count(*) = 0 from menu_items where id = :'dish'));

-- Invite codes.
select t('a chosen code for the stall', format('select admin_create_invite(%L, ''thd-abc 2345'')', :'new_stall'));
select chk('it is listed', (select count(*) = 1 from admin_list_invites(:'new_stall') where code = 'THDABC2345'));
select t('turn it off', 'select admin_revoke_invite(''THDABC2345'')');
select chk('it is no longer listed', (select count(*) = 0 from admin_list_invites(:'new_stall') where code = 'THDABC2345'));
reset role;

-- Staff: someone joins with the first code, then the admin removes them.
set role authenticated; set request.jwt.claim.sub = :STUDENT;
select t('a student joins the new stall', format('select join_stall(%L)', :'first_code'));
reset role;
set role authenticated; set request.jwt.claim.sub = :ADMIN;
select chk('the admin sees them with their email', (select count(*) = 1 from admin_stall_staff(:'new_stall') where email = 's1@uni.ac.th'));
select t('remove them from the stall', format('select admin_remove_staff(%L)', :STUDENT));
reset role;
select chk('removed staff are students again', (select role = 'student' and stall_id is null from profiles where id = :STUDENT));

-- Deleting: refused while the stall has an order, allowed once it has none.
insert into orders (order_no, order_day, user_id, stall_id, slot_id, slot_time, total_cents)
select 'E001', canteen_today(), :STUDENT, :'new_stall', id, slot_time, 0
  from slots where stall_id = :'new_stall' order by slot_time desc limit 1;
set role authenticated; set request.jwt.claim.sub = :ADMIN;
select t('a stall with orders cannot be deleted', format('select admin_delete_stall(%L)', :'new_stall'), 'stall_has_orders');
reset role;
delete from orders where stall_id = :'new_stall';

set role authenticated; set request.jwt.claim.sub = :ADMIN;
select t('delete the new stall', format('select admin_delete_stall(%L)', :'new_stall'));
select chk('the stall is gone', (select count(*) = 0 from stalls where id = :'new_stall'));
select t('deleting it again', format('select admin_delete_stall(%L)', :'new_stall'), 'stall_not_found');
reset role;

delete from admins where user_id = :ADMIN;
