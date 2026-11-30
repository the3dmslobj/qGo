// Portfolio screenshot generator: renders real qGo screens with fake data
// and writes PNGs to docs/screenshots/, in light and dark mode.
//
//   flutter test tool/screenshots
//
// Not part of the normal `flutter test` run (which only scans test/). Real
// Roboto and Material Icons fonts are loaded from the Flutter SDK cache so
// the text isn't drawn with the test font.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/core/router/routes.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/core/widgets/app_shell.dart';
import 'package:qgo/features/auth/presentation/auth_providers.dart';
import 'package:qgo/features/cart/presentation/cart_providers.dart';
import 'package:qgo/features/cart/presentation/cart_screen.dart';
import 'package:qgo/features/orders/data/order_repository.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/domain/order_status.dart';
import 'package:qgo/features/orders/presentation/order_providers.dart';
import 'package:qgo/features/orders/presentation/order_tracker_screen.dart';
import 'package:qgo/features/slots/domain/slot.dart';
import 'package:qgo/features/slots/presentation/slot_providers.dart';
import 'package:qgo/features/staff/data/staff_repository.dart';
import 'package:qgo/features/staff/presentation/board_screen.dart';
import 'package:qgo/features/staff/presentation/staff_providers.dart';
import 'package:qgo/features/stalls/domain/menu_item.dart';
import 'package:qgo/features/stalls/domain/stall.dart';
import 'package:qgo/features/stalls/presentation/stall_menu_screen.dart';
import 'package:qgo/features/stalls/presentation/stall_providers.dart';
import 'package:qgo/features/stalls/presentation/stalls_screen.dart';

const _outDir = 'docs/screenshots';

/// 1080 × 2340 px at 3x: a typical modern Android phone.
const _phone = Size(360, 780);
const _phoneRatio = 3.0;

/// 2560 × 1600 px at 2x: a 10" tablet in landscape.
const _tablet = Size(1280, 800);
const _tabletRatio = 2.0;

/// Height of the fake status bar drawn over the top of each screenshot.
const _statusBarHeight = 28.0;

// ---------------------------------------------------------------------------
// Fake data
// ---------------------------------------------------------------------------

DateTime _at(int hour, int minute) => DateTime(2026, 12, 1, hour, minute);

const _noodles = Stall(
  id: 'noodles',
  name: 'Noodle Bar',
  description: 'Boat noodles, tom yum and wonton soup',
  openFrom: ClockTime(10, 30),
  openUntil: ClockTime(14, 30),
  prepMinutes: 10,
  sortOrder: 1,
);
const _chicken = Stall(
  id: 'chicken',
  name: 'Khao Man Gai Corner',
  description: 'Hainanese chicken rice, steamed or fried',
  openFrom: ClockTime(10, 0),
  openUntil: ClockTime(15, 0),
  prepMinutes: 10,
  sortOrder: 2,
);
const _somTam = Stall(
  id: 'somtam',
  name: 'Som Tam Station',
  description: 'Papaya salad, grilled chicken and sticky rice',
  openFrom: ClockTime(10, 30),
  openUntil: ClockTime(14, 30),
  prepMinutes: 15,
  sortOrder: 3,
);
const _smoothies = Stall(
  id: 'smoothies',
  name: 'Smoothie Lab',
  description: 'Fresh fruit smoothies and iced coffee',
  openFrom: ClockTime(13, 0),
  openUntil: ClockTime(17, 0),
  sortOrder: 4,
);
const _stalls = [_noodles, _chicken, _somTam, _smoothies];

/// Today's 10-minute slots for [stall], 8 places each, with [booked] places
/// taken (per slot time).
List<Slot> _slotsFor(Stall stall, int Function(DateTime time) booked) {
  final slots = <Slot>[];
  var time = stall.openFrom.on(_at(0, 0));
  final last = stall.openUntil.on(_at(0, 0));
  while (time.isBefore(last)) {
    slots.add(
      Slot(
        id: '${stall.id}-${time.hour}${time.minute.toString().padLeft(2, '0')}',
        stallId: stall.id,
        slotTime: time,
        capacity: 8,
        booked: booked(time),
      ),
    );
    time = time.add(const Duration(minutes: 10));
  }
  return slots;
}

