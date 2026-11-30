# qGo

Order ahead at the university canteen, pick a pickup slot, and know exactly
when your food is ready.

> **Core idea:** reduce queue anxiety by giving *certainty* ("ready at
> 12:42"), not just speed.

**New here?** Read **[docs/FLUTTER_GUIDE.md](docs/FLUTTER_GUIDE.md)** for how
the app is built in Flutter (widgets, Riverpod, go_router, theming,
accessibility, testing), and **[docs/HOW_IT_WORKS.md](docs/HOW_IT_WORKS.md)**
for the whole system (database, security, order flow, push). Both are online
at **<https://qgo-guide.vercel.app>**.

A Flutter app with two roles in one app:

- **Students** browse stalls, order, choose a 10-minute pickup slot, track
  their order live and show a QR code at pickup.
- **Stall staff** run a live order board, mark items sold out, set capacity,
  pause orders and scan QR codes to hand orders over.

## Stack

| Layer | Choice |
|---|---|
| App | Flutter 3.50, Dart 3.14, Material 3 (`material_ui`) |
| State | Riverpod 3 with code generation |
| Routing | go_router with a role-based redirect guard |
| Backend | Supabase: Auth, Postgres + Row Level Security, Realtime, Edge Functions |
| Push | Firebase Cloud Messaging (FCM only), sent from a Supabase Edge Function |
| QR | `qr_flutter` / `mobile_scanner` |

## Project layout

```
lib/
  core/        config, theme, router, shared widgets, utils, errors
  features/    auth, stalls, slots, cart, orders, staff, profile
               each split into data/ (repositories), domain/ (models),
               presentation/ (screens, widgets, providers)
supabase/
  migrations/  schema, RLS policies, SQL functions
  seed.sql     demo stalls, menus, slots and staff invite codes
  functions/   notify-order Edge Function (push via FCM)
  tests/local/ database tests against a throwaway local Postgres
docs/FLUTTER_GUIDE.md how the Flutter app is built, explained
admin/         web admin dashboard (React + Vite), qgo-admin.vercel.app
docs/HOW_IT_WORKS.md  how the whole system works, explained
docs/PHASES.md what each build phase delivers + review checklists
docs/SETUP.md  every manual setup step
```

## Getting started

See **[docs/SETUP.md](docs/SETUP.md)**. In short:

```bash
cp env.example.json env.json   # fill in your Supabase keys
flutter pub get
dart run build_runner build
flutter run --dart-define-from-file=env.json
```

## Checks

```bash
flutter analyze
flutter test
supabase/tests/local/run.sh   # database rules and ordering, needs local Postgres
deno test --allow-env supabase/functions/notify-order   # push Edge Function
```

## Build phases

Details, scope and review checklists: **[docs/PHASES.md](docs/PHASES.md)**.

- [x] **1.** Setup, theme, router, Supabase, auth + role routing
- [x] **2.** Stalls list, menu, cart
- [x] **3.** Slots, transactional ordering, RLS, seed
- [x] **4.** Staff board (real-time)
- [x] **5.** Live tracker, QR, push notifications
- [x] **6.** QR handover, late pickup, edge cases, polish
- ~~**7.** *(optional)* PromptPay / TrueMoney via Opn, test mode~~ (skipped)
