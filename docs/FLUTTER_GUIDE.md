# qGo in Flutter

How the qGo app is built in Flutter, explained from the ground up with real
code from this project. Read it once top to bottom; after that, use the
headings to jump to whatever you're asked about. The
[questions section](#15-flutter-questions-you-might-be-asked) at the end has
short answers to the things people usually ask about the Flutter side.

For the backend (database, security rules, push function) see the full
system guide, [HOW_IT_WORKS.md](HOW_IT_WORKS.md).

**Contents**

1. [The app in one minute](#1-the-app-in-one-minute)
2. [Flutter basics, using qGo as the example](#2-flutter-basics-using-qgo-as-the-example)
3. [How the app starts](#3-how-the-app-starts)
4. [Folder structure: feature-first, three layers](#4-folder-structure-feature-first-three-layers)
5. [Data models: freezed and code generation](#5-data-models-freezed-and-code-generation)
6. [State management with Riverpod](#6-state-management-with-riverpod)
7. [Talking to the backend from Flutter](#7-talking-to-the-backend-from-flutter)
8. [Navigation with go_router](#8-navigation-with-go_router)
9. [Building a screen: the order tracker](#9-building-a-screen-the-order-tracker)
10. [Theme and design system](#10-theme-and-design-system)
11. [Responsive layout and accessibility](#11-responsive-layout-and-accessibility)
12. [Phone features through plugins](#12-phone-features-through-plugins)
13. [Errors, offline and edge cases](#13-errors-offline-and-edge-cases)
14. [Testing the Flutter app](#14-testing-the-flutter-app)
15. [Flutter questions you might be asked](#15-flutter-questions-you-might-be-asked)
16. [Commands cheat sheet](#16-commands-cheat-sheet)
17. [Glossary](#17-glossary)

---

## 1. The app in one minute

qGo is a **Flutter app for Android and iOS** that lets university students
order canteen food ahead, pick a 10-minute **pickup slot**, watch the order
live and collect it with a **QR code**. Stall staff use the **same app**: when
a staff account signs in, the app switches to a live order board, a menu
switch screen, a capacity screen and a QR scanner.

| Part | Choice |
|---|---|
| **Language** | Dart 3.14 |
| **Framework** | Flutter 3.50, Material 3 widgets (`material_ui` package) |
| **State** | Riverpod 3, with code generation (`riverpod_generator`) |
| **Navigation** | go_router 18, with a role-based redirect guard |
| **Models** | freezed + json_serializable (generated immutable classes) |
| **Backend client** | `supabase_flutter` (login, queries, live streams) |
| **Phone features** | `firebase_messaging` (push), `mobile_scanner` (camera QR), `qr_flutter` (draw QR), `wakelock_plus` (keep screen on), `google_sign_in`, `shared_preferences` |
| **Tests** | `flutter_test` + `mocktail`: unit, widget and accessibility tests |

About 10,000 lines of hand-written Dart in `lib/`, split into seven features:
auth, stalls, cart, slots, orders, staff and profile.

---

## 2. Flutter basics, using qGo as the example

### What Flutter is

Flutter is Google's UI toolkit for building apps for several platforms from
**one Dart codebase**. It does **not** use the phone's built-in buttons and
lists. It draws every pixel itself with its own rendering engine (Impeller),
which is why the app looks identical on Android and iPhone. Release builds
are compiled **ahead of time to native ARM code**, so there is no
interpreter at runtime.

During development Dart runs in a VM with **hot reload**: save a file and the
running app updates in under a second while keeping its state (the cart stays
full, you stay on the same screen).

### Everything is a widget

A **widget** is a description of part of the screen: a button, some padding,
a whole screen. Widgets are small, immutable objects. You build the UI by
nesting widgets inside each other, which forms the **widget tree**.

```dart
// From lib/core/widgets/state_views.dart: the shared "loading" view.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        liveRegion: true,
        label: label ?? 'Loading',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            if (label != null) ...[
              const SizedBox(height: Gap.lg),
              Text(label!, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}
```

`build()` returns a tree: `Center` → `Semantics` → `Column` → spinner and
text. Flutter calls `build()` again whenever the inputs change, compares the
new tree with the old one and only repaints what actually changed.

### The four kinds of widget qGo uses

| Kind | Has its own state? | Can read Riverpod? | Example in qGo |
|---|---|---|---|
| `StatelessWidget` | No. Everything comes in through the constructor. | No | `LoadingView`, `BoardOrderCard`, `AppShell` |
| `StatefulWidget` | Yes, in a separate `State` object that survives rebuilds. | No | `CancelOrderDialog` (holds the reason text field) |
| `ConsumerWidget` | No | Yes (`ref.watch`) | `QgoApp`, `StallsScreen` |
| `ConsumerStatefulWidget` | Yes | Yes | `OrderTrackerScreen`, `StaffBoardScreen` |

**Rule of thumb used in qGo:** start stateless. Use a `Consumer…` widget
when the widget needs app data from Riverpod. Add `State` only for things
that belong to that one widget on screen (a timer, a text field controller,
whether the screen is being kept awake).

### Three trees behind the scenes

When asked "how does Flutter render?", the short answer is:

1. **Widget tree**: the cheap, immutable descriptions your `build()` methods
   return. Rebuilt often.
2. **Element tree**: Flutter's long-lived bookkeeping. Each element links a
   widget to its place on screen and holds `State`.
3. **RenderObject tree**: does layout (sizes and positions) and painting.

Because widgets are cheap and elements are reused, calling `build()` many
times a second is normal and fast. `const` widgets (for example
`const CircularProgressIndicator()`) are created once and skipped entirely
on rebuild; the linter (`prefer_const_constructors`) enforces them.

### Layout in one paragraph

Flutter layout follows one rule: **constraints go down, sizes go up, the
parent sets the position**. `Column` and `Row` stack children, `Expanded`
shares the remaining space, `Padding` and `SizedBox` add space, `Stack`
overlaps. qGo never uses magic numbers for spacing; it uses tokens such as
`Gap.lg` (16) from `lib/core/theme/tokens.dart`.

### Dart features you'll see in the code

| Feature | Where in qGo | What it does |
|---|---|---|
| **Null safety** (`String?`, `!`, `??`) | Everywhere | The compiler stops you using a value that might be null. |
| **`sealed` classes + `switch`** | `AuthGate` in `lib/features/auth/domain/auth_gate.dart` | The compiler checks every case is handled. Add a new gate state and every `switch` that forgets it fails to compile. |
| **Enums with fields** | `OrderStatus` (`placed('Received')`) | Each status carries its label and its allowed next steps. |
| **Records and patterns** | `for (final (i, column) in BoardColumn.values.indexed)` | Small anonymous tuples, destructured in place. |
| **`async` / `await`, `Future`, `Stream`** | Repositories and providers | A `Future` is one value later; a `Stream` is many values over time (live data). |
| **Extension methods** | `isReconnecting` on `AsyncValue` | Adds a getter to a class we don't own. |
| **Collection `if` / `for`** | `if (label != null) ...[ ]` in `build()` | Build lists of widgets conditionally without temporary variables. |

---

## 3. How the app starts

```mermaid
flowchart TB
    Main["main()"] --> Check{"env.json values<br/>present?"}
    Check -- no --> Missing["_MissingConfigApp<br/>(explains how to configure)"]
    Check -- yes --> Init["load SharedPreferences<br/>Supabase.initialize()<br/>initPush() (Firebase, optional)"]
    Init --> Scope["ProviderScope<br/>(holds every Riverpod provider)"]
    Scope --> App["QgoApp<br/>MaterialApp.router"]
    App --> Router["GoRouter<br/>starts at /splash"]
    Router --> Guard{"role guard<br/>resolveRedirect()"}
    Guard -- signed out --> SignIn[Sign-in screen]
    Guard -- student --> Student["/s/home<br/>Stalls · Orders · Profile"]
    Guard -- staff --> Staff["/staff/board<br/>Board · Menu · Capacity · Profile"]
```

`lib/main.dart`, shortened:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!Env.isConfigured) {
    runApp(const _MissingConfigApp());
    return;
  }

  final prefs = await SharedPreferences.getInstance();
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );
  // Null when Firebase isn't set up: push is off, everything else works.
  final push = await initPush();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        pushMessagingProvider.overrideWithValue(push),
      ],
      child: const QgoApp(),
    ),
  );
}
```

Line by line:

1. `WidgetsFlutterBinding.ensureInitialized()` is needed before using any
   plugin (storage, Supabase, Firebase) ahead of `runApp`.
2. If the build has no Supabase values, the app shows a friendly "not
   configured" screen instead of crashing.
3. Things that must be ready before the first frame are awaited here, then
   handed to Riverpod with **overrides**. Screens never call
   `SharedPreferences.getInstance()` themselves; they read a provider.
4. `ProviderScope` is the root that stores every provider's state. It must
   wrap the whole app.

`lib/app.dart` builds the `MaterialApp`:

```dart
class QgoApp extends ConsumerWidget {
  const QgoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keeps this device's push token saved for whoever is signed in.
    ref.watch(pushSyncProvider);
    return MaterialApp.router(
      title: 'qGo',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeControllerProvider),
      routerConfig: ref.watch(appRouterProvider),
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      actions: kAppActions,
      scrollBehavior: kAppScrollBehavior,
      builder: (context, child) =>
          PushListener(child: child ?? const SizedBox.shrink()),
    );
  }
}
```

- `themeMode` is watched, so switching Light/Dark/System in Profile rebuilds
  the whole app with the other theme instantly.
- `routerConfig` hands navigation to go_router ([section 8](#8-navigation-with-go_router)).
- `actions` and `scrollBehavior` make **tapping outside a text field or
  scrolling close the keyboard** everywhere (`lib/core/widgets/keyboard_dismiss.dart`).
- `builder` wraps every screen in `PushListener`, which shows in-app
  notification banners and opens the right screen when a notification is
  tapped.

### Configuration with `--dart-define`

Keys are not hard-coded. They're passed at build time:

```bash
flutter run --dart-define-from-file=env.json
```

and read as compile-time constants in `lib/core/config/env.dart`:

```dart
static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
```

`env.json` is gitignored. Nothing in it is a server secret: the Supabase
publishable key is meant to ship inside apps, and the database's security
rules protect the data.

---

## 4. Folder structure: feature-first, three layers

```
lib/
├── main.dart            starts Supabase, Firebase (if configured), then the app
├── app.dart             MaterialApp: theme, router, keyboard behaviour
├── core/                shared by every feature
│   ├── config/          env.json values
│   ├── errors/          exceptions → friendly sentences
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

The code is grouped **by feature** first (everything about orders lives in
`features/orders/`), then each feature is split into the same three layers:

| Layer | Contains | Allowed to import | Example |
|---|---|---|---|
| `domain/` | Data classes and pure rules. No Flutter widgets, no network. | Only other domain code | `Order`, `OrderStatus.canTransitionTo`, `isLatePickup()`, `Cart` |
| `data/` | **Repositories**: the only classes that talk to Supabase. | domain | `OrderRepository.placeOrder()`, `StallRepository.watchAll()` |
| `presentation/` | Screens, widgets, and the Riverpod providers that connect them to the data. | domain, data | `OrderTrackerScreen`, `orderProvider`, `CartController` |

```
Supabase ──► Repository (data) ──► Provider ──► Screen (presentation)
                  │                                  │
                  └──── builds ──► Order (domain) ◄──┘ reads
```

**Why:** screens never contain SQL or HTTP code; business rules (can this
order be cancelled? is it late?) can be unit tested without a phone; and
tests can swap a repository for a fake in one line.

---

## 5. Data models: freezed and code generation

Data from the database arrives as JSON maps. qGo turns each row into a typed,
**immutable** Dart object. Writing those classes by hand (constructor,
`copyWith`, `==`, `hashCode`, `toString`, `fromJson`, `toJson`) is long and
easy to get wrong, so they're **generated**.

```dart
// lib/features/orders/domain/order.dart (shortened)
@freezed
abstract class Order with _$Order {
  const factory Order({
    required String id,
    required String orderNo,
    required String stallId,
    @LocalDateTimeConverter() required DateTime slotTime,
    @Default(OrderStatus.placed) OrderStatus status,
    String? note,
    required int totalCents,
    required String qrToken,
    @NullableLocalDateTimeConverter() DateTime? readyAt,
    @Default(0) int delayMinutes,
    @JsonKey(name: 'order_items') @Default(<OrderItem>[]) List<OrderItem> items,
  }) = _Order;

  const Order._();

  factory Order.fromJson(Map<String, dynamic> json) => _$OrderFromJson(json);

  /// "#A042", as shown to students and called out at the counter.
  String get displayNumber => '#$orderNo';

  /// Slot time pushed back by any delay the stall added.
  DateTime get readyBy => slotTime.add(Duration(minutes: delayMinutes));
}
```

- `@freezed` generates `order.freezed.dart`: the real class, `copyWith`,
  value equality (two orders with the same fields are `==`).
- `fromJson` uses `order.g.dart` from **json_serializable**. `build.yaml`
  sets `field_rename: snake`, so the Dart field `totalCents` reads the
  database column `total_cents` automatically.
- `@LocalDateTimeConverter()` turns Postgres UTC timestamps into the phone's
  local time.
- `const Order._()` lets the class have its own getters such as
  `displayNumber` and `readyBy`.

Money is an **`int` of satang** (`totalCents: 9500` = ฿95), never a `double`,
because doubles can't store 0.1 exactly. `formatBaht()` in
`lib/core/utils/money.dart` is the only place it becomes text.

Enums map to database values with `@JsonValue`:

```dart
enum OrderStatus {
  placed('Received'),
  accepted('Accepted'),
  preparing('Preparing'),
  ready('Ready'),
  collected('Collected'),
  cancelled('Cancelled'),
  @JsonValue('no_show')
  noShow('No-show');
  // …
  bool canTransitionTo(OrderStatus next) => _next[this]!.contains(next);
  bool get studentCanCancel => this == placed;
}
```

The app uses `canTransitionTo` to show only buttons that will work; the
database has the same rule and the final say.

### Running the generator

Generated files (`*.g.dart`, `*.freezed.dart`) are created by
**build_runner**:

```bash
dart run build_runner build            # once
dart run build_runner watch            # keep regenerating while you edit
```

Every model file has `part 'order.freezed.dart';` and `part 'order.g.dart';`
lines that pull the generated code in. Riverpod providers are generated the
same way ([next section](#6-state-management-with-riverpod)).

---

## 6. State management with Riverpod

### The problem it solves

Many screens need the same data: the signed-in user, the cart, today's slots,
a live order. Passing it down through every constructor is painful, and
global variables can't tell screens to rebuild or be replaced in tests.
**Riverpod** keeps each piece of data in a **provider**. Any widget can
*watch* a provider; when the value changes, only the widgets that watch it
rebuild.

### Writing a provider

With code generation, a provider is just an annotated function or class:

```dart
// lib/features/stalls/presentation/stall_providers.dart
@riverpod
Stream<List<Stall>> stalls(Ref ref) =>
    ref.watch(stallRepositoryProvider).watchAll();

@riverpod
Stream<List<MenuItem>> stallMenu(Ref ref, String stallId) =>
    ref.watch(menuRepositoryProvider).watchStall(stallId);
```

The generator creates `stallsProvider` and `stallMenuProvider(stallId)`.
An extra parameter (`stallId`) makes a **family**: one separate provider per
stall, each cached on its own.

| Provider returns | Screen receives | qGo examples |
|---|---|---|
| A plain value | The value | `currentUserIdProvider`, `liveCartProvider` |
| `Future<T>` | `AsyncValue<T>` (loading / error / data) | `orderProvider(id)` (fetch once) |
| `Stream<T>` | `AsyncValue<T>`, updated on every event | `stallsProvider`, `liveOrderProvider(id)`, `stallOrdersProvider` |
| A `Notifier` class | Its state, plus methods to change it | `CartController`, `PlaceOrderController`, `ThemeModeController` |

`@riverpod` providers are **auto-disposed**: when no screen watches them any
more, they're thrown away (and a live stream is closed). Long-lived ones use
`@Riverpod(keepAlive: true)`: the router, the Supabase client, the session,
the cart.

### `watch`, `read` and `listen`

| Call | Use it for | qGo example |
|---|---|---|
| `ref.watch(p)` | Inside `build()`: show data and rebuild when it changes. | `final stalls = ref.watch(stallsProvider);` |
| `ref.read(p)` | In a button handler: get the value once, don't rebuild. | `ref.read(cartControllerProvider.notifier).clear()` |
| `ref.listen(p, cb)` | Do something **once per change** (sound, snackbar, navigation) instead of building UI. | The staff board plays a sound and vibrates when a new order arrives. |
| `ref.watch(p.select(f))` | Rebuild only when one part changes. | `currentUserIdProvider` only changes on sign-in/out, not on every token refresh. |
| `ref.invalidate(p)` | Throw the value away and fetch again. | Every **Try again** button. |

### Providers depend on providers

Providers can watch other providers, which forms a graph that updates itself:

```mermaid
flowchart LR
    Session["authSessionProvider<br/>(Stream from Supabase Auth)"] --> Uid["currentUserIdProvider"]
    Uid --> Profile["currentProfileProvider<br/>(live profile row)"]
    Session --> Gate["authGateProvider<br/>Loading / SignedOut / Ready"]
    Profile --> Gate
    Gate --> Router["appRouterProvider<br/>(redirect guard)"]
    Uid --> Cart["CartController<br/>(reset on user change)"]
    Uid --> Mine["myOrdersProvider"]
    Profile --> StallId["staffStallIdProvider"]
    StallId --> Board["stallOrdersProvider<br/>(live board)"]
```

```dart
// lib/features/auth/presentation/auth_providers.dart
@Riverpod(keepAlive: true)
AuthGate authGate(Ref ref) {
  final session = ref.watch(authSessionProvider);
  if (!session.hasValue && !session.hasError) return const GateLoading();
  if (session.value == null) return const GateSignedOut();

  final profile = ref.watch(currentProfileProvider);
  if (profile.hasValue) {
    final p = profile.value;
    return p == null ? const GateProfileError('missing_profile') : GateReady(p);
  }
  if (profile.hasError) return GateProfileError(profile.error!);
  return const GateLoading();
}
```

When a student enters an invite code and becomes staff, the profile row
changes → `currentProfileProvider` emits → `authGateProvider` becomes
`GateReady(staff)` → the router redirects to the staff board. No screen
navigates by hand.

The cart uses the same trick to stay private: `CartController.build()`
watches `currentUserIdProvider`, so when a different user signs in the cart
is rebuilt empty.

### A Notifier with actions: placing an order

```dart
// lib/features/orders/presentation/order_providers.dart (shortened)
@riverpod
class PlaceOrderController extends _$PlaceOrderController {
  String? _requestId;

  @override
  FutureOr<Order?> build() => null;

  Future<Order?> submit({required Cart cart, required Slot slot}) async {
    if (state.isLoading) return null;           // ignore double taps
    final requestId = _requestId ??= uuidV4();  // same id on retries
    state = const AsyncLoading<Order?>();
    final result = await AsyncValue.guard(
      () => ref.read(orderRepositoryProvider).placeOrder(
            stallId: cart.stallId!,
            slotId: slot.id,
            lines: cart.lines,
            note: cart.note,
            requestId: requestId,
          ),
    );
    if (!ref.mounted) return result.value;      // screen closed meanwhile
    state = result;
    if (result.value != null) {
      _requestId = null;
      ref.read(cartControllerProvider.notifier).clear();
    }
    return result.value;
  }
}
```

The cart screen watches this controller: while `state.isLoading` the
**Place order** button shows a spinner and is disabled; if `state.hasError`
the error is shown above it. `AsyncValue.guard` catches the exception and
stores it as an `AsyncError` instead of crashing.

### The cart: immutable state

`Cart` is a freezed class, and every change returns a **new** cart:

```dart
void increment(String itemId) => state = state.increment(itemId);
```

Assigning `state` is what tells Riverpod to rebuild watchers. Because the
old cart is never modified, **Undo** after removing a line is simply
`state = previousCart`.

### Why Riverpod and not `setState` or Provider?

- `setState` only works inside one widget; the cart is used on four screens.
- Riverpod catches mistakes at compile time (no "provider not found" at
  runtime), handles loading/error for free with `AsyncValue`, cleans up
  unused streams automatically, and every provider can be **overridden in
  tests** with a fake.

---

## 7. Talking to the backend from Flutter

All backend calls go through **repositories** in each feature's `data/`
folder. They use the `SupabaseClient`, which itself comes from a provider so
tests can replace it:

```dart
// lib/core/supabase/supabase_providers.dart
@Riverpod(keepAlive: true)
SupabaseClient supabaseClient(Ref ref) => Supabase.instance.client;
```

A repository uses three kinds of call:

| Kind | Code | Used for |
|---|---|---|
| **Query once** (a `Future`) | `_client.from('orders').select('*, order_items(*), stalls(name)').eq('id', id).single()` | An order's items, which never change. |
| **Live stream** (a `Stream`) | `_client.from('orders').stream(primaryKey: ['id']).eq('id', id)` | The tracker, the staff board, stalls, menus, slots. Emits again every time the row changes in the database (Supabase Realtime over a WebSocket). |
| **Call a server function** (RPC) | `_client.rpc('place_order', params: {...})` | Every action that must follow rules: place, cancel, change status, collect, join a stall. |

```dart
// lib/features/orders/data/order_repository.dart (shortened)
class OrderRepository {
  OrderRepository(this._client);
  final SupabaseClient _client;

  Future<Order> placeOrder({ /* … */ }) async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'place_order',
      params: {
        'p_stall_id': stallId,
        'p_slot_id': slotId,
        'p_items': [
          for (final l in lines)
            {'menu_item_id': l.item.id, 'quantity': l.quantity},
        ],
        'p_request_id': requestId,
      },
    );
    return Order.fromJson(row);
  }

  Stream<Order?> watch(String orderId) => _client
      .from('orders')
      .stream(primaryKey: ['id'])
      .eq('id', orderId)
      .map((rows) => rows.isEmpty ? null : Order.fromJson(rows.first));
}

@Riverpod(keepAlive: true)
OrderRepository orderRepository(Ref ref) =>
    OrderRepository(ref.watch(supabaseClientProvider));
```

Notice the app sends **only dish ids and quantities**, never prices. The
server calculates the total, so a modified app can't change what it pays.

Live data is how the staff board and tracker update without a refresh
button: the repository returns a `Stream`, a provider exposes it, and the
screen rebuilds on every event.

---

## 8. Navigation with go_router

### Routes are URLs

Every screen has a path, collected in `lib/core/router/routes.dart`:

| Area | Paths |
|---|---|
| Shared | `/splash`, `/sign-in` |
| Student (`/s/…`) | `/s/home`, `/s/home/stalls/:stallId`, `/s/home/cart`, `/s/orders`, `/s/orders/:orderId`, `/s/profile`, `/s/profile/join-staff` |
| Staff (`/staff/…`) | `/staff/board`, `/staff/board/orders/:orderId`, `/staff/board/scan`, `/staff/menu`, `/staff/settings`, `/staff/profile` |

Screens navigate with `context.go(Routes.order(id))` (replace the current
location) or `context.push(...)` (stack a page on top, with a back arrow).
Paths make **deep links** easy: a push notification carries
`route: /s/orders/<id>` and tapping it simply calls `router.go(route)`.

### Bottom navigation that remembers each tab

Both areas use `StatefulShellRoute.indexedStack`. Each tab (Stalls, Orders,
Profile) is a **branch** with its own navigation stack, kept alive in an
`IndexedStack`. Switching tabs and back keeps your scroll position and the
page you were on. `AppShell` draws qGo's own `FloatingPillNav` (a white pill
floating above the bottom edge; the selected tab is a cobalt pill with its
label) and calls `shell.goBranch(i)`. The pill shows only on the tab roots:
`isTabRoot(location, destinations)` hides it on screens opened inside a tab
(stall menu, cart, tracker), as iOS apps do. The shell's `Scaffold` uses
`extendBody: true`, so screens add the nav's height from
`MediaQuery.paddingOf(context).bottom` to clear it.

### The role guard

One function decides where a user may be. It is **pure Dart** (no widgets),
so it's fully unit tested:

```dart
// lib/core/router/role_redirect.dart
String? resolveRedirect(AuthGate gate, String location) {
  switch (gate) {
    case GateLoading():
    case GateProfileError():
      return location == Routes.splash ? null : Routes.splash;

    case GateSignedOut():
      return location == Routes.signIn ? null : Routes.signIn;

    case GateReady(:final role):
      final home = role == UserRole.staff ? Routes.staffBoard : Routes.studentHome;
      final allowedRoot = role == UserRole.staff ? Routes.staffRoot : Routes.studentRoot;
      if (_under(location, allowedRoot) && location != allowedRoot) {
        return null;          // allowed, stay here
      }
      return home;            // splash, sign-in, or the other role's area
  }
}
```

It's wired into the router so it re-runs whenever the auth state changes:

```dart
// lib/core/router/app_router.dart (shortened)
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final gate = ValueNotifier<AuthGate>(ref.read(authGateProvider));
  ref.listen(authGateProvider, (_, next) => gate.value = next);

  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: gate,                        // re-check on change
    redirect: (context, state) =>
        resolveRedirect(gate.value, state.matchedLocation),
    routes: [ /* splash, sign-in, student shell, staff shell */ ],
  );
}
```

This is why **no screen ever navigates after sign-in or sign-out**. The
sign-in screen only calls `signInWithEmail`; when the session appears, the
gate changes, the router re-runs `redirect`, and the user lands on their
home. The `switch` on a `sealed` class also means that if a new gate state is
ever added, this code won't compile until it's handled.

The guard is for user experience. Real security is in the database: a
student who somehow reached a staff screen still couldn't read another
stall's orders.

---

## 9. Building a screen: the order tracker

The tracker (`lib/features/orders/presentation/order_tracker_screen.dart`)
shows most of the app's Flutter patterns in one place.

```mermaid
flowchart TB
    T["OrderTrackerScreen<br/>ConsumerStatefulWidget"] --> S[Scaffold]
    S --> AB["AppBar<br/>close button"]
    S --> RB["ReconnectingBody<br/>banner while offline"]
    RB --> B{"liveOrderProvider(id)"}
    B -- loading --> L[LoadingView]
    B -- error, no data --> E["ErrorState + Try again"]
    B -- "data = null" --> N["EmptyState<br/>'We couldn't find this order'"]
    B -- data --> TR["_Tracker"]
    TR --> Step["TrackerStepper<br/>Received → Preparing → Ready"]
    TR --> Time["Ready at 12:42 + countdown"]
    TR --> QR["OrderQrCard<br/>(qr_flutter)"]
    TR --> Items["items + total<br/>from orderProvider(id)"]
    TR --> Cancel["Cancel button<br/>only while 'placed'"]
```

### It combines two providers

- `liveOrderProvider(id)`: a **stream** of the order row. Status, delay and
  ready time change while staff work.
- `orderProvider(id)`: a **one-time fetch** of the items and stall name,
  which never change, so there's no point streaming them.

Plus `clockProvider`, a stream that ticks every 30 seconds so the countdown
and the **Late** badge stay correct while the screen is open.

### Three states, every time

Every async value is drawn in one of three states: **loading**, **error**
(with **Try again**, which calls `ref.invalidate`) and **data**. Most screens
use the shared `AsyncValueView` widget for this:

```dart
// lib/features/stalls/presentation/stalls_screen.dart
AsyncValueView<List<Stall>>(
  value: stalls,
  onRetry: () => ref.invalidate(stallsProvider),
  loading: const _Skeleton(),
  isEmpty: (list) => list.isEmpty,
  empty: const _ScrollableEmpty(),
  data: (list) => _StallList(stalls: list, now: now, slots: slots),
)
```

### Why it's a *stateful* widget

The QR code should keep the screen awake while it's showing. That's a side
effect that belongs to this widget's lifetime, so it lives in `State`:

```dart
@override
void initState() {
  super.initState();
  ref.listenManual<AsyncValue<Order?>>(
    liveOrderProvider(widget.orderId),
    (_, next) => _keepAwake(_showsQr(next.value)),   // wakelock on/off
    fireImmediately: true,
  );
}

@override
void dispose() {
  _keepAwake(false);    // always release the wakelock when leaving
  super.dispose();
}
```

`initState` runs once when the widget appears, `dispose` once when it's
removed: the standard place to start and stop timers, subscriptions and
locks. The staff board does the same with the timers that end each "new
order" flash.

### Keeping the last data while offline

A Riverpod stream that errors **after** it delivered data keeps the old data.
qGo uses that to show a "Reconnecting…" banner on top of the last known
order instead of a blank error screen:

```dart
extension LiveAsyncValue<T> on AsyncValue<T> {
  bool get isReconnecting => hasError && hasValue;
}

body: ReconnectingBody(
  reconnecting: live.isReconnecting,
  child: _body(live),
),
```

---

## 10. Theme and design system

### One `ThemeData`, two colour schemes

`lib/core/theme/app_theme.dart` builds `AppTheme.light` and `AppTheme.dark`
from two Material 3 `ColorScheme`s. The look is **cobalt "Midnight"**: one
flat cobalt brand colour on clean white (or ink, in dark mode) surfaces.

```dart
static const _lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF1F3FBF),        // cobalt
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFE7ECFB), // soft cobalt for chips and icon wells
  surface: Color(0xFFFFFFFF),
  onSurface: Color(0xFF0B0D12),
  // …
);
```

Brand colours that `ColorScheme` has no slot for (the cobalt of the top
areas, the ink used for "Place order", the soft greys) live in a small
`ThemeExtension`, `QgoColors` (`qgo_colors.dart`), read with `context.qgo`.
In dark mode buttons use a lighter cobalt (`#6F8BFF`) so text keeps AA
contrast. The type scale uses **Instrument Serif** for display and headline
sizes (the big ready time, order numbers, titles) and Plus Jakarta Sans for
everything else.

Widgets never hard-code colours. They ask the theme:
`Theme.of(context).colorScheme.primary`. Switching to dark mode swaps the
scheme, and every widget follows. Pill buttons, flat cards, filled inputs
and dialogs are also set once in the theme, so screens stay short.

Shared building blocks in `lib/core/widgets` give every screen the same
shape: `CobaltTopScaffold` (cobalt top + white sheet with rounded corners),
`ActionTile` (Show QR / Reorder / Cancel), `Kicker` (small uppercase labels),
`StatusDot` and `ToneChip` (status), and `FloatingPillNav`.

### Design tokens

| Token | File | Values |
|---|---|---|
| `Gap` (spacing) | `tokens.dart` | `xs 4`, `sm 8`, `md 12`, `lg 16`, `xl 24`, `xxl 32` (4-point grid) |
| `Radii` | `tokens.dart` | `sm 10`, `md 14`, `lg 20`, `xl 26`, `Radii.card`, `Radii.chip` (pill), `Radii.sheet` |
| `TapTarget` | `tokens.dart` | `min 48` (Material/WCAG), `staff 64` (busy hands at the counter) |
| `kMaxContentWidth` | `tokens.dart` | 560: forms don't stretch edge to edge on tablets |
| `StatusColors` | `status_colors.dart` | Small status colours: green (ready, quiet), amber (preparing, busy), red (late, cancelled), each as a dot colour plus a soft chip fill and chip text that pass AA |

### Font and icons

Instrument Serif, Plus Jakarta Sans and Phosphor icons are **bundled** in
`assets/fonts` and
declared in `pubspec.yaml`, so they work offline and look the same on every
phone. Icons are `IconData` constants in `lib/core/theme/app_icons.dart`.

### Remembering Light/Dark

```dart
@Riverpod(keepAlive: true)
class ThemeModeController extends _$ThemeModeController {
  static const _key = 'theme_mode';

  @override
  ThemeMode build() {
    final stored = ref.watch(sharedPreferencesProvider).getString(_key);
    return ThemeMode.values.asNameMap()[stored] ?? ThemeMode.system;
  }

  Future<void> set(ThemeMode mode) async {
    state = mode;                                      // UI updates now
    await ref.read(sharedPreferencesProvider).setString(_key, mode.name);
  }
}
```

`QgoApp` watches this controller, so changing it in Profile repaints the app
immediately and the choice survives a restart.

### App icon and splash

`flutter_launcher_icons` and `flutter_native_splash` generate the Android and
iOS launcher icons and the native launch screen (white, or black in dark
mode) from the PNGs in `assets/icon/`, configured in `pubspec.yaml`.

---

## 11. Responsive layout and accessibility

### One app, phone and tablet

The staff board often runs on a tablet. It uses `LayoutBuilder`, which gives
the available width, and picks a layout:

```dart
// lib/features/staff/presentation/board_screen.dart (shortened)
return LayoutBuilder(
  builder: (context, constraints) {
    if (constraints.maxWidth >= kBoardWideBreakpoint) {
      return Row(children: [ /* New | Preparing | Ready side by side */ ]);
    }
    return DefaultTabController( /* one column per tab on a phone */ );
  },
);
```

### Accessibility built in

| What | How in Flutter |
|---|---|
| Screen readers (TalkBack / VoiceOver) | `Semantics` widgets give labels, mark headings, and announce live changes (`liveRegion: true` on the tracker status and loading views). Decorative icons are wrapped in `ExcludeSemantics`. |
| Large text | Layouts use `Wrap`, `Flexible` and scrolling instead of fixed heights. The tab bar measures labels with `MediaQuery.textScalerOf(context)` and scrolls when they don't fit. Every screen is tested at **2× text**. |
| Tap targets | Minimum 48 dp, 64 dp on the staff board. |
| Contrast | All text meets WCAG AA in both themes; checked by tests. |
| Not colour alone | No hue at all; status is shown by weight **plus** a label and an icon. |
| Reduced motion | `MediaQuery.disableAnimationsOf(context)` turns the new-order fade into an instant change. |
| Haptics and sound | `HapticFeedback.heavyImpact()` and `SystemSound.play(...)` when a new order arrives; a light click on each staff action. |

```dart
// lib/features/staff/presentation/widgets/board_order_card.dart
final Duration fade;
if (MediaQuery.disableAnimationsOf(context)) {
  fade = Duration.zero;
} else {
  fade = highlighted
      ? const Duration(milliseconds: 200)
      : const Duration(milliseconds: 900);
}

return AnimatedContainer(
  duration: fade,
  decoration: BoxDecoration(color: highlighted ? tinted : base, /* … */),
  // …
);
```

`AnimatedContainer` is an **implicit animation**: change a property (the
colour) and Flutter animates from the old value to the new one over
`duration`. No `AnimationController` is needed.

---

## 12. Phone features through plugins

Flutter reaches native features (camera, notifications, storage) through
**plugins**: Dart packages with Kotlin/Swift code inside. They're listed in
`pubspec.yaml` and installed with `flutter pub get`.

| Feature | Package | Where | Notes |
|---|---|---|---|
| Push notifications | `firebase_core`, `firebase_messaging` | `lib/core/push/` | Wrapped behind a `PushMessaging` interface. If Firebase isn't configured, `initPush()` returns `null` and push is simply off. |
| Draw the QR code | `qr_flutter` | `OrderQrCard` | Encodes the order's random `qrToken`, drawn offline. |
| Scan QR codes | `mobile_scanner` | `StaffScanScreen` | Live camera preview. If camera permission is denied, the screen switches to typing the order number. |
| Keep the screen on | `wakelock_plus` | Order tracker | Only while the QR code is shown. |
| Google sign-in | `google_sign_in` | `AuthRepository` | Gets a Google ID token and hands it to Supabase Auth. |
| Save settings | `shared_preferences` | `ThemeModeController` | Small key-value storage on the phone. |
| Backend | `supabase_flutter` | Repositories | Also saves the login session on the phone, so you stay signed in. |

### Wrapping a plugin behind an interface

Push is a good example of keeping plugins replaceable:

```dart
// lib/core/push/push_messaging.dart (shortened)
abstract interface class PushMessaging {
  Future<bool> requestPermission();
  Future<String?> getToken();
  Stream<String> get onTokenRefresh;
  Stream<PushMessage> get onForegroundMessage;   // app open
  Stream<PushMessage> get onOpenedApp;           // notification tapped
  Future<PushMessage?> initialMessage();         // app launched from one
  Future<void> deleteToken();
}
```

The real version talks to Firebase; tests use a fake. The rest of the app
only knows about `PushMessaging`, provided through Riverpod.

### What happens when a notification arrives

- **App closed or in background:** the phone shows a normal notification.
  Tapping it gives `onOpenedApp` (or `initialMessage` on a cold start), and
  `PushListener` calls `router.go(message.route)`.
- **App open:** `onForegroundMessage` fires and `PushListener` shows an
  in-app `SnackBar` with a **View** button, using a global
  `ScaffoldMessengerKey` so it works over any screen.
- Only paths starting with `/s/` or `/staff/` are accepted from a message,
  and the role guard still applies after navigating.
- After sign-in, `pushSyncProvider` saves this phone's FCM token to the
  user's profile; on sign-out it's removed, so a shared phone doesn't get the
  previous user's notifications.

---

## 13. Errors, offline and edge cases

### Every error becomes a friendly sentence

`friendlyError()` in `lib/core/errors/app_exception.dart` turns any
exception into short, non-technical text:

```dart
String friendlyError(Object error) {
  if (error is AppException) return error.message;
  if (isNetworkError(error)) return kOfflineMessage;
  if (error is AuthException) return _authMessage(error);
  if (error is PostgrestException) {
    if (_isExpiredSession(error)) return kSessionExpiredMessage;
    return _serverCodeMessages[error.message] ??
        'Something went wrong on our side. Please try again.';
  }
  return 'Something went wrong. Please try again.';
}
```

The server's SQL functions raise short codes such as `slot_full` or
`item_sold_out`. Each feature maps its codes to a sentence
(`order_errors.dart`, `staff_errors.dart`), e.g. *"That slot just filled up.
Pick another time."* Raw server text is never shown.

### Handled cases

| Situation | What the Flutter app does |
|---|---|
| No internet / connection drops | Keeps the last data, shows "Reconnecting…", catches up automatically. |
| Double tap on **Place order** | Button disabled while loading, and the same `request_id` is reused, so one order. |
| Slot fills, stall pauses or dish sells out during checkout | Shows the reason and keeps the cart. A sold-out dish is flagged in the cart straight away (`liveCartProvider` merges the live menu). |
| Login session expires | "Your session expired. Please sign in again." |
| Camera permission denied | Scanner switches to typing the order number. |
| Screen closed while a request is running | `if (!ref.mounted) return` stops it updating a disposed controller. |
| Very long names, 2× system font | Layouts wrap instead of overflowing. |

### Async safety in the code

- `unawaited_futures` lint: every `Future` must be awaited or explicitly
  marked `unawaited(...)`, so fire-and-forget calls are deliberate.
- Read dependencies **before** the first `await` in a controller method (see
  `AuthController.signOut`), because the provider might be disposed while
  waiting.
- Timers and stream subscriptions are cancelled in `dispose()`.

---

## 14. Testing the Flutter app

```bash
flutter analyze     # linter: kept at zero issues
flutter test        # every unit, widget and accessibility test
```

| Type | What it tests | Example file |
|---|---|---|
| **Unit** | Pure Dart rules, no widgets. Very fast. | `role_redirect_test.dart`, `late_pickup_test.dart`, `cart_test.dart`, `money_test.dart` |
| **Widget** | One screen rendered in a fake environment: tap buttons, check text, simulate live updates. | `order_tracker_screen_test.dart`, `board_screen_test.dart`, `checkout_test.dart` |
| **Accessibility** | Tap target size, labels, text contrast, 2× text in light and dark mode. | `test/a11y/semantics_test.dart`, `test/a11y/large_text_test.dart` |

No test touches the real Supabase or Firebase, so the whole suite runs in
seconds without internet.

### A unit test

The role guard is plain Dart, so testing it is just calling a function:

```dart
test('student is blocked from every staff route', () {
  expect(resolveRedirect(student, Routes.staffBoard), Routes.studentHome);
  expect(resolveRedirect(student, Routes.staffSettings), Routes.studentHome);
});
```

### A widget test with provider overrides

Riverpod makes widget tests easy: wrap the screen in a `ProviderScope` and
**override** the providers it reads with fakes.

```dart
// test/features/orders/order_tracker_screen_test.dart (shortened)
final live = StreamController<Order?>.broadcast();

await tester.pumpWidget(
  ProviderScope(
    overrides: [
      liveOrderProvider('o1').overrideWith((ref) => live.stream),
      orderProvider('o1').overrideWith((ref) async => orderWithItems),
      clockProvider.overrideWith((ref) => Stream.value(DateTime(2026, 12, 1, 12, 30))),
      orderRepositoryProvider.overrideWithValue(mockRepo),   // mocktail
    ],
    child: MaterialApp.router(routerConfig: router),
  ),
);

live.add(order.copyWith(status: OrderStatus.ready));   // "staff" marks ready
await tester.pumpAndSettle();
expect(find.text('Ready for pickup'), findsOneWidget);
```

- `tester.pumpWidget` builds the widget; `pump()` advances one frame;
  `pumpAndSettle()` runs until animations finish.
- `find.text`, `find.byKey`, `find.byType` locate widgets; `tester.tap()`
  presses them.
- The test controls time with a fake clock, so "late after 15 minutes" is
  tested instantly.
- `mocktail` creates the fake repository (`class _MockRepo extends Mock
  implements OrderRepository {}`) and checks it was called with the right
  arguments.

### Accessibility checks

Flutter has built-in guidelines that tests can assert:

```dart
await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
await expectLater(tester, meetsGuideline(textContrastGuideline));
```

---

## 15. Flutter questions you might be asked

**Why Flutter and not native Swift/Kotlin?**
One Dart codebase for Android and iOS, so every feature and fix ships to both
at once. Flutter draws its own UI, so the app looks the same on both, and
release builds are compiled to native code, so performance is fine. Hot
reload made building the screens much faster.

**Why Flutter and not React Native?**
Flutter doesn't go through a JavaScript bridge or map to native widgets; it
renders everything itself, which gives consistent pixels and smooth
animations. Dart's null safety and strong typing caught many bugs at compile
time, and Flutter's built-in test tools let me test every screen without a
device.

**What's the difference between StatelessWidget and StatefulWidget?**
A stateless widget is fully described by its constructor arguments. A
stateful widget has a `State` object that lives across rebuilds and can call
`setState`. In qGo, most widgets are stateless; app data lives in Riverpod,
and `State` is used only for per-widget things like the wakelock on the
tracker or the flash timers on the board.

**What is `BuildContext`?**
A handle to the widget's position in the tree. It's used to look things up
from above, such as `Theme.of(context)`, `MediaQuery.of(context)` or
`context.go(...)` for navigation.

**What does `const` do in front of a widget?**
It creates the widget once at compile time and lets Flutter skip rebuilding
it. The linter requires `const` wherever possible.

**Why Riverpod for state management?**
The same data (user, cart, live orders) is needed on many screens. Riverpod
lets any widget watch it and rebuild on change, handles loading and error
with `AsyncValue`, disposes unused streams automatically, checks providers at
compile time, and lets tests override any provider with a fake.

**What's the difference between `ref.watch` and `ref.read`?**
`watch` subscribes: the widget rebuilds when the value changes, so it's used
in `build()`. `read` gets the value once without subscribing, so it's used in
button callbacks. `listen` runs a callback on change without rebuilding, for
side effects like playing a sound.

**How does the app know when to show student vs staff screens?**
`authGateProvider` combines the login session and the user's profile into
one value. go_router's `redirect` calls `resolveRedirect(gate, location)` and
re-runs whenever the gate changes (`refreshListenable`). Staff are sent to
`/staff/...`, students to `/s/...`.

**How does the screen update live when staff change an order?**
The repository returns a Supabase `stream()` of the order row. A Riverpod
`StreamProvider` exposes it, the tracker watches it, and every new event
rebuilds just the widgets that depend on it.

**What happens if the internet drops?**
Live streams keep their last value when they error, so the screen keeps
showing the last data with a "Reconnecting…" banner (`isReconnecting =
hasError && hasValue`) and catches up when the connection returns.

**What is freezed and why use code generation?**
freezed generates immutable data classes with `copyWith`, value equality and
JSON conversion. json_serializable writes the `fromJson`/`toJson` code.
Riverpod's generator writes provider boilerplate. `dart run build_runner
build` creates the `*.g.dart` and `*.freezed.dart` files. Less hand-written
code means fewer bugs.

**Why immutable state?**
Changes are explicit (`state = newCart`), so Riverpod knows exactly when to
rebuild, there are no hidden modifications, and features like Undo are just
"put the old object back".

**How is the project structured?**
Feature-first (`features/orders`, `features/staff`, …), each split into
`domain` (models and rules), `data` (repositories that call Supabase) and
`presentation` (screens, widgets, providers). Shared code is in `core`.

**How do you handle navigation and deep links?**
go_router with URL paths. Tabs use `StatefulShellRoute.indexedStack` so each
tab keeps its own history. Notification taps carry a path like
`/s/orders/<id>` and the app calls `router.go(path)`.

**How did you make it work on tablets?**
`LayoutBuilder` checks the available width: wide screens show the board's
three columns side by side, phones show them as tabs. Forms are limited to
560 dp wide.

**How did you make it accessible?**
`Semantics` labels and headings for screen readers, live announcements on
status changes, 48 dp minimum tap targets (64 on the board), WCAG AA
contrast, layouts tested at 2× text, reduced-motion support and no reliance
on colour. Flutter's `meetsGuideline` checks run in the tests.

**How do you test a Flutter app?**
Unit tests for pure rules, widget tests that render a screen with
`tester.pumpWidget` and fake providers, and accessibility guideline checks.
Backend calls are replaced with `mocktail` mocks through provider overrides,
so tests are fast and don't need internet.

**How are API keys kept out of the code?**
They're passed at build time with `--dart-define-from-file=env.json` and read
with `String.fromEnvironment`. `env.json` is gitignored. Only public keys are
in the app; real secrets stay on the server.

**What's the difference between hot reload and hot restart?**
Hot reload injects changed code into the running app and keeps its state.
Hot restart reruns `main()` from scratch and loses state; it's needed after
changing things like `main()` or global initialisers.

**What would you improve on the Flutter side next?**
Localisation (Thai and English with `flutter_localizations`), offline caching
of menus, integration tests on a real device, and in-app payment screens.

---

## 16. Commands cheat sheet

| Command | What it does |
|---|---|
| `flutter pub get` | Download the packages in `pubspec.yaml`. |
| `dart run build_runner build` | Generate freezed, JSON and Riverpod code (`*.g.dart`, `*.freezed.dart`). |
| `dart run build_runner watch` | Keep regenerating while you edit. |
| `flutter run --dart-define-from-file=env.json` | Run on a connected phone or simulator with the keys. Press `r` for hot reload, `R` for hot restart. |
| `flutter analyze` | Static analysis and lint rules (`analysis_options.yaml`). |
| `flutter test` | Run all Flutter tests. |
| `flutter build apk --dart-define-from-file=env.json` | Build an Android release APK. |
| `flutter build ipa --dart-define-from-file=env.json` | Build an iOS release (needs Xcode and signing). |
| `dart run flutter_launcher_icons` | Regenerate app icons. |
| `dart run flutter_native_splash:create` | Regenerate the launch screen. |

---

## 17. Glossary

| Term | Meaning |
|---|---|
| **AsyncValue** | Riverpod's wrapper for async data: `AsyncLoading`, `AsyncError` or `AsyncData`. |
| **BuildContext** | A widget's location in the tree; used to look up theme, media query and navigation. |
| **build_runner** | Dart's code generation tool; runs freezed, json_serializable and riverpod_generator. |
| **Dart** | The programming language Flutter apps are written in. |
| **dispose** | `State` method called once when a widget is removed; used to cancel timers and subscriptions. |
| **Family** | A provider with a parameter, e.g. `orderProvider(id)`: one instance per id. |
| **freezed** | Package that generates immutable data classes with `copyWith` and equality. |
| **go_router** | Navigation package based on URL paths, with redirects and nested tab routes. |
| **Hot reload** | Updating the running app with code changes in about a second, keeping state. |
| **initState** | `State` method called once when a widget is first inserted. |
| **Impeller** | Flutter's rendering engine that draws every pixel on screen. |
| **keepAlive** | A Riverpod provider that isn't disposed when nothing watches it. |
| **Material 3** | Google's design system; the widget set qGo is styled from. |
| **Notifier** | A Riverpod class that holds state and exposes methods to change it (`CartController`). |
| **Plugin** | A Dart package with native Android/iOS code, e.g. camera or push. |
| **Provider** | A Riverpod object that creates, caches and shares a value that widgets can watch. |
| **ProviderScope** | The root widget that stores all providers' state; also where tests override them. |
| **pubspec.yaml** | The project file listing packages, fonts and assets. |
| **Repository** | The class in `data/` that talks to the backend for one feature. |
| **Sealed class** | A Dart class whose subclasses are all known, so `switch` can check every case. |
| **StatefulShellRoute** | go_router route for bottom-tab layouts where each tab keeps its own stack. |
| **Stream** | Many async values over time; used for live database data. |
| **Widget** | An immutable description of part of the UI. Everything on screen is a widget. |
| **Widget test** | A test that renders widgets in a fake environment and interacts with them. |
