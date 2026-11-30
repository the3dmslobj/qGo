# qGo setup guide

These are the steps only you can do (accounts, consoles, keys). Do them in
order. Each phase adds a few more, so this guide grows as we build.

**Nothing secret is ever committed.** `env.json`, `google-services.json`,
`GoogleService-Info.plist` and `firebase_options.dart` are all gitignored.

---

## Phase 1: Supabase, auth and roles

### 1. Install tools (on your computer)

```bash
flutter --version        # needs Flutter 3.50+ (Dart 3.14+)
brew install supabase/tap/supabase   # or: npm i -g supabase
```

### 2. Create the Supabase project

1. Go to <https://supabase.com/dashboard> → **New project**.
   Region: **Southeast Asia (Singapore)** is closest to Thailand.
2. Save the database password somewhere safe (a password manager).
3. **Project Settings → API Keys**: copy the **Project URL** and the
   **publishable key** (`sb_publishable_…`). If you only see the legacy
   `anon` key, that works too.

### 3. Create `env.json`

```bash
cp env.example.json env.json
```

Fill in `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`. Leave the Google
fields for step 6.

### 4. Apply the database schema and demo data

```bash
supabase login
supabase link --project-ref YOUR-PROJECT-REF
supabase db push            # runs everything in supabase/migrations
```

Then open **SQL Editor** in the dashboard, paste the contents of
`supabase/seed.sql` and run it. The last result table shows **one staff invite
code per stall**. Copy them, you'll need one to test the staff side.

> Re-running `seed.sql` resets the demo stalls and menus and makes new codes.
> People who already joined as staff stay linked to their stall.

### 5. Email sign-in

**Authentication → Sign In / Providers → Email**: enabled by default.

- For quick testing, turn **Confirm email** off, so new accounts can sign
  in straight away. Turn it back on before a real demo.
- Supabase's built-in email sender is rate-limited (a few emails an hour).
  That's fine for a school project.

### 6. Google sign-in (Android + iOS)

