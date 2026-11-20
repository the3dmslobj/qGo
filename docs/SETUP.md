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

> Re-running `seed.sql` resets the demo stalls and makes new codes.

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

## Coming in later phases

- **Phase 3:** run new migrations (`supabase db push`) and the updated seed.
- **Phase 5:** Firebase project **for FCM only**, `flutterfire configure`,
  upload your **APNs key** (.p8) from your Apple Developer account, enable
  the iOS *Push Notifications* capability, deploy the `notify-order` Edge
  Function and set its secret.