/// Places taken in the chicken rice stall's slots, by start time; the rest
/// have 2 taken. 12:50 is already full.
const _chickenBooked = {
  '12:40': 6,
  '12:50': 8,
  '13:00': 5,
  '13:10': 6,
  '13:20': 4,
  '13:30': 7,
  '13:40': 3,
};

/// Quiet noodles, busy chicken rice (a quarter of the next hour open), very
/// busy som tam.
final _slots = [
  ..._slotsFor(_noodles, (t) => t.minute % 20 == 0 ? 3 : 1),
  ..._slotsFor(
    _chicken,
    (t) =>
        _chickenBooked['${t.hour}:${t.minute.toString().padLeft(2, '0')}'] ?? 2,
  ),
  ..._slotsFor(_somTam, (t) => t.minute % 20 == 0 ? 8 : 7),
  ..._slotsFor(_smoothies, (_) => 0),
];

const _chickenMenu = [
  MenuItem(
    id: 'kmg',
    stallId: 'chicken',
    name: 'Khao Man Gai',
    description: 'Poached chicken, garlic rice, ginger-soy sauce',
    priceCents: 4500,
    category: 'Rice',
    sortOrder: 1,
  ),
  MenuItem(
    id: 'kmg-fried',
    stallId: 'chicken',
    name: 'Fried Chicken Rice',
    description: 'Crispy chicken thigh, sweet chilli sauce',
    priceCents: 5000,
    category: 'Rice',
    sortOrder: 2,
  ),
  MenuItem(
    id: 'kmg-xl',
    stallId: 'chicken',
    name: 'Khao Man Gai (Large)',
    description: 'Extra chicken and rice',
    priceCents: 6500,
    category: 'Rice',
    available: false,
    sortOrder: 3,
  ),
  MenuItem(
    id: 'soup',
    stallId: 'chicken',
    name: 'Winter Melon Soup',
    priceCents: 1500,
    category: 'Sides',
    sortOrder: 4,
  ),
  MenuItem(
    id: 'egg',
    stallId: 'chicken',
    name: 'Soy-Braised Egg',
    priceCents: 1000,
    category: 'Sides',
    sortOrder: 5,
  ),
  MenuItem(
    id: 'tea',
    stallId: 'chicken',
    name: 'Thai Iced Tea',
    priceCents: 2500,
    category: 'Drinks',
    sortOrder: 6,
  ),
];

MenuItem _menuItem(String id) => _chickenMenu.firstWhere((m) => m.id == id);

/// The student's order, being prepared for the 13:00 slot.
final _order = Order(
  id: 'o-a042',
  orderNo: 'A042',
  stallId: 'chicken',
  slotId: 'chicken-1300',
  slotTime: _at(13, 0),
  status: OrderStatus.preparing,
  note: 'Less rice, please',
  totalCents: 11500,
  qrToken: 'qgo-demo-a042-7f3c9e',
  createdAt: _at(12, 32),
  stallName: 'Khao Man Gai Corner',
  items: const [
    OrderItem(
      id: 'i1',
      menuItemId: 'kmg',
      name: 'Khao Man Gai',
      unitPriceCents: 4500,
      quantity: 2,
    ),
    OrderItem(
      id: 'i2',
      menuItemId: 'tea',
      name: 'Thai Iced Tea',
      unitPriceCents: 2500,
      quantity: 1,
    ),
  ],
);

Order _boardOrder(
  String no,
  OrderStatus status, {
  required int hour,
  required int minute,
  required String customer,
  int delay = 0,
  String? note,
  int totalCents = 4500,
}) => Order(
  id: 'o-$no',
  orderNo: no,
  stallId: 'chicken',
  slotId: 'chicken-$hour$minute',
  slotTime: _at(hour, minute),
  status: status,
  totalCents: totalCents,
  qrToken: 'qr-$no',
  delayMinutes: delay,
  note: note,
  customerName: customer,
  createdAt: _at(12, 0),
);

