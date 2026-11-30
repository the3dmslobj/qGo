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

> Supabase CLI 3.x targets a local database by default: add `--remote`
> (`supabase db push --remote`) to push to the linked project. Older CLIs
> push to the linked project without it.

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

## Phase 5: Live tracker, QR and push notifications

The tracker, QR code and order history work as soon as you run the app.
Push notifications need the steps below; until they're done, push is simply
off and everything else still works.

### 1. Create a Firebase project (FCM only)

1. <https://console.firebase.google.com> → **Add project** → name it
   "qGo". Google Analytics isn't needed.
2. **Add app → Android**, package `app.qgo.qgo`. You can skip downloading
   `google-services.json`: the app reads its Firebase settings from
   `env.json` instead.
3. **Add app → iOS**, bundle ID `app.qgo.qgo`. Skip
   `GoogleService-Info.plist` for the same reason.
4. **Project settings → General → Your apps**. Copy into `env.json`:

   | env.json key | Where it is |
   |---|---|
   | `FIREBASE_PROJECT_ID` | Project ID (top of the page) |
   | `FIREBASE_MESSAGING_SENDER_ID` | Cloud Messaging tab → Sender ID |
   | `FIREBASE_ANDROID_API_KEY` / `FIREBASE_ANDROID_APP_ID` | Android app: Web API key / App ID |
   | `FIREBASE_IOS_API_KEY` / `FIREBASE_IOS_APP_ID` | iOS app: API key / App ID |

   These identify the app; they aren't secrets (Firebase protects sending
   with the service account below).

### 2. iOS: APNs key and Xcode capability

FCM delivers to iPhones through Apple's push service.

1. <https://developer.apple.com/account/resources/authkeys/list> → create a
   key with **Apple Push Notifications service (APNs)** ticked. Download the
   `.p8` file (you can only download it once) and note the **Key ID** and
   your **Team ID**.
2. Firebase **Project settings → Cloud Messaging → Apple app configuration
   → APNs Authentication Key → Upload** the `.p8` with its Key ID and Team ID.
3. Open `ios/Runner.xcworkspace` in Xcode → **Runner** target → **Signing
   & Capabilities** → **+ Capability**:
   - **Push Notifications**
   - **Background Modes** → tick **Remote notifications**

   Push needs a paid Apple Developer account and a real iPhone (the
   simulator can't receive pushes).

Android needs nothing extra. On Android 13 and later the app asks for
notification permission after sign-in.

### 3. Service account for sending

Firebase **Project settings → Service accounts → Generate new private key**.
This JSON file **is a secret**: keep it out of the repo, and delete your
download once it's stored in Supabase.

### 4. Deploy the `notify-order` Edge Function

```bash
supabase secrets set WEBHOOK_SECRET="$(openssl rand -hex 32)"
supabase secrets set FCM_SERVICE_ACCOUNT="$(jq -c . path/to/service-account.json)"
supabase functions deploy notify-order --no-verify-jwt
supabase secrets list            # shows the names (not values) you set
```

Write down the `WEBHOOK_SECRET` value (or set your own) for the next step.
`--no-verify-jwt` is needed because the database webhook doesn't send a user
token; the function checks the shared secret instead.

### 5. Create the database webhook

**Database → Webhooks → Create a new hook**:

| Setting | Value |
|---|---|
| Name | `notify-order` |
| Table | `orders` |
| Events | **Insert** and **Update** |
| Type | HTTP Request, **POST** |
| URL | `https://YOUR-PROJECT-REF.supabase.co/functions/v1/notify-order` |
| HTTP headers | `Content-Type: application/json` and `x-webhook-secret: <your WEBHOOK_SECRET>` |
| Timeout | `5000` ms (the first call after a while has to fetch a Google token) |

### 6. Try it

1. Run the app with the new `env.json` on two devices: a student and a staff
   member of the same stall. Allow notifications when asked.
2. **Table Editor → profiles**: both rows now have an `fcm_token`.
3. Student orders → the staff device gets **"New order #A00…"**.
4. Staff tap through to **Mark ready** with the student app **closed** →
   the student gets **"Your order is ready"**. Tapping it opens the tracker.
5. Staff tap **+10 min** → the student gets **"Your order is delayed"** and
   the tracker shows the new time.
6. With the app open, pushes show as a banner at the bottom with **View**.

If nothing arrives: **Edge Functions → notify-order → Logs** shows each call
with `sent` / `failed` / `skipped` and the reason.

---

## Phase 6: Handover, late pickup and polish

### 1. Apply the migration

```bash
supabase db push            # collect_order() and the 15-minute no-show rule
```

### 2. Try the full loop (two devices)

1. Student orders → staff accept, prepare and **Mark ready** → the student
   gets the "ready" push and the tracker shows the QR code.
2. Staff: **Board → Scan** (allow camera access) and point at the student's
   QR code → **"Collected #A0…"**. Scan it again → "already collected".
3. Deny camera access (or use a simulator): the scan screen offers **typing
   the order number** instead (e.g. `A001` or `#a001`).
4. Late pickup: mark an order ready and wait 15 minutes (or, for a quick
   test, in **Table Editor → orders** set its `ready_at` 20 minutes back).
   The board and the student's tracker show **Late**, and staff can mark it
   **No-show**.
5. Student cancel: place an order and tap **Cancel order** on the tracker
   before the stall accepts it. Once accepted, the button disappears.

### 3. App icon and splash

Already generated and committed. To change them, edit the drawing in
`tool/icon/render_icon_test.dart`, then:

```bash
flutter test tool/icon
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

### 4. Screenshots

```bash
flutter test tool/screenshots   # writes docs/screenshots/*.png
```

---

## Invite codes for staff

Apply the migration once: `supabase db push --remote`.

- **Staff make codes in the app:** Capacity tab → **Invite staff** →
  **New random code** or **Choose a code**. Copy it and give it to the new
  team member, who enters it under Profile → Join as stall staff. **Turn off**
  stops a code working; people who already joined stay staff.
- **First staff member of a new stall:** in the Supabase **SQL Editor** run

  ```sql
  select create_stall_invite_as_admin('Noodle Bar');               -- random code
  select create_stall_invite_as_admin('Noodle Bar', 'NDLBAR2468'); -- chosen code
  ```

Codes are exactly 10 characters: letters and the digits 2–9, without I, O,
0 or 1 (they look alike). Spaces, dashes and lower case are fine when typing.
Each code works for one stall only, can't be reused, and a stall can have up
to 20 active codes.

---

## Admin dashboard (new stalls, menus, staff)

Live at **https://qgo-admin.vercel.app**. Details in `admin/README.md`.

1. Apply the migration once: `supabase db push --remote`.
2. Make your account an admin. In the Supabase **SQL Editor**:

   ```sql
   insert into public.admins (user_id)
   select id from auth.users where email = 'you@example.com';
   ```

   (Signing in to the dashboard without being an admin shows this line with
   your own user id filled in.)
3. Sign in at the dashboard with your app email and password.

**Adding a stall:** **+ New stall** → name, hours, orders per slot, prep
time and order letter → **Create stall**. The stall gets today's and
tomorrow's pickup slots and a first invite code straight away. Then open
**Menu** and add its dishes, and give the code to the stall's first staff
member.
