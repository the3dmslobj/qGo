-- qGo demo data. Safe to re-run, even after people have joined as staff.
-- Seeds the demo stalls, about 6 menu items per stall and one staff invite
-- code per stall, plus today's and tomorrow's pickup slots.
--
-- Stalls are updated in place (never deleted), so staff stay linked to their
-- stall. Menus are replaced and invite codes are regenerated on every run.

insert into public.stalls
  (id, name, description, open_from, open_until, prep_minutes, slot_capacity,
   sort_order, order_prefix)
values
  ('11111111-1111-4111-8111-111111111111', 'Khao Man Gai Corner',
   'Hainanese chicken rice, soup on the side', '10:00', '15:00', 8, 10, 1, 'A'),
  ('22222222-2222-4222-8222-222222222222', 'Noodle Bar',
   'Boat noodles, tom yum and dry egg noodles', '10:30', '14:30', 10, 8, 2, 'B'),
  ('33333333-3333-4333-8333-333333333333', 'Krapow & Rice',
   'Made-to-order stir fries over jasmine rice', '10:30', '14:00', 12, 6, 3, 'C'),
  ('44444444-4444-4444-8444-444444444444', 'Cha Yen Drinks',
   'Thai milk tea, coffee and fruit smoothies', '08:00', '16:00', 4, 12, 4, 'D')
on conflict (id) do update set
  name          = excluded.name,
  description   = excluded.description,
  open_from     = excluded.open_from,
  open_until    = excluded.open_until,
  prep_minutes  = excluded.prep_minutes,
  slot_capacity = excluded.slot_capacity,
  sort_order    = excluded.sort_order,
  order_prefix  = excluded.order_prefix,
  paused        = false;

delete from public.menu_items
where stall_id in (
  '11111111-1111-4111-8111-111111111111',
  '22222222-2222-4222-8222-222222222222',
  '33333333-3333-4333-8333-333333333333',
  '44444444-4444-4444-8444-444444444444'
);

-- Menu items. Prices are in satang (฿45 = 4500).
insert into public.menu_items
  (stall_id, category, name, description, price_cents, available, sort_order)
values
  -- Khao Man Gai Corner
  ('11111111-1111-4111-8111-111111111111', 'Rice', 'Khao Man Gai',
   'Steamed chicken over garlic rice, ginger-soy sauce', 4500, true, 1),
  ('11111111-1111-4111-8111-111111111111', 'Rice', 'Fried Chicken Rice',
   'Crispy chicken thigh, sweet chilli sauce', 5000, true, 2),
  ('11111111-1111-4111-8111-111111111111', 'Rice', 'Mixed Chicken Rice',
   'Half steamed, half fried', 5500, true, 3),
  ('11111111-1111-4111-8111-111111111111', 'Rice', 'Extra Large Khao Man Gai',
   'More chicken, more rice', 6500, false, 4),
  ('11111111-1111-4111-8111-111111111111', 'Sides', 'Chicken Liver & Blood',
   null, 2000, true, 5),
  ('11111111-1111-4111-8111-111111111111', 'Sides', 'Clear Winter Melon Soup',
   null, 1500, true, 6),

  -- Noodle Bar
  ('22222222-2222-4222-8222-222222222222', 'Noodles', 'Boat Noodles (Pork)',
   'Rich dark broth, thin rice noodles', 4000, true, 1),
  ('22222222-2222-4222-8222-222222222222', 'Noodles', 'Tom Yum Noodles',
   'Hot and sour, minced pork, crushed peanuts', 5000, true, 2),
  ('22222222-2222-4222-8222-222222222222', 'Noodles', 'Dry Egg Noodles',
   'Barbecue pork and wontons, soup on the side', 5000, true, 3),
  ('22222222-2222-4222-8222-222222222222', 'Noodles', 'Yen Ta Fo',
   'Pink broth, fish balls, morning glory', 5000, true, 4),
  ('22222222-2222-4222-8222-222222222222', 'Extras', 'Extra Wontons (4)',
   null, 2000, true, 5),
  ('22222222-2222-4222-8222-222222222222', 'Extras', 'Pork Cracklings',
   null, 1500, true, 6),

  -- Krapow & Rice
  ('33333333-3333-4333-8333-333333333333', 'Stir fries', 'Pad Krapow Moo Sab',
   'Minced pork, holy basil, chilli, over rice', 5000, true, 1),
  ('33333333-3333-4333-8333-333333333333', 'Stir fries', 'Pad Krapow Gai',
   'Minced chicken, holy basil, chilli, over rice', 5000, true, 2),
  ('33333333-3333-4333-8333-333333333333', 'Stir fries', 'Garlic Pepper Pork',
   'Crispy garlic, black pepper, over rice', 5500, true, 3),
  ('33333333-3333-4333-8333-333333333333', 'Stir fries', 'Cashew Chicken',
   'Dried chilli, onion, cashew nuts, over rice', 6000, true, 4),
  ('33333333-3333-4333-8333-333333333333', 'Add-ons', 'Fried Egg (Kai Dao)',
   'Crispy edges, runny yolk', 1000, true, 5),
  ('33333333-3333-4333-8333-333333333333', 'Add-ons', 'Extra Rice',
   null, 1000, true, 6),

  -- Cha Yen Drinks
  ('44444444-4444-4444-8444-444444444444', 'Tea', 'Thai Milk Tea (Cha Yen)',
   'Iced, sweet, with evaporated milk', 3500, true, 1),
  ('44444444-4444-4444-8444-444444444444', 'Tea', 'Thai Green Milk Tea',
   'Iced, sweet, fragrant', 3500, true, 2),
  ('44444444-4444-4444-8444-444444444444', 'Tea', 'Iced Lemon Tea',
   'Fresh lime, lightly sweet', 3000, true, 3),
  ('44444444-4444-4444-8444-444444444444', 'Coffee', 'Iced Black Coffee (Oliang)',
   'Traditional Thai coffee', 3500, true, 4),
  ('44444444-4444-4444-8444-444444444444', 'Coffee', 'Iced Latte',
   null, 4500, true, 5),
  ('44444444-4444-4444-8444-444444444444', 'Smoothies', 'Mango Smoothie',
   'Fresh mango, no added sugar on request', 5000, true, 6);

-- One invite per stall. Codes are random each run; read them back below.
delete from public.staff_invites
where stall_id in (
  '11111111-1111-4111-8111-111111111111',
  '22222222-2222-4222-8222-222222222222',
  '33333333-3333-4333-8333-333333333333',
  '44444444-4444-4444-8444-444444444444'
);

insert into public.staff_invites (code, stall_id)
select public.generate_invite_code(), id
from public.stalls
where id in (
  '11111111-1111-4111-8111-111111111111',
  '22222222-2222-4222-8222-222222222222',
  '33333333-3333-4333-8333-333333333333',
  '44444444-4444-4444-8444-444444444444'
);

-- Pickup slots for today and tomorrow. Existing slots and bookings are kept.
select public.ensure_slots(public.canteen_today());
select public.ensure_slots(public.canteen_today() + 1);

-- Print the codes so you can hand them to staff testers.
select s.name as stall, i.code as invite_code
from public.staff_invites i
join public.stalls s on s.id = i.stall_id
where not i.revoked
order by s.sort_order;
