-- Invite codes managed by staff in the app, plus the dashboard helper.
\pset tuples_only on
\pset format unaligned
\set T '''99999999-9999-4999-8999-999999999999'''
\set KMG '''11111111-1111-4111-8111-111111111111'''
\set STUDENT '''aaaaaaaa-0000-4000-8000-000000000001'''
\set STUDENT2 '''aaaaaaaa-0000-4000-8000-000000000002'''
\set STAFF_A '''aaaaaaaa-0000-4000-8000-000000000003'''
\set STAFF_T '''aaaaaaaa-0000-4000-8000-000000000004'''

-- Students can't see or make codes.
set role authenticated; set request.jwt.claim.sub = :STUDENT;
select t('students cannot list invite codes', 'select list_stall_invites()', 'not_staff');
select t('students cannot create invite codes', 'select create_stall_invite()', 'not_staff');
select t('students cannot turn off invite codes', 'select revoke_stall_invite(''ABCDEFGH23'')', 'not_staff');
select t('students cannot use the admin helper', 'select create_stall_invite_as_admin(''Test Stall'')', 'permission denied for function create_stall_invite_as_admin');
select t('students still cannot read the invites table', 'select * from staff_invites', 'permission denied for table staff_invites');
reset role;

-- Staff of the test stall.
set role authenticated; set request.jwt.claim.sub = :STAFF_T;
select create_stall_invite() as random_code \gset
select chk('a random code is 10 valid characters', :'random_code' ~ '^[A-HJ-NP-Z2-9]{10}$');
select create_stall_invite('tst-abc 2345') as custom_code \gset
select chk('a chosen code is upper-cased without spaces or dashes', :'custom_code' = 'TSTABC2345');
select t('a code with O is refused', 'select create_stall_invite(''TSTOOO2345'')', 'invalid_invite_format');
select t('a code with 0 or 1 is refused', 'select create_stall_invite(''TSTABC2310'')', 'invalid_invite_format');
select t('a short code is refused', 'select create_stall_invite(''ABC234'')', 'invalid_invite_format');
select t('the same code twice is refused', 'select create_stall_invite(''TSTABC2345'')', 'invite_taken');
select chk('staff see their stall''s codes', (select count(*) = 2 from list_stall_invites() where code in (:'random_code', :'custom_code')));
reset role;

-- Staff of another stall see and change nothing of the test stall's.
set role authenticated; set request.jwt.claim.sub = :STAFF_A;
select chk('staff of stall A do not see stall T codes', (select count(*) = 0 from list_stall_invites() where code = :'custom_code'));
select t('staff of stall A cannot turn off stall T codes', format('select revoke_stall_invite(%L)', :'custom_code'), 'invite_not_found');
select t('a code taken by another stall is refused', format('select create_stall_invite(%L)', :'custom_code'), 'invite_taken');
reset role;

-- A new staff member joins with the chosen code, typed loosely.
set role authenticated; set request.jwt.claim.sub = :STUDENT2;
select t('joining with a code typed with spaces works', 'select join_stall('' tstabc 2345 '')');
reset role;
select chk('the new staff member is linked to the right stall', (select role = 'staff' and stall_id = :T from profiles where id = :STUDENT2));
-- Put them back so later tests see two students.
update profiles set role = 'student', stall_id = null where id = :STUDENT2;

-- Turning a code off.
set role authenticated; set request.jwt.claim.sub = :STAFF_T;
select t('staff turn off their own code', format('select revoke_stall_invite(%L)', lower(:'custom_code')));
select chk('a turned-off code leaves the list', (select count(*) = 0 from list_stall_invites() where code = :'custom_code'));
select t('turning it off again', format('select revoke_stall_invite(%L)', :'custom_code'), 'invite_not_found');
select t('a turned-off code cannot be created again', format('select create_stall_invite(%L)', :'custom_code'), 'invite_taken');
reset role;
set role authenticated; set request.jwt.claim.sub = :STUDENT2;
select t('nobody can join with a turned-off code', format('select join_stall(%L)', :'custom_code'), 'invalid_invite');
reset role;

-- At most 20 active codes per stall.
set role authenticated; set request.jwt.claim.sub = :STAFF_T;
select count(create_stall_invite()) from generate_series(1, 19) \gset
select t('a 21st active code is refused', 'select create_stall_invite()', 'too_many_invites');
reset role;

-- Dashboard helper (runs as the database owner here).
select chk('the admin helper makes a code for a stall by name', create_stall_invite_as_admin('khao man gai corner', 'KMGNEW2345') = 'KMGNEW2345');
select chk('that code belongs to the named stall', (select stall_id = :KMG from staff_invites where code = 'KMGNEW2345'));
select t('the admin helper needs a real stall', 'select create_stall_invite_as_admin(''No Such Stall'')', 'stall_not_found');
