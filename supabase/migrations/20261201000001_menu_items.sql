-- qGo · Phase 2: menu items, plus live updates for stalls and menus.

-- ---------------------------------------------------------------- menu_items
create table public.menu_items (
  id          uuid primary key default gen_random_uuid(),
  stall_id    uuid not null references public.stalls (id) on delete cascade,
  name        text not null check (char_length(name) between 1 and 60),
  description text check (char_length(description) <= 200),
  -- Prices are whole satang (฿1 = 100) so money never touches floats.
  price_cents int not null check (price_cents between 0 and 1000000),
  category    text not null default 'Mains'
              check (char_length(category) between 1 and 30),
  available   boolean not null default true,
  sort_order  int not null default 0,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create index menu_items_stall_idx
  on public.menu_items (stall_id, category, sort_order);

create trigger menu_items_touch before update on public.menu_items
  for each row execute function public.touch_updated_at();

-- ---------------------------------------------------------------- RLS
alter table public.menu_items enable row level security;

create policy "menu items readable by signed-in users"
  on public.menu_items for select to authenticated using (true);

-- Staff may flip `available` on their own stall's items, nothing else.
create policy "staff update own stall menu"
  on public.menu_items for update to authenticated
  using (stall_id = (select public.my_stall_id()))
  with check (stall_id = (select public.my_stall_id()));

-- Column-level lock: names, prices and stall_id are managed in the dashboard.
revoke insert, update, delete on public.menu_items from anon, authenticated;
grant update (available) on public.menu_items to authenticated;

-- ---------------------------------------------------------------- realtime
-- Students see "Sold out" and "Not taking orders" the moment staff flip them.
alter publication supabase_realtime add table public.stalls;
alter publication supabase_realtime add table public.menu_items;
