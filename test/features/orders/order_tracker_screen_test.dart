import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qgo/core/router/routes.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/theme/status_colors.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/domain/order_status.dart';
import 'package:qgo/features/orders/presentation/order_providers.dart';
import 'package:qgo/features/orders/presentation/order_tracker_screen.dart';
import 'package:qr_flutter/qr_flutter.dart';

// The clock says 12:30; the order is for the 12:40 slot.
final _now = DateTime(2026, 12, 1, 12, 30);

final _live = Order(
  id: 'o1',
  orderNo: 'A042',
  stallId: 'noodles',
  slotId: 'slot-1240',
  slotTime: DateTime(2026, 12, 1, 12, 40),
  note: 'no chilli',
  totalCents: 9500,
  qrToken: 'qr-token-o1',
);

final _withItems = _live.copyWith(
  stallName: 'Noodle Bar',
  items: const [
    OrderItem(
      id: 'i1',
      name: 'Boat Noodles',
      unitPriceCents: 4000,
      quantity: 2,
    ),
    OrderItem(
      id: 'i2',
      name: 'Thai Iced Tea',
      unitPriceCents: 1500,
      quantity: 1,
    ),
  ],
);

Order _status(OrderStatus status) => _live.copyWith(status: status);

Finder _dot(String step) => find.byKey(ValueKey('tracker-step-$step'));

class _Tracker {
  _Tracker(this.tester);

  final WidgetTester tester;
  final live = StreamController<Order?>.broadcast();
  final wakelock = <bool>[];
  var liveBuilds = 0;
  late Future<Order> Function(Ref ref) details = (ref) async => _withItems;

