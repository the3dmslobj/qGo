# qGo build phases

qGo is built in phases. Each phase ends with a review stop: `flutter analyze`
must report no issues, all tests must pass, and you run the app before the next
phase starts. Your manual setup steps for each phase are in
[SETUP.md](SETUP.md).

| Phase | What it delivers | Status |
|---|---|---|
| [1](#phase-1--setup-theme-router-auth-and-roles) | Setup, theme, router, sign-in, roles | ✅ Done |
| [2](#phase-2--stalls-menu-and-cart) | Stalls list, menu, cart | ✅ Done |
| [3](#phase-3--slots-ordering-and-security) | Slots, ordering in one safe step, security rules, seed data | ✅ Done |
| [4](#phase-4--staff-order-board) | Staff order board (live) | ✅ Done |
| [5](#phase-5--live-tracker-qr-and-push-notifications) | Live tracker, QR code, push notifications | ✅ Done |
| [6](#phase-6--handover-late-pickup-and-polish) | QR handover, late pickup, edge cases, polish | ✅ Done |
| [7](#phase-7-optional--promptpay-and-truemoney) | PromptPay / TrueMoney payments | Skipped |

**Rules that apply to every phase**

- Feature folders split into `data/` (repositories), `domain/` (immutable
  models and pure logic) and `presentation/` (screens, widgets, providers).
- Every screen has loading, empty and error states, built from the shared
  widgets in `lib/core/widgets/state_views.dart`.
- Status tones and labels come from one place (`lib/core/theme`), so
  students and staff always see the same "Ready" chip.
- **Look ("cobalt Midnight"):** one flat cobalt brand colour (`#1F3FBF`) on
  clean white or ink surfaces, Instrument Serif for big moments with Plus
  Jakarta Sans for text, Phosphor icons, pill buttons and a floating pill
  navigation. Small green / amber / red dots and chips for status, always
  with a label. Design: `docs/superpowers/specs/2026-11-30-premium-ui-design.md`.
- Tap targets are at least 48dp (64dp on the staff board). Text meets WCAG AA
  contrast in light and dark mode.
- Anything involving money, capacity or roles is enforced **in the database**
  (SQL functions and Row Level Security), never only in the app.
- No secrets are ever committed.

---

## Phase 1 · Setup, theme, router, auth and roles

**Status:** ✅ Done.

**Goal:** a running app where you can sign in and land in the right area for
your role.

### Built
- **Project:** Flutter 3.50 for Android and iOS, Material 3 (`material_ui`),
  Riverpod 3 with code generation, go_router 18, freezed models.
- **Theme** (`lib/core/theme`):
  - Indigo brand colour, chosen so it never competes with status colours.
  - Status palette for light and dark mode: green = ready/success,
    amber = preparing/busy, red = full/error.
  - *Since redesigned (after Phase 6):* first a monochrome pass, then the
    cobalt "Midnight" design: cobalt brand colour, Instrument Serif + Plus
    Jakarta Sans, Phosphor icons, small green / amber / red status colours.
  - Spacing, radius and tap-target tokens.
  - Light / dark / system setting, remembered between launches.
- **Router with role guard** (`lib/core/router`):
  - Students can only reach `/s/...`, staff only `/staff/...`.
  - The redirect decision is a pure function with its own tests.
- **Sign-in:**
  - Email/password and native Google sign-in.
  - Create-account mode and the "check your email" notice.
  - A cancelled Google sheet is ignored quietly.
  - Error messages are written for people, not developers.
- **Staff invite codes:** Profile → *Join as stall staff* → enter a 10-character
  code. The app then switches to the staff area by itself.
- **Profile:** name, email, role chip, theme picker, sign out (with a
  confirmation).
- **App shells:** bottom navigation for students (Stalls / Orders / Profile)
  and staff (Board / Menu / Capacity / Profile). The tabs for later phases
  show a "Coming in phase N" placeholder.
- **Missing config screen:** if the app is started without `env.json`, it
  explains what to do instead of crashing.

### Database (`supabase/migrations/…_auth_profiles.sql`)
- **Tables:** `stalls`, `profiles`, `staff_invites`.
- **Sign-up trigger:** every new account gets a `student` profile.
- **`join_stall(code)`:** the *only* way to become staff.
- **Security:**
  - You can read and edit only your own profile, and only your name and push
    token.
  - Nobody can change their own `role` or `stall_id`.
  - Invite codes can't be read by any app user.
- **Seed:** 4 demo stalls and one invite code per stall.

### Tests (33 passing)
- Role redirect guard: every role × route combination, including `/s`
  vs `/staff` prefix confusion.
- Form validators.
- Error-message mapping, including offline errors on web and mobile.
- Sign-in widget tests: form validation, create-account mode, errors staying on
  their own field, 48dp targets, accessibility guidelines in light and dark
  mode.
- Security rules were also checked by hand against a local Postgres: 12
  checks, all passing.

### Found by running the app (fixed)
1. With no connection, the error banner showed raw text
   (`ClientException: Failed to fetch…`). It now shows the friendly offline
   message.
2. Switching to *Create account* after a failed sign-in moved the error
   messages onto the wrong fields. Fixed with stable field keys.

### Review checklist
- [ ] Run without `env.json` → the "qGo isn't configured" screen appears.
- [ ] Create an email account → you land on **Stalls** (student area).
- [ ] Wrong password → "That email and password don't match."
- [ ] Airplane mode, then sign in → the offline message appears.
- [ ] Profile → Join as stall staff → a wrong code shows a clear error.
- [ ] A code from `seed.sql` → the app moves to the **Board** (staff area).
- [ ] Switch light / dark / system: the choice is remembered after a restart.
- [ ] Google sign-in works on Android and iOS (after setup step 6).

---

## Phase 2 · Stalls, menu and cart

**Status:** ✅ Done.

**Goal:** a student can browse stalls and build a cart.

### Screens
- **Home (Stalls):**
  - One card per stall: name, short description, **live load badge**, and
    "Earliest pickup 12:40".
  - Paused stalls show "Not taking orders" and can't be opened for ordering.
  - Closed stalls show their opening time.
  - Pull to refresh. Skeleton loading. Empty state ("No stalls open right
    now"). Error state with retry.
- **Stall menu:**
  - Items grouped by category, with prices in ฿.
  - Sold-out items are greyed out, show a "Sold out" label, and can't be added.
  - Quantity stepper with 48dp targets.
  - A **sticky cart bar** at the bottom: "3 items · ฿135 · View cart".
- **Cart:**
  - Line items, quantity changes, swipe or button to remove, total.
  - A note field (for example "no chilli"), up to 120 characters.
  - The slot picker and "Place order" arrive in Phase 3.

### Business rules
- **One stall per cart.** Adding from another stall asks: "Start a new cart?
  Your Noodle Bar cart will be cleared."
- **Load badge,** based on the share of the next hour's slots that are still
  open:

  | Open share | Badge | Tone |
  |---|---|---|
  | more than 50% | Quiet | success (green dot) |
  | 20 to 50% | Busy | warning (amber dot) |
  | under 20% | Very busy | danger (red dot) |

  Until slots exist (Phase 3), the badge uses the stall's settings only.
- **Item sold out while it's in the cart:** the cart marks it and blocks
  checkout until it's removed.

### Data
- New tables: `menu_items` (stall_id, name, description, price_cents,
  category, available, sort_order). Students can read them; only staff of
  that stall can change `available`.
- Repositories: `StallRepository`, `MenuRepository` (live streams).
- Models: `Stall`, `MenuItem`, `Cart`, `CartLine` (immutable).
- The seed gets about 6 menu items per stall.

### Tests
- `Cart` logic: add, increment, remove, total, one-stall rule.
- **Cart widget test:** add items → the cart bar updates → change quantity →
  the total updates → remove the last item → the empty state appears.
- Load-badge thresholds.

### Built
- **Stalls** (`lib/features/stalls`): live list from Supabase Realtime, so a
  stall pausing shows up without a refresh. Skeleton cards while loading,
  pull to refresh, empty and error states.
- **Availability rules** (`stall_availability.dart`, pure and unit-tested):
  - Earliest pickup = now + prep time, rounded up to the 10-minute slot grid
    that starts at `open_from`.
  - Before opening: "Closed · Opens 10:30". After closing, or when no slot
    is left today: "Opens tomorrow 10:30". Closed hours win over paused.
  - Load badge thresholds as in the table above. Until slots exist every
    slot counts as open, so open stalls show **Quiet**.
- **Stall menu:** categories in `sort_order`, sold-out items greyed with a
  "Sold out" label and no add button. A paused or closed stall still shows
  its menu, with ordering turned off and a note explaining why.
- **Cart** (`lib/features/cart`): one stall per cart with the "Start a new
  cart?" prompt, quantity stepper (max 20 per item), swipe or **Remove** with
  **Undo**, a 120-character note, and the sticky cart bar on the stalls and
  menu screens.
- **Live cart:** each line re-syncs with the stall's live menu. An item that
  sells out while in the cart is flagged and blocks checkout; so does a stall
  that pauses or closes. "Choose pickup time" stays disabled until Phase 3.
- The cart lives in memory for the session and resets when a different user
  signs in.

### Database (`supabase/migrations/…_menu_items.sql`)
- `menu_items` with prices in whole satang.
- Signed-in users can read menus. Staff can update **only** `available`,
  and only on their own stall (column grant plus row policy).
- `stalls` and `menu_items` added to the Realtime publication.
- Seed: 6 items per stall. *Extra Large Khao Man Gai* is sold out, for
  testing.
- **Fixed:** re-running `seed.sql` failed once anyone had joined as staff
  (deleting a stall cleared their `stall_id`). Stalls are now updated in
  place.

### Tests (102 passing in total)
- Cart logic: add, increment, cap, remove, total, one-stall rule, note cap,
  sold-out sync, live price sync.
- Load-badge thresholds (including exactly 50% and 20%), earliest pickup
  rounding, open / paused / closed / opens tomorrow.
- Model parsing, category grouping, baht formatting, clock times.
- Widget tests: stalls screen states, menu screen (sold out, paused, the
  new-cart prompt), and the full cart flow from the spec, plus undo, sold out
  while in the cart and the note limit.
- Contrast and tap-target guidelines in light and dark mode.
- Security rules checked against a local Postgres: 10 checks, all passing.

### Review checklist
- [ ] Stalls show badges and earliest pickup. A paused stall can't be ordered
      from.
- [ ] A sold-out item can't be added.
- [ ] The cart bar total is correct. Adding from a second stall asks first.
- [ ] Every screen has loading, empty and error states (try airplane mode).

---

## Phase 3 · Slots, ordering and security

**Status:** ✅ Done.

**Goal:** a student can pick a 10-minute slot and place an order, and two
students can never take the same last place.

### Screens
- **Slot picker** (in the cart):
  - Chips for each 10-minute slot: "12:40 · 3 left".
  - Full slots are disabled and labelled "Full".
  - Slots sooner than the stall's prep time are hidden.
  - The earliest available slot is pre-selected.
- **Order confirmation:**
  - Summary, slot, note and total.
  - "Pay at pickup" badge.
  - Order number (for example **#A042**).

### Business rules
- **Slots:** 10 minutes long, from the stall's `open_from` to `open_until`.
  Each slot's capacity is the stall's `slot_capacity`.
- **Earliest ready time:** the first slot that starts at least `prep_minutes`
  from now and still has room.
- **Booking in one safe step:** the `place_order()` SQL function:
  1. Locks the slot row.
  2. Rejects the order if the stall is paused or closed, the slot is full, or
     an item is sold out.
  3. **Recalculates prices from the menu,** ignoring prices sent by the app.
  4. Creates the order and its items, then `booked += 1`.

  All of this happens as one transaction.
- **Order statuses:** placed → accepted → preparing → ready → collected. Exits:
  cancelled, no_show. Cancelling gives the slot place back.
- **Errors use clear wording:** "That slot just filled up. Pick another
  time." (the slot picker refreshes), "Noodle Bar has paused orders.",
  "Khao Man Gai sold out while you were ordering."

### Data
- New tables:
  - `slots` (stall_id, slot_time, capacity, booked). `booked` can never go
    above `capacity`.
  - `orders` (order_no, user_id, stall_id, slot_id, slot_time, status, note,
    total_cents, qr_token, ready_at, delay_minutes,
    **payment_method, payment_status**, timestamps).
  - `order_items` (with the price saved at the time of ordering).
- SQL functions:
  - `place_order`
  - `ensure_slots(date)`, run daily by `pg_cron`.
- Security rules:
  - Students can read only their own orders.
  - Nobody writes orders directly: every change goes through the SQL
    functions.
- `payment_method` defaults to `pay_at_pickup`. The columns exist now so
  Phase 7 doesn't need to change the database again.

### Tests
- **Unit tests:** slot math (slot generation, hours, prep cut-off), the
  earliest-ready-time rule, which status changes are allowed.
- **SQL tests:**
  - Two simultaneous bookings for the last place → exactly one succeeds.
  - Paused stall → rejected.
  - A tampered price in the app → ignored.
  - A student can't read another student's order.

### Built
- **Database** (`supabase/migrations/…_slots_orders.sql`):
  - `slots`, `orders`, `order_items`, plus a per-stall daily counter for
    order numbers (`#A001`, letters A to D from `stalls.order_prefix`).
  - `place_order()` locks the stall and the slot, rejects paused or closed
    stalls, full or too-soon slots and sold-out items, prices the order from
    the menu, then creates it and books the slot, all in one transaction.
  - **No duplicate orders on retry:** the app sends a request id once per
    checkout; repeating it returns the same order (pulled forward from
    Phase 6).
  - `cancel_order()` for students while "placed", giving the place back.
    The button arrives in Phase 6.
  - `order_transition_allowed()` holds the status rules Phase 4 will use.
  - Slots are made by `ensure_slots(date)` on a daily `pg_cron` job, and by
    `ensure_today_slots()` from the app as a fallback.
- **Stalls:** "Earliest pickup" is now the first slot with room, the badge
  uses how full the next hour really is, and a new red **Full today** state
  appears when every remaining slot is booked.
- **Cart:** slot chips ("12:40 · 3 left", "Full"), the earliest open slot
  pre-selected, **Place order · ฿105** with "Pay at pickup", clear errors,
  and a fall-back to the next open slot when the chosen one fills up.
- **Order confirmation** (`/s/orders/:id`): large order number, pickup time,
  stall, "Pay at pickup", status, items, note and total.

### Tests
- **Flutter (164 passing in total):** slot rules (prep cut-off,
  earliest open slot, fallback when full, next-hour share), slot-based badges
  and "Full today", status transitions, order parsing, error copy, the
  place-order controller (request id reuse, double tap), checkout and
  confirmation widget tests.
- **Database** (`supabase/tests/local/run.sh`, 60 checks): slot
  generation, every rejection above, a tampered price ignored, idempotent
  retries, cancel rules, a student can't read another student's order, no
  direct writes, and **two sessions racing for the last place: exactly one
  succeeds**.

### Review checklist
- [ ] Full slots are disabled. The earliest slot respects prep time.
- [ ] Place an order → the confirmation shows the order number and
      "Pay at pickup".
- [ ] Fill a slot from two phones → the second one gets the "slot just filled"
      message.
- [ ] Pause a stall in the dashboard → ordering is blocked with a clear
      message.

---

## Phase 4 · Staff order board

**Status:** ✅ Done.

**Goal:** staff manage their stall's orders live, quickly, with busy hands.

### Screens
- **Order board:**
  - Three columns: **New / Preparing / Ready**. On a phone they become
    swipeable tabs with counts. On a tablet they show side by side.
  - Cards show the order number, slot time, items and note, plus a
    countdown to the slot.
  - **64dp action buttons.**
  - New orders play a sound and vibrate, and flash briefly.
  - A "Reconnecting…" banner appears if the live connection drops.
- **Order detail:**
  - One-tap status buttons (Accept → Start preparing → Mark ready).
  - **"Delay order"** (+5 / +10 / +15 minutes), which notifies the student.
  - Cancel, with a reason.
- **Menu control:** a sold-out switch for each item, which updates students'
  menus instantly.
- **Capacity settings:**
  - Orders per slot (stepper).
  - Prep time.
  - **Pause orders** switch, with a confirmation and a banner across the board
    while paused.

### Data and security
- Staff can read and update only orders for their own `stall_id`, and only
  through `set_order_status()` and `delay_order()`. Invalid status jumps are
  rejected by the database.
- Staff can update `available` on their own stall's menu items, and
  `paused`, `prep_minutes` and `slot_capacity` on their own stall.
- Staff can see the display name of students who ordered from their stall,
  and nothing else about them.

### Tests
- Status changes: allowed and blocked jumps.
- Board grouping and sorting (oldest slot first).
- Widget test: tapping "Mark ready" moves the card to the Ready column.
- SQL test: staff of stall A can't see or update stall B's orders.

### Built
- **Database** (`supabase/migrations/…_staff_board.sql`):
  - `set_order_status()` moves an order of the caller's own stall one step;
    invalid jumps are rejected, `ready_at` is set on Ready, and cancelling
    needs a reason and gives the slot place back.
  - `delay_order()` adds 5, 10 or 15 minutes (120 at most) before Ready.
  - Orders copy the student's display name, so staff see names **without
    any access to profiles**.
  - Staff can update only `paused`, `prep_minutes` and `slot_capacity` on
    their own stall. Changing orders per slot updates future slots, never
    below what's booked.
- **Order board:** New / Preparing / Ready side by side on tablets (720dp
  and up), swipeable tabs with counts on phones. Cards show the number,
  student name, slot time with a countdown ("in 12 min", "5 min late"),
  delays, items, the note and a 64dp action (Accept → Start preparing →
  Mark ready → Hand over). New orders play an alert, vibrate and flash.
  "Reconnecting…" and paused banners.
- **Order detail:** the same action, +5 / +10 / +15 min delays, and cancel
  with a reason.
- **Menu:** sold-out switches that update students' menus live.
- **Capacity:** pause orders (with confirmation), orders per slot (1-100)
  and prep time (0-120, steps of 5).
- **Hand over** (Ready → Collected) is a button for now; Phase 6 adds QR
  scanning. The student hears about delays by push in Phase 5; until then
  they see the new time when they reopen the order.

### Tests
- **Flutter (238 passing in total):** board grouping, actions, countdown
  and new-order detection; board, detail, menu and capacity widget tests,
  including "Mark ready" moving the card to the Ready column, double-tap
  protection and accessibility in light and dark.
- **Database (102 checks):** staff of one stall can't see or change another
  stall's orders, invalid status jumps, cancel reasons, delay limits, stall
  settings column locks and the slot capacity sync.

### Review checklist
- [ ] Place an order on one phone → it appears on the staff board within
      about a second, with sound.
- [ ] Every status button works with one tap. A delay updates the student.
- [ ] Turning sold out on and off changes the student's menu live.
- [ ] Pause → students can't order. Unpause → they can again.

---

## Phase 5 · Live tracker, QR and push notifications

**Status:** ✅ Done.

**Goal:** the student always knows exactly when their food is ready.

### Screens
- **Live order tracker:**
  - Stepper: **Received → Preparing → Ready**, in the shared status colours.
  - A large **"Ready at 12:42"**, a countdown, and the delay shown clearly
    when staff push the time back.
  - **QR code** plus the order number, shown big for scanning. The screen
    stays awake while the QR is visible.
- **Orders history:**
  - Active orders at the top, past orders below.
  - **One-tap reorder.** Sold-out or removed items are flagged before the
    order goes into the cart.

### Push notifications
- A Firebase project used **only for FCM**. On iOS, FCM delivers through APNs
  using your Apple Developer APNs key.
- The app saves its FCM token to `profiles.fcm_token`. The token refreshes
  and is cleared on sign-out.
- **Flow:**
  1. An order's status changes.
  2. A Supabase database webhook calls the `notify-order` Edge Function.
  3. The function sends the push through FCM.
- **Which pushes:**
  - "Your order is ready" and "Your order is delayed" go to the student.
  - "New order" goes to staff.
- The FCM service-account key is a **Supabase secret**, never in the repo.
- When the app is open, an in-app banner appears instead of a system
  notification.

### Tests
- Countdown formatting and edge cases (past due, delayed).
- Tracker widget test: each status shows the right step and colour.
- Edge Function unit test for building the push message.

### Built
- **Live tracker** (`/s/orders/:id`, replaces the Phase 3 confirmation):
  stepper in the shared status colours, "Ready at 12:42" with a countdown,
  the delay and new time when staff push it back, the QR code and order
  number with the screen kept awake, and cancelled / not collected /
  collected states. Status changes are announced to screen readers.
- **Orders tab:** active orders on top, past below, live. **Reorder** checks
  today's menu, lists sold-out or removed dishes before adding the rest, and
  asks before replacing a cart.
- **Push in the app** (`lib/core/push`): Firebase starts only when its
  values are in `env.json`; otherwise push is off and nothing else changes.
  The token is saved after sign-in, follows refreshes, and is cleared (and
  deleted on the device) before sign-out. Pushes that arrive while the app
  is open show as a banner with **View**; tapping a notification opens the
  tracker or the staff order.
- **`notify-order` Edge Function** (`supabase/functions/notify-order`):
  called by a database webhook on `orders` with a shared secret. New order →
  staff of the stall; ready, delayed, cancelled → the student. Signs its own
  FCM HTTP v1 token from the service account, removes dead tokens, never
  logs full tokens or secrets.
- Firebase settings come from `env.json` rather than `flutterfire
  configure`, so the app builds without a Firebase project.
- A student cancelling their own order gets no push (they did it).

### Tests
- **Flutter (313 passing in total):** countdown and stepper rules, reorder
  plan, tracker (each status's step and colour, live updates, delay, QR and
  wakelock, accessibility), order history and every reorder path, push token
  sync, the in-app banner and notification taps.
- **Edge Function (51 Deno tests):** which pushes go to whom, Bangkok times
  across midnight, JWT signing and token caching, the FCM v1 request body,
  dead-token handling, secret check and payload validation.
- **Database:** 102 checks, unchanged.

### Review checklist
- [ ] The tracker updates live as staff tap through statuses.
- [ ] A push arrives with the app **closed**, on both Android and iOS.
- [ ] A delay updates the "Ready at" time and sends a push.
- [ ] Reorder works, and flags sold-out items.

---

## Phase 6 · Handover, late pickup and polish

**Status:** ✅ Done.

**Goal:** the full loop works, and the rough edges are gone.

### Features
- **Scan to hand over (staff):**
  - A camera scanner (`mobile_scanner`) reads the student's QR, and
    `collect_order()` marks the order collected.
  - Clear results: ✅ "Collected #A042", "This order is for another stall",
    "Already collected", "Not ready yet".
  - Typing in the order number is a fallback if the camera is denied or not
    working.
- **Late pickup:**
  - If a Ready order isn't collected within **15 minutes**, it gets a red
    **"Late"** badge on the board and tracker.
  - Staff can mark it **No-show**.
  - The time is worked out from `ready_at`, so no server job is needed.
- **Student cancel:** allowed only while the order is still "placed". The slot
  place is given back.

### Edge cases to cover
- No connection or a dropped live connection: a banner, automatic reconnect,
  and no duplicate orders on retry.
- Tapping "Place order" twice creates only one order.
- The session expires mid-order.
- The stall pauses, or an item sells out, while the student is checking out.
- Closing time passes while the student is choosing a slot.
- Camera permission is denied.
- An empty canteen (no stalls) and an empty order history.
- Very long names and notes, and large system font sizes.

### Polish
- An accessibility pass on every screen: semantic labels, focus order, large
  text, screen reader announcements for status changes.
- Consistent motion, haptics on key actions, an app icon and splash screen.
- Portfolio screenshots in light and dark mode.

### Built
- **`collect_order()`** (migration `20261204000001_handover_late.sql`):
  staff-only. Finds the order by QR token, or by today's order number at the
  staff member's stall (`#` and case ignored), and marks it collected.
  Raises stable codes (`other_stall`, `already_collected`, `not_ready`, …)
  with the order number in `detail`, so the app can say "#A042 isn’t ready
  yet". `set_order_status()` now refuses a no-show until 15 minutes after
  `ready_at` (`not_late_yet`).
- **Scan screen** (`/staff/board/scan`, from the board's Scan action):
  camera scanner that ignores repeat reads of the same code for 3 seconds,
  a clear result line that resets after 4 seconds, and a typed order-number
  fallback that takes over when the camera is denied or fails.
- **Late pickup:** worked out in the app from `ready_at`
  (`lib/features/orders/domain/late_pickup.dart`). A red **Late** chip on
  board cards, the staff detail screen, the student tracker and history;
  **No-show** appears only once an order is late.
- **Student cancel:** a cancel button on the tracker while the order is
  "placed", with a confirm step; the slot place is given back.
- **Edge cases:**
  - A dropped live connection keeps the last data on screen under a
    "Reconnecting…" banner (`ReconnectingBody`), then recovers by itself.
  - Retries reuse the same client order id, so a double tap or a retry
    after a timeout never creates a second order.
  - An expired session reads as "Your session expired. Please sign in
    again." instead of a raw error.
  - Pausing, selling out and closing time during checkout show the
    server's reason and keep the cart.
  - Empty canteen and empty order history have their own empty states.
- **Accessibility and large text:** every screen checked at 2× text on a
  360-wide phone, light and dark. Overflows fixed (banners, scan row,
  detail rows, slot chips, board tabs, cart bar, stall card); errors wrap
  instead of ending in "…"; headings, reading order and live regions
  checked; the wordmark keeps its size.
- **Motion and haptics:** the new-order flash respects reduced motion;
  haptics on board actions, new orders, a successful join, and each scan
  result.
- **App icon and splash** (`assets/icon`, drawn by
  `tool/icon/render_icon_test.dart`), light and dark splash.
- **Screenshots** in light and dark (`docs/screenshots`, regenerated with
  `flutter test tool/screenshots`).

### Tests
- **Flutter (441 passing in total):** late-pickup rules, handover and
  cancel error copy, session expiry, the scan screen (success, each
  failure, duplicate reads, typed fallback, camera denied), no-show,
  cancel on the tracker, reconnecting states, reduced motion and haptics,
  plus `test/a11y`: every screen at 2× text in light and dark with
  overflow, tap-target, label and contrast checks, and semantics checks.
- **Database (116 checks):** `collect_order()` by QR and by number, other
  stall, wrong state, not staff, and the 15-minute no-show rule.
- **Edge Function:** 51 Deno tests, unchanged.

### Review checklist
- [ ] Full loop: order → staff prepare → ready push → scan QR → collected.
- [ ] A late order gets flagged, and no-show works.
- [ ] Each edge case above behaves sensibly.
- [ ] `flutter analyze` is clean and all tests pass.

---

## Phase 7 (optional) · PromptPay and TrueMoney

**Status:** Skipped for now. Students pay at pickup; the plan below is
kept in case in-app payment is wanted later.

**Goal:** pay in the app, in **test mode**, using
[Opn Payments (Omise)](https://docs.omise.co/payment-methods/thailand).

- At checkout the student chooses **Pay at pickup** (the default),
  **PromptPay** or **TrueMoney Wallet**.
- **Flow:**
  1. A `create-payment` Edge Function creates the charge with the Opn secret
     key.
  2. The app shows the PromptPay QR, or the TrueMoney phone-number and OTP
     step.
  3. Opn's webhook calls `payment-webhook`, which marks the order
     `payment_status = paid`. The app is never trusted to say "paid".
- **Payment states:** an unpaid order expires and gives its slot place back.
- **Test mode is free.** You mark test charges successful or failed in the
  Opn dashboard.
- **Real money:** taking live payments requires a registered business to pass
  Opn's verification, and Opn charges a fee (1.65% for PromptPay at the time
  of writing).
