import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qgo/core/errors/app_exception.dart';
import 'package:qgo/core/router/routes.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/theme/status_colors.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/core/widgets/reconnecting_banner.dart';
import 'package:qgo/core/widgets/tone_chip.dart';
import 'package:qgo/features/auth/presentation/auth_providers.dart';
import 'package:qgo/features/cart/domain/cart.dart';
import 'package:qgo/features/cart/presentation/cart_providers.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/domain/order_status.dart';
import 'package:qgo/features/orders/presentation/order_providers.dart';
import 'package:qgo/features/orders/presentation/orders_screen.dart';
import 'package:qgo/features/orders/presentation/reorder_flow.dart';
import 'package:qgo/features/orders/presentation/widgets/order_history_card.dart';
import 'package:qgo/features/stalls/domain/menu_item.dart';
import 'package:qgo/features/stalls/domain/stall.dart';
import 'package:qgo/features/stalls/presentation/stall_providers.dart';

// ---------------------------------------------------------------- fixtures

/// The test clock: lunchtime on the day of the active order.
final _now = DateTime(2026, 12, 1, 12, 30);

const _noodleBar = Stall(
  id: 'noodles',
  name: 'Noodle Bar',
  openFrom: ClockTime(10, 30),
  openUntil: ClockTime(14, 30),
);
const _chickenRice = Stall(
  id: 'chicken',
  name: 'Chicken Rice Corner',
  openFrom: ClockTime(10, 30),
  openUntil: ClockTime(14, 30),
);

Order _order(
  String id, {
  required String orderNo,
  required String stallId,
  required OrderStatus status,
  required DateTime slotTime,
  int delay = 0,
  int totalCents = 9500,
  List<OrderItem> items = const [],
}) => Order(
  id: id,
  orderNo: orderNo,
  stallId: stallId,
  slotId: 'slot-$id',
  slotTime: slotTime,
  status: status,
  totalCents: totalCents,
  qrToken: 'qr-$id',
  delayMinutes: delay,
  createdAt: slotTime.subtract(const Duration(minutes: 20)),
  items: items,
);

// Active: preparing, 12:40 slot pushed back 12 minutes.
final _active = _order(
  'a1',
  orderNo: 'A042',
  stallId: 'noodles',
  status: OrderStatus.preparing,
  slotTime: DateTime(2026, 12, 1, 12, 40),
  delay: 12,
);

// Past: collected yesterday at Chicken Rice Corner.
final _collected = _order(
  'p1',
  orderNo: 'C017',
  stallId: 'chicken',
  status: OrderStatus.collected,
  slotTime: DateTime(2026, 11, 30, 12, 40),
  totalCents: 10500,
);

// Past: cancelled at an unknown stall.
final _cancelled = _order(
  'p2',
  orderNo: 'X003',
  stallId: 'gone',
  status: OrderStatus.cancelled,
  slotTime: DateTime(2026, 11, 28, 11, 15),
  totalCents: 4000,
);

const _rice = MenuItem(
  id: 'rice',
  stallId: 'chicken',
  name: 'Khao Man Gai',
  priceCents: 5000,
);
const _soup = MenuItem(
  id: 'soup',
  stallId: 'chicken',
  name: 'Herbal Soup',
  priceCents: 2000,
);
const _boatNoodles = MenuItem(
  id: 'boat',
  stallId: 'noodles',
  name: 'Boat Noodles',
  priceCents: 4000,
);

/// [_collected] with its items, as `orderProvider` returns it. Prices are
/// the old ones: reorder must use today's menu prices instead.
final _collectedFull = _collected.copyWith(
  stallName: 'Chicken Rice Corner',
  items: const [
    OrderItem(
      id: 'i1',
      menuItemId: 'rice',
      name: 'Khao Man Gai',
      unitPriceCents: 4500,
      quantity: 2,
    ),
    OrderItem(
      id: 'i2',
      menuItemId: 'soup',
      name: 'Herbal Soup',
      unitPriceCents: 1500,
      quantity: 1,
    ),
    OrderItem(
      id: 'i3',
      menuItemId: 'special',
      name: 'Seasonal Special',
      unitPriceCents: 9000,
      quantity: 1,
    ),
  ],
);

const _fullMenu = [
  _rice,
  _soup,
  MenuItem(
    id: 'special',
    stallId: 'chicken',
    name: 'Seasonal Special',
    priceCents: 9500,
  ),
];

// ----------------------------------------------------------------- harness

