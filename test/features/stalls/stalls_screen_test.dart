import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qgo/core/router/routes.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/core/widgets/reconnecting_banner.dart';
import 'package:qgo/features/auth/presentation/auth_providers.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/domain/order_status.dart';
import 'package:qgo/features/orders/presentation/order_providers.dart';
import 'package:qgo/features/slots/domain/slot.dart';
import 'package:qgo/features/slots/presentation/slot_providers.dart';
import 'package:qgo/features/stalls/domain/stall.dart';
import 'package:qgo/features/stalls/presentation/stall_providers.dart';
import 'package:qgo/features/stalls/presentation/stalls_screen.dart';

const _open = Stall(
  id: 'a',
  name: 'Noodle Bar',
  description: 'Boat noodles',
  openFrom: ClockTime(10, 30),
  openUntil: ClockTime(14, 30),
  prepMinutes: 10,
);
const _paused = Stall(
  id: 'b',
  name: 'Krapow & Rice',
  openFrom: ClockTime(10, 30),
  openUntil: ClockTime(14, 30),
  paused: true,
);
const _closed = Stall(
  id: 'c',
  name: 'Late Opener',
  openFrom: ClockTime(13, 0),
  openUntil: ClockTime(16, 0),
);

const _booked = Stall(
  id: 'd',
  name: 'Som Tam Station',
  openFrom: ClockTime(10, 30),
  openUntil: ClockTime(14, 30),
);

Slot _slot(String stallId, int hour, int minute, {int booked = 0}) => Slot(
  id: '$stallId-$hour$minute',
  stallId: stallId,
  slotTime: DateTime(2026, 12, 1, hour, minute),
  capacity: 8,
  booked: booked,
);

Order _order(
  String id,
  String no, {
  OrderStatus status = OrderStatus.preparing,
  int minute = 42,
  int delay = 0,
  String? stallName = 'Noodle Bar',
}) => Order(
  id: id,
  orderNo: no,
  stallId: 'a',
  slotId: 'slot-$id',
  slotTime: DateTime(2026, 12, 1, 12, minute),
  status: status,
  totalCents: 4000,
  qrToken: 'qr-$id',
  delayMinutes: delay,
  stallName: stallName,
);

List<Override> _overrides(
  Stream<List<Stall>> stalls, {
  List<Slot> slots = const [],
  Stream<List<Slot>>? slotStream,
  List<Order> orders = const [],
  DateTime? now,
}) => [
  currentUserIdProvider.overrideWithValue('student-1'),
  stallsProvider.overrideWith((ref) => stalls),
  todaySlotsProvider.overrideWith((ref) => slotStream ?? Stream.value(slots)),
  myOrdersProvider.overrideWith((ref) => Stream.value(orders)),
  clockProvider.overrideWith(
    (ref) => Stream.value(now ?? DateTime(2026, 12, 1, 12, 31)),
  ),
];

Widget _app(
  Stream<List<Stall>> stalls, {
  ThemeMode mode = ThemeMode.light,
  List<Slot> slots = const [],
  Stream<List<Slot>>? slotStream,
  List<Order> orders = const [],
  DateTime? now,
}) => ProviderScope(
  retry: (_, _) => null,
  overrides: _overrides(
    stalls,
    slots: slots,
    slotStream: slotStream,
    orders: orders,
    now: now,
  ),
  child: MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: mode,
    home: const StallsScreen(),
  ),
);

/// The home inside a router, so taps on the live-order row can navigate.
Widget _routedApp(List<Order> orders) => ProviderScope(
  retry: (_, _) => null,
  overrides: _overrides(Stream.value([_open]), orders: orders),
  child: MaterialApp.router(
    theme: AppTheme.light,
    routerConfig: GoRouter(
      initialLocation: Routes.studentHome,
      routes: [
        GoRoute(
          path: Routes.studentHome,
          builder: (_, _) => const StallsScreen(),
        ),
        GoRoute(
          path: Routes.studentOrders,
          builder: (_, _) => const Text('Orders tab'),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, state) =>
                  Text('Order ${state.pathParameters['id']}'),
            ),
          ],
        ),
      ],
    ),
  ),
);