  Future<void> open({
    Order? order,
    ThemeMode mode = ThemeMode.light,
    bool settle = true,
    double width = 412,
  }) async {
    tester.view
      ..physicalSize = Size(width, 2000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(live.close);

    final router = GoRouter(
      initialLocation: Routes.order('o1'),
      routes: [
        GoRoute(
          path: Routes.studentHome,
          builder: (context, state) => const Scaffold(body: Text('Home')),
        ),
        GoRoute(
          path: '/s/orders/:orderId',
          builder: (context, state) => OrderTrackerScreen(
            orderId: state.pathParameters['orderId']!,
            setWakelock: (on) async => wakelock.add(on),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          liveOrderProvider('o1').overrideWith((ref) {
            liveBuilds++;
            return live.stream;
          }),
          orderProvider('o1').overrideWith((ref) => details(ref)),
          clockProvider.overrideWith((ref) => Stream.value(_now)),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    if (order != null) await push(order, settle: settle);
  }

  Future<void> push(Order? order, {bool settle = true}) async {
    live.add(order);
    await tester.pump();
    if (settle) await tester.pumpAndSettle();
  }

  Color? dotColor(String step) {
    final box = tester.widget<Container>(_dot(step));
    return (box.decoration! as BoxDecoration).color;
  }
}

void main() {
  const light = StatusColors.light;

  group('stepper', () {
    for (final status in [OrderStatus.placed, OrderStatus.accepted]) {
      testWidgets('${status.name} → Received is the current step', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final t = _Tracker(tester);
        await t.open(order: _status(status));

        expect(find.bySemanticsLabel('Step 1 of 3, Received'), findsOneWidget);
        expect(t.dotColor('received'), AppTheme.light.colorScheme.primary);
        expect(t.dotColor('preparing'), isNull);
        expect(t.dotColor('ready'), isNull);
        handle.dispose();
      });
    }

    testWidgets('preparing → Preparing is current, in amber', (tester) async {
      final handle = tester.ensureSemantics();
      final t = _Tracker(tester);
      await t.open(order: _status(OrderStatus.preparing));

      expect(find.bySemanticsLabel('Step 2 of 3, Preparing'), findsOneWidget);
      expect(t.dotColor('received'), AppTheme.light.colorScheme.primary);
      expect(t.dotColor('preparing'), light.warning.base);
      expect(t.dotColor('ready'), isNull);
      handle.dispose();
    });

    testWidgets('ready → Ready is current, in green', (tester) async {
      final handle = tester.ensureSemantics();
      final t = _Tracker(tester);
      await t.open(order: _status(OrderStatus.ready));

      expect(find.bySemanticsLabel('Step 3 of 3, Ready'), findsOneWidget);
      expect(t.dotColor('preparing'), light.warning.base);
      expect(t.dotColor('ready'), light.success.base);
      expect(find.text('Ready for pickup'), findsOneWidget);
      final heading = tester.widget<Text>(
        find.byKey(const Key('tracker-ready-heading')),
      );
      expect(heading.style?.color, light.success.base);
      handle.dispose();
    });

    testWidgets('dark mode uses the dark status tones', (tester) async {
      final t = _Tracker(tester);
      await t.open(order: _status(OrderStatus.ready), mode: ThemeMode.dark);

      expect(t.dotColor('preparing'), StatusColors.dark.warning.base);
      expect(t.dotColor('ready'), StatusColors.dark.success.base);
    });

    testWidgets('collected → every step is done', (tester) async {
      final handle = tester.ensureSemantics();
      final t = _Tracker(tester);
      await t.open(order: _status(OrderStatus.collected));

      expect(
        find.bySemanticsLabel('All 3 steps done, Collected'),
        findsOneWidget,
      );
      expect(t.dotColor('received'), AppTheme.light.colorScheme.primary);
      expect(t.dotColor('preparing'), light.warning.base);
      expect(t.dotColor('ready'), light.success.base);
      expect(find.text('Collected. Enjoy your meal!'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('the status is a live region for screen readers', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final t = _Tracker(tester);
      await t.open(order: _status(OrderStatus.preparing));

      expect(
        tester.getSemantics(find.bySemanticsLabel('Step 2 of 3, Preparing')),
        isSemantics(isLiveRegion: true),
      );
      handle.dispose();
    });

    testWidgets('live updates move the stepper without reloading', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final t = _Tracker(tester);
      var fetches = 0;
      t.details = (ref) async {
        fetches++;
        return _withItems;
      };
      await t.open(order: _status(OrderStatus.placed));
      expect(find.bySemanticsLabel('Step 1 of 3, Received'), findsOneWidget);

      await t.push(_status(OrderStatus.preparing));
      expect(find.bySemanticsLabel('Step 2 of 3, Preparing'), findsOneWidget);
      expect(t.dotColor('preparing'), light.warning.base);

      await t.push(_status(OrderStatus.ready));
      expect(find.bySemanticsLabel('Step 3 of 3, Ready'), findsOneWidget);
      expect(find.text('Ready for pickup'), findsOneWidget);

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('2 × Boat Noodles'), findsOneWidget);
      expect(fetches, 1);
      handle.dispose();
    });
  });

  group('timing', () {
    testWidgets('shows the ready time and a countdown', (tester) async {
      final t = _Tracker(tester);
      await t.open(order: _status(OrderStatus.preparing));

      expect(find.text('Ready at 12:40'), findsOneWidget);
      expect(find.text('Ready in 10 min'), findsOneWidget);
      expect(find.byKey(const Key('tracker-delay')), findsNothing);
    });

    testWidgets('a delay pushed live moves the time and says so', (
      tester,
    ) async {
      final t = _Tracker(tester);
      await t.open(order: _status(OrderStatus.preparing));

      await t.push(
        _live.copyWith(status: OrderStatus.preparing, delayMinutes: 10),
      );

      expect(find.text('Ready at 12:50'), findsOneWidget);
      expect(find.text('Ready at 12:40'), findsNothing);
      expect(find.text('Ready in 20 min'), findsOneWidget);
      expect(find.text('Delayed by 10 min. New time 12:50.'), findsOneWidget);
    });
  });

  group('details', () {
    testWidgets('merges items and stall name into the live order', (
      tester,
    ) async {
      final t = _Tracker(tester);
      await t.open(order: _live);

      expect(find.text('Your order'), findsOneWidget);
      expect(find.text('Noodle Bar'), findsOneWidget);
      expect(find.text('Pay at pickup'), findsOneWidget);
      expect(find.text('2 × Boat Noodles'), findsOneWidget);
      expect(find.text('฿80'), findsOneWidget);
      expect(find.text('1 × Thai Iced Tea'), findsOneWidget);
      expect(find.text('฿15'), findsOneWidget);
      expect(find.text('Note: no chilli'), findsOneWidget);
      expect(find.text('Total'), findsOneWidget);
      expect(find.text('฿95'), findsOneWidget);
    });

    testWidgets('shows the tracker before the items arrive', (tester) async {
      final t = _Tracker(tester);
      final items = Completer<Order>();
      t.details = (ref) => items.future;
      await t.open(order: _live, settle: false);
      await tester.pump();

      expect(find.text('Ready at 12:40'), findsOneWidget);
      expect(find.text('Loading your items'), findsOneWidget);
      expect(find.text('2 × Boat Noodles'), findsNothing);

      items.complete(_withItems);
      await tester.pumpAndSettle();

      expect(find.text('Loading your items'), findsNothing);
      expect(find.text('2 × Boat Noodles'), findsOneWidget);
    });
  });

  group('QR code', () {
    for (final status in [
      OrderStatus.placed,
      OrderStatus.accepted,
      OrderStatus.preparing,
      OrderStatus.ready,
    ]) {
      testWidgets('is shown while ${status.name}', (tester) async {
        final handle = tester.ensureSemantics();
        final t = _Tracker(tester);
        await t.open(order: _status(status));

        final qr = tester.widget<QrImageView>(find.byType(QrImageView));
        // qr_flutter keeps `data` private; the card keys the view by its token.
        expect(qr.key, const ValueKey('qr-token-o1'));
        expect(qr.backgroundColor, Colors.white);
        expect(tester.getSize(find.byType(QrImageView)).width, 240);
        expect(find.text('#A042'), findsOneWidget);
        expect(find.text('Show this at the counter'), findsOneWidget);
        expect(
          find.bySemanticsLabel('Pickup QR code for order A042'),
          findsOneWidget,
        );
        handle.dispose();
      });
    }

    testWidgets('is hidden once collected', (tester) async {
      final t = _Tracker(tester);
      await t.open(order: _status(OrderStatus.collected));

      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('Order #A042'), findsOneWidget);
    });

    testWidgets('is hidden when cancelled, and the reason is shown', (
      tester,
    ) async {
      final t = _Tracker(tester);
      await t.open(
        order: _live.copyWith(
          status: OrderStatus.cancelled,
          cancelReason: 'Sold out of noodles',
        ),
      );

      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('This order was cancelled'), findsOneWidget);
      expect(find.text('Sold out of noodles'), findsOneWidget);
      expect(find.textContaining('Ready at'), findsNothing);
    });

    testWidgets('is hidden for a no-show', (tester) async {
      final t = _Tracker(tester);
      await t.open(order: _status(OrderStatus.noShow));

      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('This order wasn’t collected'), findsOneWidget);
    });
  });

  group('wakelock', () {
    testWidgets('is on while the QR shows and off once collected', (
      tester,
    ) async {
      final t = _Tracker(tester);
      await t.open();
      expect(t.wakelock, isEmpty);

      await t.push(_status(OrderStatus.preparing));
      expect(t.wakelock, [true]);

      await t.push(_status(OrderStatus.ready));
      expect(t.wakelock, [true]);

      await t.push(_status(OrderStatus.collected));
      expect(t.wakelock, [true, false]);
    });

    testWidgets('is released when the screen closes', (tester) async {
      final t = _Tracker(tester);
      await t.open(order: _status(OrderStatus.ready));
      expect(t.wakelock, [true]);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.byType(OrderTrackerScreen), findsNothing);
      expect(t.wakelock, [true, false]);
    });

    testWidgets('is never taken for a finished order', (tester) async {
      final t = _Tracker(tester);
      await t.open(order: _status(OrderStatus.cancelled));

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(t.wakelock, isEmpty);
    });

    testWidgets('a failing wakelock is ignored', (tester) async {
      tester.view
        ..physicalSize = const Size(412, 2000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final live = StreamController<Order?>.broadcast();
      addTearDown(live.close);

      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            liveOrderProvider('o1').overrideWith((ref) => live.stream),
            orderProvider('o1').overrideWith((ref) async => _withItems),
            clockProvider.overrideWith((ref) => Stream.value(_now)),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: OrderTrackerScreen(
              orderId: 'o1',
              setWakelock: (on) => throw StateError('no wakelock'),
            ),
          ),
        ),
      );
      live.add(_status(OrderStatus.ready));
      await tester.pumpAndSettle();

      expect(find.byType(QrImageView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('states', () {
    testWidgets('shows a spinner until the live order arrives', (tester) async {
      final t = _Tracker(tester);
      await t.open();

      expect(find.text('Loading your order'), findsOneWidget);
    });

    testWidgets('an order that isn’t there says so', (tester) async {
      final t = _Tracker(tester);
      await t.open();
      await t.push(null);

      expect(find.text('We couldn’t find this order'), findsOneWidget);
      expect(find.byType(QrImageView), findsNothing);

      await tester.tap(find.text('Back to stalls'));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('a failed load offers a retry that reloads both', (
      tester,
    ) async {
      final t = _Tracker(tester);
      var fetches = 0;
      t.details = (ref) async {
        fetches++;
        return _withItems;
      };
      await t.open();
      t.live.addError(const SocketException('offline'));
      await tester.pumpAndSettle();

      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('#A042'), findsNothing);
      expect(t.liveBuilds, 1);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(t.liveBuilds, 2);
      await t.push(_status(OrderStatus.preparing));

      expect(find.text('Try again'), findsNothing);
      expect(find.text('Ready at 12:40'), findsOneWidget);
      expect(find.text('2 × Boat Noodles'), findsOneWidget);
      // Once on the first build after recovering, never before the error.
      expect(fetches, 1);
    });

    testWidgets('Close goes back home', (tester) async {
      final t = _Tracker(tester);
      await t.open(order: _live);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(find.byType(OrderTrackerScreen), findsNothing);
    });

    testWidgets('Back to stalls goes back home', (tester) async {
      final t = _Tracker(tester);
      await t.open(order: _live);

      await tester.ensureVisible(find.text('Back to stalls'));
      await tester.tap(find.text('Back to stalls'));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(find.byType(OrderTrackerScreen), findsNothing);
    });
  });

  testWidgets('fits a narrow phone without overflowing', (tester) async {
    final t = _Tracker(tester);
    await t.open(width: 320);
    // Push without settling first, so the items-loading frame is checked too.
    t.live.add(_live.copyWith(status: OrderStatus.preparing, delayMinutes: 10));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(QrImageView)).width,
      greaterThanOrEqualTo(200),
    );
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final status in [
      OrderStatus.preparing,
      OrderStatus.ready,
      OrderStatus.cancelled,
    ]) {
      testWidgets('meets tap target and contrast guidelines '
          '(${status.name}, ${mode.name})', (tester) async {
        final handle = tester.ensureSemantics();
        final t = _Tracker(tester);
        await t.open(
          order: _live.copyWith(
            status: status,
            delayMinutes: 10,
            cancelReason: 'Sold out',
          ),
          mode: mode,
        );

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  }
}