You need **three OAuth clients** in one Google Cloud project
(<https://console.cloud.google.com> → **APIs & Services → Credentials**).
First configure the **OAuth consent screen** (External, app name "qGo",
your email as support contact, add yourself as a test user).

| Client type | Settings | Used for |
|---|---|---|
| **Web application** | No redirect URIs needed | `GOOGLE_WEB_CLIENT_ID`, and pasted into Supabase |
| **Android** | Package `app.qgo.qgo` + your **SHA-1** (below) | Lets the Android app request tokens |
| **iOS** | Bundle ID `app.qgo.qgo` | `GOOGLE_IOS_CLIENT_ID` |

Get your debug SHA-1:

```bash
cd android && ./gradlew signingReport   # copy SHA1 from "Variant: debug"
```

Add the release SHA-1 too when you make a release build.

Then:

1. In `env.json` set `GOOGLE_WEB_CLIENT_ID` and `GOOGLE_IOS_CLIENT_ID`.
2. Supabase **Authentication → Sign In / Providers → Google**: enable it,
   paste the **Web** client ID and secret, and add the **iOS** client ID to
   *Authorized Client IDs* (comma-separated after the web one).
   Turn on **Skip nonce checks**. Native iOS Google sign-in needs it.
3. iOS URL scheme: open `ios/Runner/Info.plist` and add this inside the
   top-level `<dict>`, using your iOS client's **reversed client ID**
   (shown on the iOS client page, starts with `com.googleusercontent.apps.`):

   ```xml
   <key>CFBundleURLTypes</key>
   <array>
     <dict>
       <key>CFBundleTypeRole</key>
       <string>Editor</string>
       <key>CFBundleURLSchemes</key>
       <array>
         <string>com.googleusercontent.apps.YOUR-IOS-CLIENT-ID</string>
       </array>
     </dict>
   </array>
   ```

   This value isn't secret, so it's fine to commit.

Google sign-in is optional for testing: if the Google IDs are empty, the
button shows a friendly "not set up" message and email still works.

### 7. Run the app

```bash
flutter pub get
dart run build_runner build
flutter run --dart-define-from-file=env.json
```

If you forget `--dart-define-from-file`, the app shows a "qGo isn't
configured" screen instead of crashing.

### 8. Try both roles

1. Create an account. You land in the **student** area (Stalls / Orders /
   Profile).
2. **Profile → Join as stall staff**, enter a code from step 4. The app moves
   you to the **staff** area (Board / Menu / Capacity / Profile).
3. To get back to student: in the dashboard **Table Editor → profiles**, set
   `role` to `student` and clear `stall_id` (or just use a second account).

---

## Phase 2: Stalls, menu and cart

### 1. Apply the menu migration

```bash
supabase db push            # adds the menu_items table
```

### 2. Re-run the seed

Paste `supabase/seed.sql` into the **SQL Editor** again and run it. It adds
6 menu items per stall. Invite codes change, but anyone who already joined
as staff stays linked to their stall.

### 3. Regenerate code and run

```bash
dart run build_runner build
flutter run --dart-define-from-file=env.json
```

### 4. Try it

- **Stalls** shows each stall with a badge and "Earliest pickup". Stalls
  outside their hours show "Closed" and when they open.
- To test **paused**: **Table Editor → stalls**, set `paused` to `true`. The
  card changes to "Not taking orders" straight away.
- To test **sold out**: *Extra Large Khao Man Gai* is sold out in the seed.
  Or set `available` to `false` on any item in **menu_items** while it's in
  your cart: the cart flags it and blocks checkout.

---

## Phase 3: Slots and ordering

### 1. Turn on pg_cron (once)

**Database → Extensions**, search for **pg_cron** and enable it. The
migration in the next step then schedules a job that creates each day's
pickup slots just after midnight Bangkok time.

> If you skip this, ordering still works: the app creates today's slots on
> demand. The job just makes sure they exist before anyone opens the app.

### 2. Apply the migration and re-run the seed

```bash
supabase db push            # slots, orders, place_order(), cancel_order()
```

Then run `supabase/seed.sql` in the **SQL Editor** again. It sets the order
number letters (A to D) and creates today's and tomorrow's slots.

Check the job exists: **SQL Editor** → `select jobname, schedule from cron.job;`
should list `qgo-ensure-slots`. If you enabled pg_cron *after* pushing, run
the `do $$ ... $$` block at the end of
`supabase/migrations/20261202000001_slots_orders.sql` once.

### 3. Try it

- Add items, pick a pickup time and tap **Place order**. The confirmation
  shows an order number like **#A001** and "Pay at pickup".
- **Two phones, one slot:** in **Table Editor → slots**, set a slot's
  `capacity` to `1`. Both phones choose it and tap Place order; the second
  one gets "That slot just filled up. Pick another time."
- **Paused:** set `paused` to `true` on the stall while a cart is open.
  Ordering is blocked with "Noodle Bar has paused orders."

### 4. Database tests (optional)

With a local Postgres 16+ running (`brew install postgresql@16`):

```bash
supabase/tests/local/run.sh
```

It builds a throwaway database from the migrations and seed, checks the
security rules and ordering functions, and races two bookings for the last
place in a slot. It prints `N passed, 0 failed`.

---

## Phase 4: Staff order board

### 1. Apply the migration

```bash
supabase db push            # staff status changes, delays, stall settings
```

No seed changes this time.

### 2. Try it with two devices

You need one **student** account and one **staff** account (Profile → Join
as stall staff, with a code from `seed.sql`). Use two phones, or a phone and
a simulator.

1. On the staff device, open **Board**. Keep it open.
2. On the student device, order from that staff member's stall. The order
   appears under **New** within about a second, with a sound and a flash.
3. Tap **Accept**, **Start preparing**, **Mark ready**, **Hand over**. Each
   moves the card to the next column.
4. Open an order and tap **+10 min**. The order's ready time moves back.
   (The student gets a push about it in Phase 5.)
5. **Menu** tab: switch a dish off. The student's menu shows "Sold out"
   straight away.
6. **Capacity** tab: turn on **Pause orders**. The board shows a banner and
   students can't order. Turn it off again.
7. Turn on airplane mode on the staff device for a few seconds: the board
   shows "Reconnecting…" and catches up when you're back online.

---

## Coming in later phases

- **Phase 5:** Firebase project **for FCM only**, `flutterfire configure`,
  upload your **APNs key** (.p8) from your Apple Developer account, enable
  the iOS *Push Notifications* capability, deploy the `notify-order` Edge
  Function and set its secret.
