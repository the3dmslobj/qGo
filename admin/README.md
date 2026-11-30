# qGo Admin

Web dashboard for canteen admins: create stalls, edit hours and order
letters, manage menus and invite codes, and see or remove staff.

Live: **https://qgo-admin.vercel.app** (Vercel project `qgo-admin`).

## Who can use it

Anyone can open the page, but only accounts listed in the `admins` table can
do anything. Sign in with the same email and password as the app. The first
time, the dashboard shows the one line of SQL to run in the Supabase SQL
Editor to make that account an admin:

```sql
insert into public.admins (user_id)
select id from auth.users where email = 'you@example.com';
```

Every action goes through `admin_*` database functions
(`supabase/migrations/20261206000001_admin.sql`) that check the admins table
first. The page only uses the public publishable key, the same as the app.

## Develop

```bash
cd admin
cp .env.example .env.local     # fill in the Supabase URL and publishable key
npm install
npm run dev                    # http://localhost:5173
npm test                       # helper tests (vitest)
npm run build                  # typecheck + production build
```

## Deploy

```bash
cd admin
vercel deploy --prod
```

`VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` are set as Vercel
environment variables (Production).
