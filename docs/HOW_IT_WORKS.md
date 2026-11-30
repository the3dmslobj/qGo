# How qGo works

A complete walkthrough of the project: what each part does, how one order
moves through the system, and why it was built this way. Read it top to
bottom once; after that, use the headings to jump to whatever you're asked
about. The [questions section](#13-questions-you-might-be-asked) at the end
has short answers to the things people usually ask.

**Contents**

1. [The idea in one minute](#1-the-idea-in-one-minute)
2. [The big picture](#2-the-big-picture)
3. [Technology: what each tool is for](#3-technology-what-each-tool-is-for)
4. [The database](#4-the-database)
5. [The life of an order](#5-the-life-of-an-order)
6. [Security: who can do what](#6-security-who-can-do-what)
7. [Pickup slots and capacity](#7-pickup-slots-and-capacity)
8. [Real-time updates](#8-real-time-updates)
9. [Push notifications](#9-push-notifications)
10. [Inside the Flutter app](#10-inside-the-flutter-app)
11. [Design and accessibility](#11-design-and-accessibility)
12. [Testing](#12-testing)
13. [Questions you might be asked](#13-questions-you-might-be-asked)
14. [Glossary](#14-glossary)

---

## 1. The idea in one minute

**The problem.** At lunch, university canteen queues are long. Students
waste their break standing in line, and stall staff are swamped all at once.

**The solution.** qGo lets a student order ahead from their phone and pick
a **pickup time slot** (every 10 minutes). Each slot only takes a limited
number of orders, so a stall never gets more than it can cook. The student
watches the order live (Received → Preparing → Ready), gets a notification
when it's ready, and collects it by showing a **QR code** at the counter.

**Two kinds of users, one app.**

| Role | What they do |
|---|---|
| **Student** | Browse stalls and menus, order for a pickup slot, track the order live, show the QR code, cancel before the stall starts, reorder past meals. |
| **Staff** | See a live board of their stall's orders, move each one along (Accept → Preparing → Ready → Collected), scan the student's QR code, delay or cancel orders, mark sold-out dishes, pause orders, set how many orders each slot takes. |

Canteen **admins** use a separate web dashboard (`admin/`, hosted on Vercel)
to add stalls, menus and invite codes; admins are listed in an `admins`
table, apart from the student/staff role.

Everyone signs up as a student. A student becomes staff by entering their
stall's **invite code** (Profile → Join as stall staff). Staff make and turn
off codes for their own stall on the **Capacity** screen; the first staff
member of a new stall gets one from the Supabase dashboard.

Payment is **pay at pickup**. In-app payment (PromptPay / TrueMoney) was
planned as an optional Phase 7 and deliberately skipped; the database already
has the columns for it.

---

## 2. The big picture

```mermaid
flowchart TB
    subgraph Phone["📱 Flutter app"]
        UI[Screens]
    end

    subgraph Supabase["☁️ Supabase"]
        Auth[Auth<br/>sign-in, sessions]
        DB[(Postgres database<br/>tables + SQL functions<br/>+ Row Level Security)]
        RT[Realtime<br/>live changes]
        Hook[Database webhook]
        Fn[Edge Function<br/>notify-order]
        Cron[pg_cron<br/>daily job]
    end

    FCM[Firebase Cloud Messaging]
    APNs[Apple push service]

    UI -- "sign in" --> Auth
    UI -- "read data, call functions<br/>(e.g. place_order)" --> DB
    DB -- "row changed" --> RT
    RT -- "live updates" --> UI
    DB -- "order inserted / updated" --> Hook
    Hook --> Fn
    Fn -- "send push" --> FCM
    FCM -- "Android" --> UI
    FCM --> APNs -- "iPhone" --> UI
    Cron -- "creates tomorrow's slots" --> DB
```

In words:

1. The **app** is the only thing users touch. It never talks to Firebase
   directly except to receive notifications.
2. **Supabase** is the whole backend: login, database, live updates and a
   small server function. There is no separate server to run.
3. All the important rules (capacity, who can change what, valid status
   changes) live **inside the database** as SQL functions and security
   policies, so a modified or buggy app can't break them.
4. When an order changes, the database itself triggers a **webhook**, which
   runs the **`notify-order` function**, which sends the push notification
   through **Firebase Cloud Messaging (FCM)**.

---

## 3. Technology: what each tool is for

### The app

| Tool | What it's for | Why this one |
|---|---|---|
| **Flutter 3.50 / Dart 3.14** | One codebase for Android and iOS. | Builds real native apps for both platforms from one code base; fast to iterate (hot reload). |
| **Material 3** (`material_ui` package) | Buttons, cards, text fields, navigation bar. | Accessible, well-tested widgets; themed to look monochrome. |
| **Riverpod 3** | *State management*: holds data (the cart, the signed-in user, live orders) and rebuilds screens when it changes. | Testable (any piece can be swapped for a fake in tests), no global variables, handles loading/error states. |
| **go_router 18** | Navigation between screens, deep links (e.g. tapping a notification opens one order). | Supports a *redirect guard*: the app decides where you're allowed to be from your login state and role. |
| **freezed + json_serializable** | Generate immutable data classes (`Order`, `Stall`, …) and JSON conversion. | Removes hand-written boilerplate and bugs from copy/equality/JSON code. |
| **supabase_flutter** | Talk to Supabase: auth, queries, function calls, live streams. | Official client. |
| **firebase_messaging** | Receive push notifications. | Standard way to get pushes on Android and iOS. |
| **mobile_scanner** | Camera QR scanner for staff. | Fast, maintained, works on both platforms. |
| **qr_flutter** | Draws the student's QR code. | Simple, no network needed. |
| **wakelock_plus** | Keeps the screen on while the QR code is showing. | So the phone doesn't lock at the counter. |
| **Instrument Serif** + **Plus Jakarta Sans** (fonts) and **Phosphor** (icons) | The look. | Bundled in `assets/fonts`, so they work offline. |

### The backend

| Tool | What it's for |
|---|---|
| **Supabase Auth** | Accounts, email/password and Google sign-in, login sessions (JWT tokens). |
| **Postgres** (inside Supabase) | All data, plus the business rules written as SQL functions. |
| **Row Level Security (RLS)** | Per-row permissions: e.g. a student can only read *their own* orders. See [section 6](#6-security-who-can-do-what). |
| **Supabase Realtime** | Pushes database changes to the app instantly (the live board and tracker). |
| **pg_cron** | Runs a job every night that creates the next day's pickup slots. |
| **Database webhook** | Calls a URL whenever a row in `orders` is inserted or updated. |
| **Edge Function `notify-order`** (Deno / TypeScript) | Decides who should get a notification and sends it through FCM. |
| **Firebase Cloud Messaging** | Delivers notifications to phones (Android directly, iPhone via Apple's APNs). Firebase is used **only** for this. |

### Why Supabase instead of writing my own server?

A canteen app needs login, a database, live updates and a little server
logic. Supabase gives all four, hosted, and Postgres is a real relational
database with transactions, which matters for the "last place in a slot"
problem ([section 7](#7-pickup-slots-and-capacity)). Writing and hosting a
custom server would add a lot of work and more things to secure, without
making the app better.

---

## 4. The database

Eight tables, all in the `public` schema. Every migration file in
`supabase/migrations/` adds or changes some of them; running
`supabase db push` applies them in date order.

```mermaid
erDiagram
    stalls ||--o{ menu_items : sells
    stalls ||--o{ slots : "has pickup times"
    stalls ||--o{ staff_invites : "invite codes"
    stalls ||--o{ profiles : "staff work at"
    stalls ||--o{ orders : receives
    slots ||--o{ orders : "booked by"
    orders ||--|{ order_items : contains
    profiles ||--o{ orders : places
    stalls ||--o{ order_counters : "numbers per day"
```

| Table | What one row is | Key columns |
|---|---|---|
| `profiles` | A user (created automatically on sign-up). | `role` (student/staff), `stall_id` (staff only), `display_name`, `fcm_token` (for push). A check makes sure staff always have a stall and students never do. |
| `stalls` | A food stall. | `open_from`/`open_until`, `paused`, `prep_minutes` (how long food takes), `slot_capacity` (orders per slot). |
| `menu_items` | A dish. | `price_cents`, `category`, `available` (false = sold out). |
| `staff_invites` | An invite code for one stall. | 10-character `code`, `revoked`. |
| `slots` | One pickup time at one stall, e.g. Noodle Bar 12:40. | `slot_time`, `capacity`, `booked`. A check guarantees `booked` is never more than `capacity`. |
| `orders` | One order. | `order_no` (#A042), `status`, `slot_time`, `delay_minutes`, `ready_at`, `qr_token`, `request_id`, `payment_method`. |
| `order_items` | One line of an order. | `name` and `unit_price_cents` are **copied** at order time, so a later price change doesn't change old orders. |
| `order_counters` | Today's last order number per stall. | Used to give out #A001, #A002, … safely. |

**Why prices are stored in cents** (`price_cents int`): decimals in
floating-point numbers can't represent money exactly (0.1 + 0.2 ≠ 0.3).
Whole numbers of satang are always exact. The app turns `4500` into `฿45`.

**Order numbers** look like `#A042`: one letter per stall plus a counter that
restarts each day. They're short so staff can call them out.

### The SQL functions (the "rules")

Instead of letting the app write to tables directly, important actions are
SQL functions that check everything and then make the change in one
transaction. The app calls them like an API (`supabase.rpc('place_order')`).

| Function | Who calls it | What it does |
|---|---|---|
| `place_order` | Student | Checks the stall is open and not paused, the slot has room and isn't too soon, every dish is available; computes the total **on the server**; books the slot; creates the order and its items. |
| `cancel_order` | Student | Cancels their own order, only while it's still "placed". Gives the slot place back. |
| `set_order_status` | Staff | Moves an order to its next status, only if that change is allowed. Records `ready_at` when it becomes ready. Refuses no-show until 15 minutes after ready. Gives the place back on cancel. |
| `delay_order` | Staff | Adds 5, 10 or 15 minutes to the ready time (max 2 hours total). |
| `collect_order` | Staff | Hand-over: finds the order by QR token or typed order number, checks it belongs to this stall and is ready, marks it collected. |
| `join_stall` | Student | Turns the user into staff for the stall matching an invite code (spaces, dashes and lower case are ignored). |
| `list_stall_invites` / `create_stall_invite` / `revoke_stall_invite` | Staff | List, add (random or chosen) and turn off invite codes for **their own** stall. Codes are 10 characters without look-alikes (I, O, 0, 1), unique across all stalls, max 20 active per stall. |
| `create_stall_invite_as_admin` | Dashboard only | Makes a code for any stall by name, for the first staff member. App users can't run it. |
| `admin_*` (stalls, menu, invites, staff) | Admins (web dashboard) | Create and edit stalls (with their slots and a first code), menus, invite codes and staff. Each checks the caller is in the `admins` table first. |
| `ensure_slots` / `ensure_today_slots` | pg_cron / the app | Creates pickup slots for a day if they don't exist yet. |
| `my_role` / `my_stall_id` | Security policies | Small helpers that look up the current user's role and stall. |

Triggers do small automatic jobs: `handle_new_user` creates a profile when
someone signs up; `orders_customer_name` copies the student's name onto the
order for the staff board; `sync_slot_capacity` updates upcoming slots when
a stall changes its capacity; `touch_updated_at` keeps `updated_at` current.

When a rule fails, a function raises a short **error code** (for example
`slot_full`, `stall_paused`, `item_sold_out`). The app maps each code to a
friendly sentence such as *"That slot just filled up. Pick another time."*
(`lib/features/orders/domain/order_errors.dart`).

---

## 5. The life of an order

### The statuses

```mermaid
stateDiagram-v2
    [*] --> placed: student orders
    placed --> accepted: staff Accept
    placed --> cancelled: student or staff cancels
    accepted --> preparing: staff Start preparing
    accepted --> cancelled: staff cancels
    preparing --> ready: staff Mark ready
    preparing --> cancelled: staff cancels
    ready --> collected: staff scans QR / Hand over
    ready --> no_show: staff, 15+ min after ready
    collected --> [*]
    cancelled --> [*]
    no_show --> [*]
```

Only these arrows are allowed. The list lives in one SQL function,
`order_transition_allowed`, and the same list exists in the app
(`OrderStatus.canTransitionTo`) so buttons only appear when they'll work.
If someone tries a jump that isn't allowed (e.g. placed → collected), the
database refuses with `invalid_transition`.

The student sees three steps: **Received** (placed/accepted) →
**Preparing** → **Ready**.

### One order, step by step

```mermaid
sequenceDiagram
    actor S as Student app
    participant DB as Supabase (Postgres)
    participant RT as Realtime
    participant F as notify-order + FCM
    actor T as Staff app

    S->>DB: place_order(stall, slot, items, request_id)
    Note over DB: checks + locks slot row<br/>books place, creates #A042
    DB-->>S: order #A042
    DB->>RT: orders row inserted
    RT-->>T: new card on the board (sound + flash)
    DB->>F: webhook (INSERT)
    F-->>T: push "New order #A042"

    T->>DB: set_order_status(accepted → preparing → ready)
    DB->>RT: status changed
    RT-->>S: tracker moves to Ready
    DB->>F: webhook (UPDATE, status = ready)
    F-->>S: push "Your order is ready"

    S->>T: shows QR code at the counter
    T->>DB: collect_order(qr_token)
    DB-->>T: "Collected #A042"
    RT-->>S: tracker shows Collected
```

1. **Browse.** The student opens *Stalls*. Each card shows a busy badge
   (Quiet / Busy / Very busy, worked out from how many places are left in
   the next hour) and the earliest pickup time.
2. **Cart.** They add dishes. The cart is kept in the app (Riverpod) until
   they order; it only holds dishes from one stall.
3. **Pick a slot.** The cart shows today's slots for that stall with
   "3 left" / "Full". Slots sooner than the stall's prep time are hidden.
4. **Place order.** The app calls `place_order` with a random
   `request_id`. The database checks everything, locks the slot row, books a
   place, gives the next order number and saves the order — all in one
   transaction, so either everything happens or nothing does.
5. **Staff board.** Within about a second the order appears in the staff
   member's **New** column via Realtime, with a sound and a flash. If push is
   set up, staff also get "New order #A042".
6. **Cooking.** Staff tap **Accept**, **Start preparing**, **Mark ready**.
   Each tap calls `set_order_status`. They can also **+5/10/15 min** (delay)
   or cancel with a reason.
7. **Tracker.** The student's tracker updates live at every step and shows
   "Ready at 12:42" with a countdown. A delay moves the time and sends a
   push.
8. **Ready.** The push "Your order is ready" arrives, even with the app
   closed.
9. **Hand-over.** At the counter the student shows the QR code (the screen
   stays awake). Staff tap **Scan** and point the camera at it; the app sends
   the code to `collect_order`, which marks it **Collected**. If the camera
   doesn't work, staff can type the order number instead.
10. **History.** The order moves to *Past orders*, with a one-tap
    **Reorder** that checks what's still on the menu.

### Late pickup and no-show

If a ready order isn't collected within **15 minutes**, the board, order
screen and student's tracker show a **Late** badge. Only then can staff mark
it **No-show**. The app works out "late" from `ready_at` and the current
time, so no background job is needed, and the database independently refuses
a no-show before 15 minutes (`not_late_yet`).

### Student cancel

A student can cancel only while the order is **placed** (before the stall
accepts it). After that the food may already be cooking, so the button
disappears and they're asked to speak to the counter. Cancelling gives the
slot place back.

---

## 6. Security: who can do what

Security is enforced **in the database**, not just by hiding buttons. The
app is installed on users' phones, so anyone could in theory modify it or call
the API directly with their login token. The database must protect itself.

### Layer 1: Authentication (who are you?)

Supabase Auth handles sign-up and sign-in (email + password, or Google).
After sign-in, every request from the app carries a signed **JWT token** that
says which user it is. The database reads the user's id from that token
(`auth.uid()`); the app can't fake it.

### Layer 2: Roles (student or staff?)

The role is stored in `profiles.role`. It can only become `staff` through
`join_stall` with a valid invite code. The app uses the role to decide which
area you see (student tabs or staff tabs) — that's the router guard in
`lib/core/router/role_redirect.dart` — but the real protection is layer 3.

### Layer 3: Row Level Security (which rows?)

RLS is switched on for every table. A **policy** is a rule Postgres applies
to every query automatically. Examples from the migrations:

| Policy | Effect |
|---|---|
| "read own orders" | A student's `select * from orders` only ever returns their own orders. |
| "staff read own stall orders" | Staff only see orders for their own stall. |
| "staff update own stall menu" | Staff can switch dishes on/off only at their stall (only the `available` column is writable). |
| "read own profile" / "update own profile" | You can only see and edit your own profile. A column-level permission allows editing only `display_name` and `fcm_token`, so nobody can make themselves staff. |
| Stalls, menus, slots | Readable by any signed-in user (they're public information). |

### Layer 4: No direct writes to orders

There is **no** insert or update policy on `orders` for normal users. The
only way to create or change an order is through the SQL functions in
[section 4](#the-sql-functions-the-rules). Those are `security definer`
functions: they run with elevated rights, but they check the caller's
identity and every rule themselves before touching anything. This is how the
app can't, for example, set its own total price, book a full slot, or mark an
order collected without being staff at that stall.

### Secrets

| Item | Secret? | Where it lives |
|---|---|---|
| Supabase URL and publishable key | No — designed to be public; RLS protects the data. | `env.json` (gitignored anyway) |
| Google client IDs, Firebase app IDs/API keys | No — they identify the app. | `env.json` |
| Firebase **service account** key | **Yes** — it can send pushes. | Supabase secret `FCM_SERVICE_ACCOUNT`, never in the repo |
| Webhook secret | **Yes** — proves calls come from our database. | Supabase secret `WEBHOOK_SECRET` and the webhook's header |
| Supabase service-role key | **Yes** — bypasses RLS. | Only inside the Edge Function (provided by Supabase) |

---

## 7. Pickup slots and capacity

### How slots are made

Each stall has opening hours, a prep time and a capacity per slot. A slot
exists every **10 minutes** from opening time until 10 minutes before
closing. Each slot row starts with `capacity` = the stall's
`slot_capacity` and `booked` = 0.

- A **pg_cron** job (`qgo-ensure-slots`) runs every night just after midnight
  Bangkok time and creates the day's slots.
- As a fallback, the app calls `ensure_today_slots` when it opens, so
  ordering still works if the job didn't run.
- When staff change capacity, a trigger updates the future slots.

### The "last place" problem (concurrency)

Two students tap **Place order** for the last place in the same slot at
the same moment. Without care, both requests could read `booked = 7` of 8,
both decide there's room, and both book — 9 orders in an 8-order slot.

qGo prevents this in `place_order`:

1. `select … from slots where id = … for update` takes a **row lock**
   on that slot. The second request waits until the first finishes.
2. After the first commits, the second reads `booked = 8`, sees the slot is
   full and raises `slot_full`. The student sees "That slot just filled up."
3. As a final safety net, a check constraint makes
   `booked > capacity` impossible at the database level.

This is tested by really firing two bookings at the same time from two
database connections (part of `supabase/tests/local/run.sh`): exactly one
succeeds.

### Double taps and retries (idempotency)

If the network drops right after the student taps *Place order*, the app
doesn't know whether the order was saved. Retrying could create a duplicate.

So every checkout attempt has a random **`request_id`**. If `place_order`
receives a `request_id` it has already seen from that user, it returns the
**existing** order instead of creating a new one. Tapping twice, or retrying
after a timeout, always ends with exactly one order. The button is also
disabled while a request is in flight.

---

## 8. Real-time updates

The staff board, the student tracker, the menu (sold-out) and slot
availability all update without refreshing.

How: the tables `orders`, `slots`, `stalls`, `menu_items` and `profiles` are
added to Supabase's **Realtime** publication. The app opens a stream such as
`supabase.from('orders').stream(...)`. Whenever a row changes, Postgres
reports it, Supabase forwards it over a WebSocket, and Riverpod rebuilds the
screen. **RLS still applies** to Realtime, so staff only receive their own
stall's orders.

If the connection drops (tunnel, airplane mode), the screen keeps showing the
last data with a "Reconnecting…" banner, and catches up automatically when the
connection returns (`lib/core/widgets/reconnecting_body.dart`).

---

## 9. Push notifications

```mermaid
sequenceDiagram
    participant App as Phone (app)
    participant DB as Postgres
    participant WH as Database webhook
    participant Fn as notify-order (Edge Function)
    participant FCM as Firebase Cloud Messaging

    App->>DB: after sign-in, save FCM token to profiles.fcm_token
    Note over DB: later… an order changes
    DB->>WH: orders INSERT / UPDATE
    WH->>Fn: POST {type, record, old_record}<br/>header x-webhook-secret
    Fn->>Fn: check secret, decide what to send
    Fn->>DB: look up the right person's token
    Fn->>FCM: send (signed with the service account)
    FCM-->>App: notification
```

1. **Token.** After sign-in the app asks permission and gets an **FCM token**
   (an address for this phone). It's saved in `profiles.fcm_token`, updated
   when it changes, and cleared on sign-out so a shared phone doesn't get
   someone else's notifications.
2. **Trigger.** A **database webhook** on `orders` calls the Edge Function
   on every insert or update, with the old and new row.
3. **Decide.** `notify-order` checks the `x-webhook-secret` header (so
   nobody else can make it send pushes), then decides:

   | What changed | Who gets what |
   |---|---|
   | New order (INSERT) | Staff of that stall: "New order #A042" |
   | Status became ready | The student: "Your order is ready" |
   | Ready time pushed back | The student: "Your order is delayed" |
   | Cancelled by staff | The student: "Your order was cancelled" + reason |
   | Cancelled by the student | Nobody (they did it themselves) |

4. **Send.** The function signs a short-lived Google access token with the
   service account key and calls the **FCM HTTP v1 API**. If FCM says a
   token is dead (app uninstalled), the function deletes it.
5. **Show.** With the app closed, the phone shows a normal notification;
   tapping it opens that order. With the app open, an in-app banner with
   **View** appears instead.

iPhones receive FCM messages through **Apple Push Notification service
(APNs)**, which needs an APNs key from a paid Apple Developer account
uploaded to Firebase. Android needs nothing extra.

---

## 10. Inside the Flutter app

### Folder structure

```
lib/
├── main.dart            starts Supabase, Firebase (if configured), then the app
├── app.dart             MaterialApp: theme, router, keyboard behaviour
├── core/                shared by every feature
│   ├── config/          reads env.json values (URL, keys)
│   ├── errors/          turns exceptions into friendly messages
│   ├── push/            FCM token sync, in-app banner, notification taps
│   ├── router/          routes + the role guard
│   ├── supabase/        the Supabase client provider
│   ├── theme/           colours, font, icons, spacing tokens
│   ├── utils/           money formatting, clock, validators, uuid
│   └── widgets/         loading/empty/error views, shell, banners
└── features/
    ├── auth/            sign-in, sign-up, Google, join as staff
    ├── stalls/          stall list, menu, busy badge
    ├── cart/            cart, checkout
    ├── slots/           pickup slots and the slot picker
    ├── orders/          tracker, history, reorder, QR card, late rules
    ├── staff/           board, order detail, scan, menu control, settings
    └── profile/         profile, theme setting, sign-out
```

Every feature is split the same way:

| Layer | Contains | Example |
|---|---|---|
| `domain/` | Plain data classes and pure rules, no Flutter, no network. Easy to unit test. | `Order`, `OrderStatus.canTransitionTo`, `isLatePickup()` |
| `data/` | **Repositories**: the only code that talks to Supabase. | `OrderRepository.placeOrder()`, `StaffRepository.collect()` |
| `presentation/` | Screens, widgets and Riverpod providers that connect them to the data. | `OrderTrackerScreen`, `BoardScreen` |

This separation means screens never contain SQL or network code, rules can
be tested without a phone, and tests can replace a repository with a fake.

### How data flows on a screen

```
Supabase ──► Repository ──► Riverpod provider ──► Screen (rebuilds)
                                   ▲
              user taps a button ──┘ (calls a repository method)
```

For example the tracker *watches* `orderProvider(id)`, which streams the
order from `OrderRepository.watch(id)`. When staff change the status, the
stream emits a new `Order`, and only the widgets that depend on it rebuild.
Every async screen has the same three states: loading, error (with Retry)
and data — built from shared widgets in `lib/core/widgets/state_views.dart`.

### Navigation and the role guard

`go_router` defines two areas: `/s/...` for students and `/staff/...` for
staff, each with a bottom navigation bar. A single pure function,
`resolveRedirect` in `lib/core/router/role_redirect.dart`, decides where you
may go:

- Still loading → splash screen.
- Signed out → sign-in screen.
- Student trying to open `/staff/...` (or the other way round) → sent to
  their own home.

It runs again automatically whenever the login state or role changes; that's
how joining as staff instantly switches the app to the staff area.

### Configuration

`env.json` (not committed) holds the Supabase URL/key, Google client IDs and
Firebase app values. It's passed at build time with
`flutter run --dart-define-from-file=env.json`. If Supabase values are
missing the app shows a "not configured" screen instead of crashing; if
Firebase or Google values are missing, only push or Google sign-in is turned
off.

### Edge cases handled

| Situation | What happens |
|---|---|
| No internet / connection drops | Last data stays on screen, "Reconnecting…" banner, automatic catch-up. |
| Double tap on Place order | One order (button disabled + `request_id`). |
| Slot fills, stall pauses, dish sells out while checking out | Server refuses with a code; the app explains and keeps the cart. |
| Closing time passes while picking a slot | Past slots disappear; `slot_too_soon` if one is chosen anyway. |
| Login session expires | "Your session expired. Please sign in again." |
| Camera permission denied (staff) | The scan screen switches to typing the order number. |
| No stalls / no orders yet | Friendly empty screens. |
| Very long names, large system font | Layouts wrap instead of overflowing (tested at 2× text). |

---

## 11. Design and accessibility

- **Cobalt "Midnight":** one flat cobalt brand colour (`#1F3FBF`). Key
  screens open with a cobalt top holding the big moment (the ready time, the
  stall name), with a white sheet with rounded corners sliding over it.
  Buttons are pills, cards are flat, and a floating pill navigation sits on
  the main tabs. Light and dark mode.
- **Status colour, kept small:** green = ready / quiet, amber = preparing /
  busy, red = late / cancelled / very busy, shown as dots and chips and
  always with a **label** (and usually an icon), so it never relies on colour
  alone, which also helps colour-blind users.
- **Fonts:** Instrument Serif for big numbers and titles, Plus Jakarta Sans
  for everything else. **Icons:** Phosphor. All bundled.
- **Tap targets:** at least 48 dp; 64 dp on the staff board (busy, maybe
  greasy hands).
- **Contrast:** all text meets WCAG AA in both themes (checked by tests).
- **Screen readers:** buttons have labels, headings are marked, status
  changes on the tracker are announced, decorative icons are hidden.
- **Large text:** every screen is tested at 200% system text size.
- **Reduced motion:** the new-order flash turns off its animation if the
  phone's "reduce motion" setting is on.
- **Haptics:** a small vibration when a staff action succeeds and on each scan
  result.
- **Keyboard:** tapping outside a field or scrolling closes it.

---

## 12. Testing

Three separate test suites, because there are three kinds of code:

| Suite | Command | Count | What it proves |
|---|---|---|---|
| **Flutter** (Dart) | `flutter test` | 444 tests | Rules (status changes, late pickup, slot rules, money), repositories, every screen's states, navigation guard, accessibility (tap targets, labels, contrast, 2× text), keyboard behaviour. |
| **Database** (SQL) | `supabase/tests/local/run.sh` | 116 checks + a race test | Security policies (who can read/change what), every SQL function's rules and error codes, slot capacity, idempotency, hand-over, no-show timing, and the two-bookings-at-once race. |
| **Edge Function** (Deno) | `deno test --allow-env supabase/functions/notify-order` | 51 tests | Who gets which push, message text and Bangkok time formatting, token signing, the FCM request, dead-token cleanup, the secret check. |

The Flutter tests use **fakes** (with `mocktail`) instead of the real
Supabase, so they run in seconds without internet. The database tests build a
throw-away local Postgres from the same migration files, so they test the
real SQL. `flutter analyze` (the linter) is also kept at zero issues.

---

## 13. Questions you might be asked

**Why Flutter and not native Swift/Kotlin?**
One codebase for both Android and iOS, so features and fixes ship to both at
once. Flutter compiles to native code, so performance is fine for this kind
of app.

**Why Supabase and not Firebase for everything?**
Orders and capacity need a *relational* database with transactions and row
locks (the last-place problem). Postgres does this natively; Firestore makes
it harder. Supabase also gives Row Level Security in SQL. Firebase is used
only for what it's best at here: delivering push notifications.

**Where is the backend code?**
`supabase/migrations/*.sql` (tables, SQL functions, security policies,
cron job) and `supabase/functions/notify-order/` (the push function). There
is no other server.

**How do you stop a student from cheating, e.g. changing the price?**
The app only sends *which* dishes and quantities. `place_order` looks up the
prices in the database and calculates the total itself. Students can't write
to the orders table at all (RLS), only call the functions, which validate
everything.

**What if two people book the last place at the same time?**
`place_order` locks the slot row (`select … for update`), so the second
request waits, then sees it's full. A check constraint also makes overbooking
impossible. A test fires two bookings at once and confirms exactly one wins.

**What if the internet drops while ordering?**
Each attempt has a `request_id`; retrying returns the same order instead of
creating a duplicate.

**How does the staff board update without refreshing?**
Supabase Realtime streams database changes over a WebSocket; RLS makes sure
each stall only receives its own orders.

**How do notifications work?**
Database webhook → `notify-order` Edge Function → Firebase Cloud Messaging →
phone (via APNs on iPhone). See [section 9](#9-push-notifications).

**How does staff become staff?**
They sign up like anyone else, then enter their stall's invite code.
Existing staff create codes on the Capacity screen (or the admin uses
`create_stall_invite_as_admin` in the dashboard for a brand-new stall).
`join_stall` checks the code and sets their role and stall in one step. The
app's router notices the role change and switches to the staff screens.

**Why is the QR code safe? Can't someone copy it?**
It contains a random 32-character token, not the order number, so it can't
be guessed. Collecting checks the order belongs to the scanning staff
member's stall and is ready, and an order can only be collected once
("already collected" on a second scan).

**Why calculate "late" in the app instead of a server job?**
"Late" is just *now − ready_at ≥ 15 minutes*, which every device can work out
from data it already has. A job would add moving parts for no gain. The
database still enforces the rule for no-show.

**Why is money in cents?**
Floating-point numbers can't store amounts like 0.1 exactly; whole numbers can.

**What would you add next?**
In-app payment with PromptPay/TrueMoney (planned as Phase 7; the database
already has `payment_method` and `payment_status`), an admin screen for
stall hours and menus, and sales statistics for stalls.

**How was it built?**
In six phases (see `docs/PHASES.md`): setup and auth → stalls, menu, cart →
slots, ordering, security → staff board → live tracker, QR, push → hand-over,
late pickup, edge cases and polish.

---

## 14. Glossary

| Term | Meaning |
|---|---|
| **API key / publishable key** | Identifies the app to Supabase. Public by design; RLS protects the data. |
| **APNs** | Apple Push Notification service; how iPhones receive pushes. |
| **Edge Function** | A small piece of server code (TypeScript, running on Deno) hosted by Supabase. |
| **FCM** | Firebase Cloud Messaging; Google's service that delivers push notifications. |
| **FCM token** | The "address" of one app install, used to send it a push. |
| **Idempotent** | Doing it twice has the same result as doing it once (`request_id`). |
| **JWT** | A signed token proving who the signed-in user is, sent with every request. |
| **Migration** | A SQL file that changes the database structure; applied in order. |
| **pg_cron** | A Postgres extension that runs SQL on a schedule. |
| **Provider (Riverpod)** | An object that holds or fetches some data and lets screens watch it. |
| **Realtime** | Supabase feature that streams database changes to the app. |
| **Repository** | The class that talks to the backend for one feature. |
| **RLS (Row Level Security)** | Postgres rules that decide which rows each user can read or change. |
| **Row lock (`for update`)** | Makes other transactions wait before changing the same row. |
| **RPC** | "Remote procedure call"; how the app calls a SQL function. |
| **Security definer** | A SQL function that runs with the function owner's rights, after doing its own checks. |
| **Slot** | One pickup time (every 10 min) at one stall, with a capacity. |
| **Transaction** | A group of database changes that all happen or none do. |
| **Webhook** | An automatic HTTP call made when something happens (here: an order changes). |