// The board's clock says 12:31.
final _boardOrders = [
  _boardOrder(
    'A047',
    OrderStatus.placed,
    hour: 12,
    minute: 50,
    customer: 'Ploy',
    note: 'No chilli please',
    totalCents: 9000,
  ),
  _boardOrder('A048', OrderStatus.placed, hour: 13, minute: 0, customer: 'Ken'),
  _boardOrder(
    'A045',
    OrderStatus.accepted,
    hour: 12,
    minute: 40,
    customer: 'Mai',
    totalCents: 6000,
  ),
  _boardOrder(
    'A043',
    OrderStatus.preparing,
    hour: 12,
    minute: 30,
    customer: 'Arthit',
    delay: 5,
    totalCents: 7000,
  ),
  _boardOrder(
    'A044',
    OrderStatus.preparing,
    hour: 12,
    minute: 40,
    customer: 'Nina',
  ),
  _boardOrder(
    'A041',
    OrderStatus.ready,
    hour: 12,
    minute: 20,
    customer: 'Beam',
    totalCents: 5000,
  ),
  _boardOrder(
    'A039',
    OrderStatus.collected,
    hour: 12,
    minute: 10,
    customer: 'Fah',
  ),
];

List<OrderItem> _boardItems(String orderId) => switch (orderId) {
  'o-A047' => const [
    OrderItem(id: 'a', name: 'Khao Man Gai', unitPriceCents: 4500, quantity: 2),
  ],
  'o-A045' => const [
    OrderItem(id: 'a', name: 'Khao Man Gai', unitPriceCents: 4500, quantity: 1),
    OrderItem(
      id: 'b',
      name: 'Winter Melon Soup',
      unitPriceCents: 1500,
      quantity: 1,
    ),
  ],
  'o-A043' => const [
    OrderItem(
      id: 'a',
      name: 'Fried Chicken Rice',
      unitPriceCents: 5000,
      quantity: 1,
    ),
    OrderItem(
      id: 'b',
      name: 'Soy-Braised Egg',
      unitPriceCents: 1000,
      quantity: 2,
    ),
  ],
  'o-A041' => const [
    OrderItem(
      id: 'a',
      name: 'Fried Chicken Rice',
      unitPriceCents: 5000,
      quantity: 1,
    ),
  ],
  _ => const [
    OrderItem(id: 'a', name: 'Khao Man Gai', unitPriceCents: 4500, quantity: 1),
  ],
};

class _MockOrderRepository extends Mock implements OrderRepository {}

class _MockStaffRepository extends Mock implements StaffRepository {}

// ---------------------------------------------------------------------------
// App harness
// ---------------------------------------------------------------------------

Widget _placeholder(BuildContext context, GoRouterState state) =>
    const Scaffold(body: SizedBox.shrink());

/// Mirrors the app's real route tree (student and staff shells with the
/// bottom navigation bar), minus auth redirects.
GoRouter _router(String initialLocation) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) =>
          AppShell(shell: shell, destinations: AppShell.studentDestinations),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.studentHome,
              builder: (context, state) => const StallsScreen(),
              routes: [
                GoRoute(
                  path: 'stalls/:stallId',
                  builder: (context, state) => StallMenuScreen(
                    stallId: state.pathParameters['stallId']!,
                  ),
                ),
                GoRoute(
                  path: 'cart',
                  builder: (context, state) => const CartScreen(),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.studentOrders,
              builder: _placeholder,
              routes: [
                GoRoute(
                  path: ':orderId',
                  builder: (context, state) => OrderTrackerScreen(
                    orderId: state.pathParameters['orderId']!,
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.studentProfile, builder: _placeholder)],
        ),
      ],
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) =>
          AppShell(shell: shell, destinations: AppShell.staffDestinations),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: Routes.staffBoard,
              builder: (context, state) => const StaffBoardScreen(),
              routes: [GoRoute(path: 'orders/:orderId', builder: _placeholder)],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.staffMenu, builder: _placeholder)],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.staffSettings, builder: _placeholder)],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: Routes.staffProfile, builder: _placeholder)],
        ),
      ],
    ),
  ],
);