GoRouter _router() => GoRouter(
  initialLocation: Routes.studentOrders,
  routes: [
    GoRoute(
      path: Routes.studentOrders,
      builder: (context, state) => const OrdersScreen(),
    ),
    GoRoute(
      path: '/s/orders/:orderId',
      builder: (context, state) =>
          Scaffold(body: Text('Tracker ${state.pathParameters['orderId']}')),
    ),
    GoRoute(
      path: Routes.studentHome,
      builder: (context, state) => const Scaffold(body: Text('Home')),
      routes: [
        GoRoute(
          path: 'cart',
          builder: (context, state) => const Scaffold(body: Text('Cart')),
        ),
      ],
    ),
  ],
);

Future<void> _pump(
  WidgetTester tester, {
  Stream<List<Order>> Function()? orders,
  Future<Order> Function()? fullOrder,
  Stream<List<MenuItem>> Function()? menu,
  Stream<DateTime> Function()? clock,
  List<Stall> stalls = const [_noodleBar, _chickenRice],
  ThemeMode mode = ThemeMode.light,
  // Tall enough that every card is built and checked.
  Size size = const Size(800, 2400),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        currentUserIdProvider.overrideWithValue('student-1'),
        myOrdersProvider.overrideWith(
          (ref) =>
              orders?.call() ?? Stream.value([_active, _collected, _cancelled]),
        ),
        stallsProvider.overrideWith((ref) => Stream.value(stalls)),
        clockProvider.overrideWith(
          (ref) => clock?.call() ?? Stream.value(_now),
        ),
        orderProvider('p1').overrideWith(
          (ref) => fullOrder?.call() ?? Future.value(_collectedFull),
        ),
        stallMenuProvider('chicken')
            .overrideWith((ref) => menu?.call() ?? Stream.value(_fullMenu)),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        routerConfig: _router(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

// Looked up from the app root: after reorder navigates to the cart, the
// Orders screen may no longer be in the tree.
ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

Cart _cart(WidgetTester tester) =>
    _container(tester).read(cartControllerProvider);

Finder _card(String orderId) => find.byKey(ValueKey('order-$orderId'));

Finder _reorderOn(String orderId) => find.descendant(
  of: _card(orderId),
  matching: find.widgetWithText(FilledButton, 'Reorder'),
);

Future<void> _tapReorder(WidgetTester tester, String orderId) async {
  await tester.tap(_reorderOn(orderId));
  await tester.pumpAndSettle();
}

double _top(WidgetTester tester, Finder f) => tester.getTopLeft(f).dy;

// ------------------------------------------------------------------- tests

void main() {
  group('order history', () {
    testWidgets('active orders sit above past orders', (tester) async {
      await _pump(tester);

      expect(find.text('Orders'), findsOneWidget);
      expect(find.text('ACTIVE'), findsOneWidget);
      expect(find.text('PAST'), findsOneWidget);

      final activeHeader = _top(tester, find.text('ACTIVE'));
      final active = _top(tester, _card('a1'));
      final pastHeader = _top(tester, find.text('PAST'));
      final collected = _top(tester, _card('p1'));
      final cancelled = _top(tester, _card('p2'));
      expect(activeHeader, lessThan(active));
      expect(active, lessThan(pastHeader));
      expect(pastHeader, lessThan(collected));
      expect(collected, lessThan(cancelled));
    });

    testWidgets('section titles are headings', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);

      expect(
        tester.getSemantics(find.text('Orders')),
        matchesSemantics(label: 'Orders', isHeader: true),
      );
      for (final title in ['ACTIVE', 'PAST']) {
        expect(
          tester.getSemantics(find.text(title)),
          matchesSemantics(label: title, isHeader: true),
        );
      }
      handle.dispose();
    });

    testWidgets('cards show number, stall, time, status and total', (
      tester,
    ) async {
      await _pump(tester);

      Finder inCard(String id, String text) =>
          find.descendant(of: _card(id), matching: find.text(text));

      expect(inCard('a1', '#A042'), findsOneWidget);
      expect(inCard('a1', 'Noodle Bar'), findsOneWidget);
      // The ready time is serif, read out as "Ready at 12:52".
      expect(
        find.descendant(
          of: _card('a1'),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Text &&
                w.data == '12:52' &&
                w.semanticsLabel == 'Ready at 12:52',
          ),
        ),
        findsOneWidget,
      );
      expect(inCard('a1', 'Preparing'), findsOneWidget);
      expect(inCard('a1', '฿95'), findsOneWidget);

      expect(inCard('p1', '#C017'), findsOneWidget);
      expect(inCard('p1', 'Chicken Rice Corner'), findsOneWidget);
      expect(inCard('p1', 'Mon 30 Nov · 12:40'), findsOneWidget);
      expect(inCard('p1', 'Collected'), findsOneWidget);
      expect(inCard('p1', '฿105'), findsOneWidget);

      // Unknown stall falls back to a generic name.
      expect(inCard('p2', 'Stall'), findsOneWidget);
      expect(inCard('p2', 'Sat 28 Nov · 11:15'), findsOneWidget);
      expect(inCard('p2', 'Cancelled'), findsOneWidget);
    });

    testWidgets('only past orders can be reordered', (tester) async {
      await _pump(tester);

      expect(_reorderOn('a1'), findsNothing);
      expect(_reorderOn('p1'), findsOneWidget);
      expect(_reorderOn('p2'), findsOneWidget);
      expect(tester.getSize(_reorderOn('p1')).height, greaterThanOrEqualTo(48));
    });

    testWidgets('a section with no orders is left out', (tester) async {
      await _pump(tester, orders: () => Stream.value([_collected]));

      expect(find.text('ACTIVE'), findsNothing);
      expect(find.text('PAST'), findsOneWidget);
    });

    testWidgets('tapping a card opens its tracker', (tester) async {
      await _pump(tester);

      await tester.tap(find.text('#A042'));
      await tester.pumpAndSettle();

      expect(find.text('Tracker a1'), findsOneWidget);
    });

    testWidgets('a status change moves the order from Active to Past', (
      tester,
    ) async {
      final controller = StreamController<List<Order>>()
        ..add([_active, _collected]);
      addTearDown(controller.close);
      await _pump(tester, orders: () => controller.stream);

      expect(find.text('ACTIVE'), findsOneWidget);
      expect(_reorderOn('a1'), findsNothing);

      controller.add([
        _active.copyWith(status: OrderStatus.collected),
        _collected,
      ]);
      await tester.pumpAndSettle();

      expect(find.text('ACTIVE'), findsNothing);
      expect(find.text('PAST'), findsOneWidget);
      expect(
        find.descendant(of: _card('a1'), matching: find.text('Collected')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _card('a1'),
          matching: find.text('Tue 1 Dec · 12:40'),
        ),
        findsOneWidget,
      );
      expect(_reorderOn('a1'), findsOneWidget);
    });

    testWidgets('pull to refresh reloads the orders', (tester) async {
      var loads = 0;
      await _pump(
        tester,
        orders: () {
          loads++;
          return Stream.value([_collected]);
        },
      );
      expect(loads, 1);

      await tester.fling(find.text('#C017'), const Offset(0, 1200), 1000);
      await tester.pumpAndSettle();

      expect(loads, 2);
      expect(find.text('#C017'), findsOneWidget);
    });

    testWidgets('no orders shows an empty state that leads to the stalls', (
      tester,
    ) async {
      await _pump(tester, orders: () => Stream.value(const []));

      expect(find.text('No orders yet'), findsOneWidget);
      expect(find.text('Your orders will show up here.'), findsOneWidget);

      await tester.tap(find.text('Browse stalls'));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('a failed load offers a retry that recovers', (tester) async {
      var fail = true;
      await _pump(
        tester,
        orders: () => fail
            ? Stream.error(const SocketException('offline'))
            : Stream.value([_collected]),
      );

      expect(find.text(kOfflineMessage), findsOneWidget);
      expect(find.text('#C017'), findsNothing);

      fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('#C017'), findsOneWidget);
    });
  });

  group('reorder', () {
    testWidgets('fills the cart at today’s prices and opens it', (
      tester,
    ) async {
      await _pump(tester);

      await _tapReorder(tester, 'p1');

      expect(find.text('Cart'), findsOneWidget);
      final cart = _cart(tester);
      expect(cart.stallId, 'chicken');
      expect(cart.stallName, 'Chicken Rice Corner');
      expect(
        cart.lines.map((l) => (l.item.id, l.quantity, l.item.priceCents)),
        [('rice', 2, 5000), ('soup', 1, 2000), ('special', 1, 9500)],
      );
    });

    testWidgets('shows progress and ignores taps while fetching', (
      tester,
    ) async {
      final loading = Completer<Order>();
      await _pump(tester, fullOrder: () => loading.future);

      await tester.tap(_reorderOn('p1'));
      await tester.pump();

      expect(
        find.descendant(
          of: _card('p1'),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<ButtonStyleButton>(_reorderOn('p1')).onPressed,
        isNull,
      );

      loading.complete(_collectedFull);
      await tester.pumpAndSettle();

      expect(find.text('Cart'), findsOneWidget);
    });

    testWidgets('missing dishes: Add the rest adds only what’s available', (
      tester,
    ) async {
      await _pump(
        tester,
        menu: () => Stream.value([_rice, _soup.copyWith(available: false)]),
      );

      await _tapReorder(tester, 'p1');

      expect(find.text('Some dishes aren’t available'), findsOneWidget);
      expect(find.text('• Herbal Soup'), findsOneWidget);
      expect(find.text('• Seasonal Special'), findsOneWidget);
      expect(find.text('• Khao Man Gai'), findsNothing);

      await tester.tap(find.text('Add the rest'));
      await tester.pumpAndSettle();

      expect(find.text('Cart'), findsOneWidget);
      expect(_cart(tester).lines.map((l) => (l.item.id, l.quantity)), [
        ('rice', 2),
      ]);
    });

    testWidgets('missing dishes: Cancel leaves the cart alone', (tester) async {
      await _pump(tester, menu: () => Stream.value(const [_rice]));

      await _tapReorder(tester, 'p1');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Some dishes aren’t available'), findsNothing);
      expect(find.byType(OrdersScreen), findsOneWidget);
      expect(_cart(tester).isEmpty, isTrue);
    });

    testWidgets('nothing available says so and leaves the cart alone', (
      tester,
    ) async {
      await _pump(
        tester,
        menu: () => Stream.value([_rice.copyWith(available: false)]),
      );

      await _tapReorder(tester, 'p1');

      expect(find.text(kNothingToReorderMessage), findsOneWidget);
      expect(find.text('Cart'), findsNothing);
      expect(_cart(tester).isEmpty, isTrue);
    });

    testWidgets('another stall’s cart: Keep cart keeps it', (tester) async {
      await _pump(tester);
      _container(tester)
          .read(cartControllerProvider.notifier)
          .add(_boatNoodles, stallName: 'Noodle Bar');

      await _tapReorder(tester, 'p1');

      expect(find.text('Start a new cart?'), findsOneWidget);
      expect(
        find.text('Your Noodle Bar cart will be cleared.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Keep cart'));
      await tester.pumpAndSettle();

      expect(find.text('Cart'), findsNothing);
      final cart = _cart(tester);
      expect(cart.stallId, 'noodles');
      expect(cart.lines.single.item.id, 'boat');
    });

    testWidgets('another stall’s cart: Start new cart replaces it', (
      tester,
    ) async {
      await _pump(tester);
      _container(tester)
          .read(cartControllerProvider.notifier)
          .add(_boatNoodles, stallName: 'Noodle Bar');

      await _tapReorder(tester, 'p1');
      await tester.tap(find.text('Start new cart'));
      await tester.pumpAndSettle();

      expect(find.text('Cart'), findsOneWidget);
      expect(_cart(tester).stallId, 'chicken');
      expect(_cart(tester).itemCount, 4);
    });

    testWidgets('same stall’s cart asks to replace it', (tester) async {
      await _pump(tester);
      _container(tester)
          .read(cartControllerProvider.notifier)
          .add(_soup, stallName: 'Chicken Rice Corner');

      await _tapReorder(tester, 'p1');

      expect(find.text('Replace your cart?'), findsOneWidget);
      await tester.tap(find.text('Replace cart'));
      await tester.pumpAndSettle();

      expect(find.text('Cart'), findsOneWidget);
      expect(_cart(tester).quantityOf('rice'), 2);
    });

    testWidgets('a failed fetch shows a friendly error', (tester) async {
      await _pump(
        tester,
        fullOrder: () => Future.error(const SocketException('offline')),
      );

      await _tapReorder(tester, 'p1');

      expect(find.widgetWithText(SnackBar, kOfflineMessage), findsOneWidget);
      expect(find.text('Cart'), findsNothing);
      expect(_cart(tester).isEmpty, isTrue);
      // The button is usable again.
      expect(
        tester.widget<ButtonStyleButton>(_reorderOn('p1')).onPressed,
        isNotNull,
      );
    });
  });

  group('late pickup', () {
    // Ready at 12:15, not collected yet.
    final waiting = _active.copyWith(
      status: OrderStatus.ready,
      delayMinutes: 0,
      readyAt: DateTime(2026, 12, 1, 12, 15),
    );
    final lateChip = find.descendant(
      of: _card('a1'),
      matching: find.byKey(const Key('order-late')),
    );

    testWidgets('a red Late chip and a nudge appear from 15 minutes after '
        'ready', (tester) async {
      final ticks = StreamController<DateTime>.broadcast();
      addTearDown(ticks.close);
      await _pump(
        tester,
        orders: () => Stream.value([waiting, _collected]),
        clock: () async* {
          yield DateTime(2026, 12, 1, 12, 29, 59);
          yield* ticks.stream;
        },
      );

      expect(
        find.descendant(of: _card('a1'), matching: find.text('Ready')),
        findsOneWidget,
      );
      expect(lateChip, findsNothing);
      expect(find.text('Late'), findsNothing);

      ticks.add(DateTime(2026, 12, 1, 12, 30));
      await tester.pumpAndSettle();

      expect(lateChip, findsOneWidget);
      expect(
        find.descendant(of: lateChip, matching: find.text('Late')),
        findsOneWidget,
      );
      final chip = tester.widget<ToneChip>(lateChip);
      expect(chip.tone, StatusTone.danger);
      // The status chip stays next to it.
      expect(
        find.descendant(of: _card('a1'), matching: find.text('Ready')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _card('a1'),
          matching: find.text('Waiting 15 min. Please collect it soon.'),
        ),
        findsOneWidget,
      );
      // Past orders are never late.
      expect(
        find.descendant(of: _card('p1'), matching: find.text('Late')),
        findsNothing,
      );
    });

    testWidgets('a collected order is not late, however long ago it was '
        'ready', (tester) async {
      await _pump(
        tester,
        orders: () =>
            Stream.value([waiting.copyWith(status: OrderStatus.collected)]),
        clock: () => Stream.value(DateTime(2026, 12, 1, 14)),
      );

      expect(find.text('Late'), findsNothing);
    });

    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('meets contrast guidelines (${mode.name})', (tester) async {
        final handle = tester.ensureSemantics();
        await _pump(
          tester,
          orders: () => Stream.value([waiting, _collected]),
          mode: mode,
        );

        expect(lateChip, findsOneWidget);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  });

  testWidgets('a dropped connection keeps the orders under a Reconnecting '
      'banner', (tester) async {
    final controller = StreamController<List<Order>>()
      ..add([_active, _collected]);
    addTearDown(controller.close);
    await _pump(tester, orders: () => controller.stream);
    expect(find.byType(ReconnectingBanner), findsNothing);

    controller.addError(const SocketException('offline'));
    await tester.pumpAndSettle();

    expect(find.byType(ReconnectingBanner), findsOneWidget);
    expect(find.text('Reconnecting…'), findsOneWidget);
    expect(_card('a1'), findsOneWidget);
    expect(_card('p1'), findsOneWidget);
    expect(find.text(kOfflineMessage), findsNothing);
    expect(
      tester.getTopLeft(find.byType(ReconnectingBanner)).dy,
      lessThan(_top(tester, find.text('ACTIVE'))),
    );

    controller.add([_collected]);
    await tester.pumpAndSettle();
    expect(find.byType(ReconnectingBanner), findsNothing);
    expect(_card('a1'), findsNothing);
  });

  testWidgets('long names and 2× text fit 360×800 without overflowing', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const longName =
        'Grandma Somchai’s Original Boat Noodles & Crispy Pork Kitchen';
    expect(longName.length, greaterThanOrEqualTo(60));
    final orders = [
      _active.copyWith(
        status: OrderStatus.ready,
        readyAt: _now.subtract(const Duration(minutes: 40)),
        totalCents: 123400,
      ),
      _active.copyWith(id: 'a2', orderNo: 'A043'),
      _collected.copyWith(stallId: 'noodles'),
      _cancelled.copyWith(id: 'p3', status: OrderStatus.noShow),
    ];
    await _pump(
      tester,
      orders: () => Stream.value(orders),
      stalls: [
        _noodleBar.copyWith(name: longName),
        _chickenRice,
      ],
      size: const Size(360, 800),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Late'), findsOneWidget);

    for (var i = 0; i < 10; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(find.text('#X003'), findsOneWidget);
  });

  testWidgets('the last order scrolls clear of the floating nav', (
    tester,
  ) async {
    // On a tab root the shell extends the body under the nav, so the nav's
    // height arrives as bottom padding.
    const navInset = 120.0;
    tester.view.padding = const FakeViewPadding(bottom: navInset);
    addTearDown(tester.view.resetPadding);
    await _pump(tester, size: const Size(400, 700));

    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    expect(
      tester.getBottomLeft(_card('p2')).dy,
      lessThanOrEqualTo(700 - navInset),
    );
  });

  test('past dates are formatted by hand, locale-free', () {
    expect(formatOrderDate(DateTime(2026, 12, 1, 12, 40)), 'Tue 1 Dec · 12:40');
    expect(formatOrderDate(DateTime(2027, 1, 3, 9, 5)), 'Sun 3 Jan · 09:05');
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('meets tap target and contrast guidelines (${mode.name})', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, mode: mode);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('empty state meets guidelines (${mode.name})', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, orders: () => Stream.value(const []), mode: mode);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }
}
