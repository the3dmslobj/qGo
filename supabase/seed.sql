-- qGo demo data. Safe to re-run: it wipes and recreates the demo stalls.
-- Phase 1 seeds stalls + one staff invite code per stall.
-- Phase 3 extends this file with menu items and today's slots.

delete from public.stalls
where id in (
  '11111111-1111-4111-8111-111111111111',
  '22222222-2222-4222-8222-222222222222',
  '33333333-3333-4333-8333-333333333333',
  '44444444-4444-4444-8444-444444444444'
);

insert into public.stalls
  (id, name, description, open_from, open_until, prep_minutes, slot_capacity, sort_order)
values
  ('11111111-1111-4111-8111-111111111111', 'Khao Man Gai Corner',
   'Hainanese chicken rice, soup on the side', '10:00', '15:00', 8, 10, 1),
  ('22222222-2222-4222-8222-222222222222', 'Noodle Bar',
   'Boat noodles, tom yum and dry egg noodles', '10:30', '14:30', 10, 8, 2),
  ('33333333-3333-4333-8333-333333333333', 'Krapow & Rice',
   'Made-to-order stir fries over jasmine rice', '10:30', '14:00', 12, 6, 3),
  ('44444444-4444-4444-8444-444444444444', 'Cha Yen Drinks',
   'Thai milk tea, coffee and fruit smoothies', '08:00', '16:00', 4, 12, 4);

-- One invite per stall. Codes are random each run; read them back below.
insert into public.staff_invites (code, stall_id)
select public.generate_invite_code(), id
from public.stalls
where id in (
  '11111111-1111-4111-8111-111111111111',
  '22222222-2222-4222-8222-222222222222',
  '33333333-3333-4333-8333-333333333333',
  '44444444-4444-4444-8444-444444444444'
);

-- Print the codes so you can hand them to staff testers.
select s.name as stall, i.code as invite_code
from public.staff_invites i
join public.stalls s on s.id = i.stall_id
where not i.revoked
order by s.sort_order;
