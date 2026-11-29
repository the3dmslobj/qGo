-- Phase 2: menu_items security rules.
\pset tuples_only on
\pset format unaligned

select chk('seed: 6 menu items per demo stall',
  (select bool_and(n = 6) from (
     select count(*) n from menu_items
      where stall_id::text like '1111%' or stall_id::text like '2222%'
         or stall_id::text like '3333%' or stall_id::text like '4444%'
      group by stall_id) x));
select chk('stalls and menu_items are in the realtime publication',
  (select count(*) = 2 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and tablename in ('stalls', 'menu_items')));

set role authenticated;
set request.jwt.claim.sub = 'aaaaaaaa-0000-4000-8000-000000000001';
select chk('student can read menus', (select count(*) > 0 from menu_items));
update menu_items set available = false where name = 'Khao Man Gai';
select chk('student update changes nothing',
  (select available from menu_items where name = 'Khao Man Gai'));
select t('student cannot change prices',
  'update menu_items set price_cents = 1', 'permission denied for table menu_items');
select t('student cannot add items',
  'insert into menu_items (stall_id, name, price_cents) values (''11111111-1111-4111-8111-111111111111'', ''x'', 1)',
  'permission denied for table menu_items');
select t('student cannot delete items',
  'delete from menu_items', 'permission denied for table menu_items');
reset role;

set role authenticated;
set request.jwt.claim.sub = 'aaaaaaaa-0000-4000-8000-000000000003';
update menu_items set available = false where name = 'Khao Man Gai';
update menu_items set available = false where name = 'Tom Yum Noodles';
select t('staff cannot change prices',
  'update menu_items set price_cents = 1 where name = ''Khao Man Gai''',
  'permission denied for table menu_items');
select t('staff cannot move items to another stall',
  'update menu_items set stall_id = ''22222222-2222-4222-8222-222222222222''',
  'permission denied for table menu_items');
reset role;
select chk('staff can mark own stall''s item sold out',
  (select not available from menu_items where name = 'Khao Man Gai'));
select chk('staff cannot touch another stall''s items',
  (select available from menu_items where name = 'Tom Yum Noodles'));
update menu_items set available = true where name = 'Khao Man Gai';

set role anon;
select chk('anon sees no menu items', (select count(*) = 0 from menu_items));
reset role;