/// Every provider that would otherwise reach Supabase, with fake data.
List<Override> _overrides(DateTime now) => [
  currentUserIdProvider.overrideWithValue('student-1'),
  clockProvider.overrideWith((ref) => Stream.value(now)),
  stallsProvider.overrideWith((ref) => Stream.value(_stalls)),
  todaySlotsProvider.overrideWith((ref) => Stream.value(_slots)),
  for (final stall in _stalls)
    stallMenuProvider(stall.id).overrideWith(
      (ref) => Stream.value(stall.id == _chicken.id ? _chickenMenu : const []),
    ),
  orderRepositoryProvider.overrideWithValue(_MockOrderRepository()),
  liveOrderProvider(_order.id).overrideWith((ref) => Stream.value(_order)),
  orderProvider(_order.id).overrideWith((ref) async => _order),
  staffStallIdProvider.overrideWithValue(_chicken.id),
  myStallProvider.overrideWith((ref) async => _chicken),
  stallOrdersProvider.overrideWith((ref) => Stream.value(_boardOrders)),
  for (final o in _boardOrders)
    orderItemsProvider(o.id).overrideWith((ref) async => _boardItems(o.id)),
  staffRepositoryProvider.overrideWithValue(_MockStaffRepository()),
];

/// A minimal Android-style status bar, so the shots read as a phone.
class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.time});

  final DateTime time;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    final label =
        '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
    return IgnorePointer(
      child: Material(
        type: MaterialType.transparency,
        child: SizedBox(
          height: _statusBarHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
                const Spacer(),
                Icon(Icons.signal_cellular_alt_rounded, size: 15, color: color),
                const SizedBox(width: 4),
                Icon(Icons.wifi_rounded, size: 15, color: color),
                const SizedBox(width: 4),
                Icon(Icons.battery_5_bar_rounded, size: 15, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Families tried, in order, for characters Roboto lacks (the baht sign).
const _fallbackFamilies = ['QgoFallback'];

TextStyle? _withFallbackStyle(TextStyle? style) =>
    style?.copyWith(fontFamilyFallback: _fallbackFamilies);

WidgetStateProperty<TextStyle?>? _withFallbackProperty(
  WidgetStateProperty<TextStyle?>? property,
) => property == null
    ? null
    : WidgetStateProperty.resolveWith(
        (states) => _withFallbackStyle(property.resolve(states)),
      );

ButtonStyle? _withFallbackButton(ButtonStyle? style) =>
    style?.copyWith(textStyle: _withFallbackProperty(style.textStyle));

/// [theme] with a fallback font on its text styles. Roboto has no "฿", and
/// tests have no system font fallback, so prices would show a missing-glyph
/// box otherwise.
ThemeData _withFallback(ThemeData theme) => theme.copyWith(
  textTheme: theme.textTheme.apply(fontFamilyFallback: _fallbackFamilies),
  primaryTextTheme: theme.primaryTextTheme.apply(
    fontFamilyFallback: _fallbackFamilies,
  ),
  appBarTheme: theme.appBarTheme.copyWith(
    titleTextStyle: _withFallbackStyle(theme.appBarTheme.titleTextStyle),
    toolbarTextStyle: _withFallbackStyle(theme.appBarTheme.toolbarTextStyle),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: _withFallbackButton(theme.filledButtonTheme.style),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: _withFallbackButton(theme.outlinedButtonTheme.style),
  ),
  textButtonTheme: TextButtonThemeData(
    style: _withFallbackButton(theme.textButtonTheme.style),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: _withFallbackButton(theme.elevatedButtonTheme.style),
  ),
  navigationBarTheme: theme.navigationBarTheme.copyWith(
    labelTextStyle: _withFallbackProperty(
      theme.navigationBarTheme.labelTextStyle,
    ),
  ),
  chipTheme: theme.chipTheme.copyWith(
    labelStyle: _withFallbackStyle(theme.chipTheme.labelStyle),
    secondaryLabelStyle: _withFallbackStyle(
      theme.chipTheme.secondaryLabelStyle,
    ),
  ),
);

final _boundaryKey = GlobalKey();

/// Pumps the app at [location] and writes `docs/screenshots/<name>_<mode>.png`.
Future<void> _shoot(
  WidgetTester tester, {
  required String name,
  required String location,
  required DateTime now,
  Size size = _phone,
  double pixelRatio = _phoneRatio,
  Future<void> Function(ProviderContainer container)? prepare,
}) async {
  // Touch-style focus: no keyboard focus rings on buttons.
  FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTouch;
  // flutter_test replaces elevation shadows with black outlines; draw real
  // ones (restored below, as the test binding checks it).
  debugDisableShadows = false;
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    tester.view
      ..physicalSize = size * pixelRatio
      ..devicePixelRatio = pixelRatio
      ..padding = FakeViewPadding(top: _statusBarHeight * pixelRatio);
    tester.platformDispatcher.platformBrightnessTestValue =
        mode == ThemeMode.dark ? Brightness.dark : Brightness.light;

    final container = ProviderContainer(
      overrides: _overrides(now),
      retry: (_, _) => null,
    );
    if (prepare != null) await prepare(container);
    final router = _router(location);

    await tester.pumpWidget(
      RepaintBoundary(
        key: _boundaryKey,
        child: UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: _withFallback(AppTheme.light),
            darkTheme: _withFallback(AppTheme.dark),
            themeMode: mode,
            routerConfig: router,
            builder: (context, child) => Stack(
              children: [
                child!,
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _StatusBar(time: now),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Let streams emit, futures resolve and route transitions finish. Some
    // screens animate forever (live indicators), so don't wait to settle.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final file = File('$_outDir/${name}_${mode.name}.png');
    await tester.runAsync(() async {
      final boundary =
          _boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
    });

    // Unmount before the next run so timers and streams are torn down.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    router.dispose();
    container.dispose();
  }

  debugDisableShadows = true;
  FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic;
  tester.view.reset();
  tester.platformDispatcher.clearPlatformBrightnessTestValue();
}

// ---------------------------------------------------------------------------
// Fonts
// ---------------------------------------------------------------------------

/// The Flutter SDK's `bin/cache/artifacts/material_fonts` folder.
Directory _materialFonts() {
  final candidates = <Directory>[
    if (Platform.environment['FLUTTER_ROOT'] case final root?)
      Directory('$root/bin/cache/artifacts/material_fonts'),
  ];
  // flutter_tester lives under <sdk>/bin/cache/artifacts/engine/<platform>/.
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 6; i++) {
    candidates.add(Directory('${dir.path}/material_fonts'));
    candidates.add(Directory('${dir.path}/artifacts/material_fonts'));
    dir = dir.parent;
  }
  return candidates.firstWhere(
    (d) => File('${d.path}/Roboto-Regular.ttf').existsSync(),
    orElse: () => throw StateError(
      'Could not find the Flutter SDK material_fonts folder; '
      'run `flutter precache` or set FLUTTER_ROOT.',
    ),
  );
}

Future<void> _loadFonts() async {
  final dir = _materialFonts().path;
  Future<ByteData> read(String file) async =>
      ByteData.sublistView(File('$dir/$file').readAsBytesSync());

  final roboto = FontLoader('Roboto');
  for (final weight in [
    'Thin',
    'Light',
    'Regular',
    'Medium',
    'Bold',
    'Black',
    'Italic',
    'MediumItalic',
    'BoldItalic',
  ]) {
    roboto.addFont(read('Roboto-$weight.ttf'));
  }
  await roboto.load();

  final icons = FontLoader('MaterialIcons')
    ..addFont(read('MaterialIcons-Regular.otf'));
  await icons.load();

  final fallback = _fallbackFonts();
  if (fallback.isEmpty) {
    stderr.writeln(
      'No fallback font with "฿" found; prices will show a missing glyph.',
    );
    return;
  }
  final loader = FontLoader(_fallbackFamilies.single);
  for (final font in fallback) {
    loader.addFont(Future.value(font));
  }
  await loader.load();
}

/// A regular and a bold font that have the baht sign, from the host system:
/// Helvetica on macOS, Noto Sans Thai on Linux.
List<ByteData> _fallbackFonts() {
  const helvetica = '/System/Library/Fonts/Helvetica.ttc';
  if (File(helvetica).existsSync()) {
    final collection = File(helvetica).readAsBytesSync();
    // Faces 0 and 1 of the collection are Helvetica Regular and Bold.
    return [_faceOf(collection, 0), _faceOf(collection, 1)];
  }
  return [
    for (final path in [
      '/usr/share/fonts/truetype/noto/NotoSansThai-Regular.ttf',
      '/usr/share/fonts/truetype/noto/NotoSansThai-Bold.ttf',
    ])
      if (File(path).existsSync())
        ByteData.sublistView(File(path).readAsBytesSync()),
  ];
}

/// Face [index] of a TrueType collection as a standalone font.
///
/// The engine only loads the first face of a `.ttc`. Table offsets in a
/// collection are absolute, so copying face [index]'s table directory over
/// the collection header yields a valid single font with the same bytes.
ByteData _faceOf(Uint8List collection, int index) {
  final data = ByteData.sublistView(collection);
  final offset = data.getUint32(12 + 4 * index);
  final tables = data.getUint16(offset + 4);
  final directory = collection.sublist(offset, offset + 12 + 16 * tables);
  final font = Uint8List.fromList(collection)..setAll(0, directory);
  return ByteData.sublistView(font);
}

// ---------------------------------------------------------------------------
// Screens
// ---------------------------------------------------------------------------

void main() {
  setUpAll(_loadFonts);

  testWidgets('1. stalls home', (tester) async {
    await _shoot(
      tester,
      name: '1_stalls',
      location: Routes.studentHome,
      now: _at(12, 31),
    );
  });

  testWidgets('2. stall menu with sold-out item and cart bar', (tester) async {
    await _shoot(
      tester,
      name: '2_stall_menu',
      location: Routes.stallMenu(_chicken.id),
      now: _at(12, 31),
      prepare: (container) async {
        container.read(cartControllerProvider.notifier)
          ..add(_menuItem('kmg'), stallName: _chicken.name)
          ..add(_menuItem('kmg'), stallName: _chicken.name)
          ..add(_menuItem('tea'), stallName: _chicken.name);
      },
    );
  });

  testWidgets('3. cart with a pickup slot selected', (tester) async {
    await _shoot(
      tester,
      name: '3_cart',
      location: Routes.cart,
      now: _at(12, 31),
      prepare: (container) async {
        container.read(cartControllerProvider.notifier)
          ..add(_menuItem('kmg'), stallName: _chicken.name)
          ..add(_menuItem('kmg'), stallName: _chicken.name)
          ..add(_menuItem('tea'), stallName: _chicken.name)
          ..setNote('Less rice, please')
          ..selectSlot('chicken-1300');
      },
    );
  });

  testWidgets('4. live order tracker, preparing', (tester) async {
    await _shoot(
      tester,
      name: '4_order_tracker',
      location: Routes.order(_order.id),
      now: _at(12, 47),
    );
  });

  testWidgets('5. staff order board', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    // New-order sounds and haptics go nowhere.
    messenger.setMockMethodCallHandler(SystemChannels.platform, (_) async {
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await _shoot(
      tester,
      name: '5_staff_board',
      location: Routes.staffBoard,
      now: _at(12, 31),
    );
    await _shoot(
      tester,
      name: '6_staff_board_tablet',
      location: Routes.staffBoard,
      now: _at(12, 31),
      size: _tablet,
      pixelRatio: _tabletRatio,
    );
  });
}