void main() {
  testWidgets('shows load badge and earliest pickup for open stalls', (
    tester,
  ) async {
    await tester.pumpWidget(_app(Stream.value([_open])));
    await tester.pump();

    expect(find.text('Noodle Bar'), findsOneWidget);
    expect(find.text('Quiet'), findsOneWidget);
    expect(find.text('from 12:50'), findsOneWidget);
  });

  testWidgets('screen readers hear the full earliest pickup', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(Stream.value([_open])));
    await tester.pump();

    expect(find.bySemanticsLabel(RegExp('Earliest pickup 12:50')), findsOne);
    handle.dispose();
  });

  testWidgets('the top greets by time of day', (tester) async {
    await tester.pumpWidget(_app(Stream.value([_open])));
    await tester.pump();

    expect(find.text('GOOD AFTERNOON'), findsOneWidget);
    expect(find.text('What’s for lunch?'), findsOneWidget);
  });

  test('greetingFor follows the clock', () {
    expect(greetingFor(DateTime(2026, 12, 1, 8)), 'Good morning');
    expect(greetingFor(DateTime(2026, 12, 1, 11, 59)), 'Good morning');
    expect(greetingFor(DateTime(2026, 12, 1, 12)), 'Good afternoon');
    expect(greetingFor(DateTime(2026, 12, 1, 16, 59)), 'Good afternoon');
    expect(greetingFor(DateTime(2026, 12, 1, 17)), 'Good evening');
  });

  testWidgets('with slots, earliest pickup is the first slot with room', (
    tester,
  ) async {
    // 12:31 + 10 minutes prep: 12:40 is too soon, 12:50 is full.
    await tester.pumpWidget(
      _app(
        Stream.value([_open]),
        slots: [
          _slot('a', 12, 40),
          _slot('a', 12, 50, booked: 8),
          _slot('a', 13, 0, booked: 6),
          _slot('a', 13, 10),
        ],
      ),
    );
    await tester.pump();

    expect(find.text('from 13:00'), findsOneWidget);
    // Next hour (12:40, 12:50, 13:00, 13:10): 18 of 32 places left.
    expect(find.text('Quiet'), findsOneWidget);
  });

  testWidgets('the load badge comes from how full the next hour is', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Stream.value([_open]),
        slots: [
          _slot('a', 12, 50, booked: 8),
          _slot('a', 13, 0, booked: 6),
          _slot('a', 13, 10, booked: 4),
        ],
      ),
    );
    await tester.pump();

    // 6 of 24 places left in the next hour: 25%.
    expect(find.text('Busy'), findsOneWidget);
    expect(find.text('from 13:00'), findsOneWidget);
  });

  testWidgets('a stall whose remaining slots are all full says so', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Stream.value([_open, _booked]),
        slots: [
          _slot('a', 12, 50),
          // A slot too soon to pick doesn't count, even with room.
          _slot('d', 12, 40),
          _slot('d', 12, 50, booked: 8),
          _slot('d', 13, 0, booked: 8),
        ],
      ),
    );
    await tester.pump();

    expect(find.text('Full today'), findsOneWidget);
    expect(find.text('Every pickup time today is taken.'), findsOneWidget);
    // The other stall is unaffected.
    expect(find.text('from 12:50'), findsOneWidget);
  });

  testWidgets('paused and closed stalls say so', (tester) async {
    await tester.pumpWidget(_app(Stream.value([_paused, _closed])));
    await tester.pump();

    expect(find.text('Not taking orders'), findsOneWidget);
    expect(find.text('Closed'), findsOneWidget);
    expect(find.text('Opens 13:00'), findsOneWidget);
    expect(find.textContaining('from '), findsNothing);
    expect(find.text('Paused by the stall. Check back soon.'), findsOneWidget);
  });

  group('live order row', () {
    testWidgets('hidden without an active order', (tester) async {
      await tester.pumpWidget(
        _app(
          Stream.value([_open]),
          orders: [
            _order('o1', 'A001', status: OrderStatus.collected),
            _order('o2', 'A002', status: OrderStatus.cancelled),
          ],
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('active-order-banner')), findsNothing);
    });

    testWidgets('shows the order, its status and ready time; taps open it', (
      tester,
    ) async {
      await tester.pumpWidget(
        _routedApp([
          _order('o1', 'A042', minute: 40, delay: 2),
          _order('o0', 'A001', status: OrderStatus.collected, minute: 10),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('#A042 · NOODLE BAR'), findsOneWidget);
      expect(find.text('Preparing'), findsOneWidget);
      expect(find.text('12:42'), findsOneWidget);

      await tester.tap(find.byKey(const Key('active-order-banner')));
      await tester.pumpAndSettle();
      expect(find.text('Order o1'), findsOneWidget);
    });

    testWidgets('with several, shows the one ready soonest and the count; '
        'taps open the Orders tab', (tester) async {
      await tester.pumpWidget(
        _routedApp([
          _order('late', 'A050', minute: 50),
          _order('soon', 'A043', minute: 40, status: OrderStatus.ready),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 ACTIVE ORDERS'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);
      expect(find.text('12:40'), findsOneWidget);

      await tester.tap(find.byKey(const Key('active-order-banner')));
      await tester.pumpAndSettle();
      expect(find.text('Orders tab'), findsOneWidget);
    });

    testWidgets('reads as one button', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(Stream.value([_open]), orders: [_order('o1', 'A042')]),
      );
      await tester.pump();

      expect(
        tester.getSemantics(find.byKey(const Key('active-order-banner'))),
        matchesSemantics(
          label:
              'Order #A042 · Noodle Bar. Preparing, ready at 12:42. '
              'Open order',
          isButton: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });

  testWidgets('the list clears the floating nav when the cart is empty', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const navInset = 120.0;
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: _overrides(
          Stream.value([
            for (var i = 0; i < 8; i++)
              _open.copyWith(id: 's$i', name: 'Stall $i'),
          ]),
        ),
        child: MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(padding: const EdgeInsets.only(bottom: navInset)),
              child: const StallsScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.text('Stall 7')).dy,
      lessThan(800 - navInset),
    );
  });

  testWidgets('shows skeleton cards while loading', (tester) async {
    await tester.pumpWidget(_app(const Stream.empty()));

    expect(find.bySemanticsLabel('Loading stalls'), findsOneWidget);
  });

  testWidgets('empty list shows the empty state', (tester) async {
    await tester.pumpWidget(_app(Stream.value([])));
    await tester.pump();

    expect(find.text('No stalls open right now'), findsOneWidget);
  });

  testWidgets('errors show a friendly message and retry', (tester) async {
    await tester.pumpWidget(
      _app(Stream.error(const SocketException('offline'))),
    );
    await tester.pump();

    expect(find.textContaining('offline'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  group('dropped connection', () {
    testWidgets('keeps the stalls under a Reconnecting banner', (tester) async {
      final stalls = StreamController<List<Stall>>.broadcast();
      addTearDown(stalls.close);
      await tester.pumpWidget(_app(stalls.stream));
      stalls.add([_open, _paused]);
      await tester.pump();
      expect(find.byType(ReconnectingBanner), findsNothing);

      stalls.addError(const SocketException('offline'));
      // The stream event lands after the first frame; draw the next one.
      await tester.pump();
      await tester.pump();
      expect(find.byType(ReconnectingBanner), findsOneWidget);
      expect(find.text('Reconnecting…'), findsOneWidget);
      expect(find.text('Noodle Bar'), findsOneWidget);
      expect(find.text('Krapow & Rice'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
      expect(
        tester.getTopLeft(find.byType(ReconnectingBanner)).dy,
        lessThan(tester.getTopLeft(find.text('Noodle Bar')).dy),
      );

      stalls.add([_open]);
      await tester.pump();
      await tester.pump();
      expect(find.byType(ReconnectingBanner), findsNothing);
    });

    testWidgets('a dropped slots stream also shows the banner', (tester) async {
      final slots = StreamController<List<Slot>>.broadcast();
      addTearDown(slots.close);
      await tester.pumpWidget(
        _app(Stream.value([_open]), slotStream: slots.stream),
      );
      slots.add([_slot('a', 13, 0)]);
      await tester.pump();
      expect(find.text('from 13:00'), findsOneWidget);

      slots.addError(const SocketException('offline'));
      await tester.pump();
      await tester.pump();

      expect(find.byType(ReconnectingBanner), findsOneWidget);
      expect(find.text('from 13:00'), findsOneWidget);
    });

    testWidgets('an error before any data keeps the error state', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(Stream.error(const SocketException('offline'))),
      );
      await tester.pump();

      expect(find.byType(ReconnectingBanner), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  testWidgets('long names and 2× text fit 360×800 without overflowing', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const longName =
        'Grandma Somchai’s Original Boat Noodles & Crispy Pork Kitchen';
    const longDescription =
        'Slow-simmered broth, hand-pulled noodles, crispy pork belly and '
        'a secret chilli paste from the family recipe book.';
    expect(longName.length, greaterThanOrEqualTo(60));

    await tester.pumpWidget(
      _app(
        Stream.value([
          _open.copyWith(name: longName, description: longDescription),
          _paused.copyWith(name: longName),
          _closed.copyWith(name: longName),
          _booked.copyWith(name: longName),
        ]),
        slots: [_slot('d', 12, 50, booked: 8)],
        orders: [_order('o1', 'A042', stallName: longName)],
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (var i = 0; i < 10; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(find.text('Full today'), findsOneWidget);
  });

  testWidgets('meets accessibility guidelines in light and dark mode', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      await tester.pumpWidget(
        _app(
          Stream.value([_open, _paused, _closed, _booked]),
          mode: mode,
          slots: [_slot('d', 12, 50, booked: 8)],
          orders: [_order('o1', 'A042')],
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }
    handle.dispose();
  });
}
