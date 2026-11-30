import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qgo/core/router/routes.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/theme/status_colors.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/core/widgets/reconnecting_banner.dart';
import 'package:qgo/features/orders/data/order_repository.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/domain/order_errors.dart';
import 'package:qgo/features/orders/domain/order_status.dart';
import 'package:qgo/features/orders/presentation/order_providers.dart';
import 'package:qgo/features/orders/presentation/order_tracker_screen.dart';
import 'package:qgo/features/orders/presentation/widgets/order_qr_card.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockRepo extends Mock implements OrderRepository {}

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
  final repo = _MockRepo();
  final wakelock = <bool>[];

  /// The first clock reading; later ones are added with [tick].
  DateTime now = _now;
  final _ticks = StreamController<DateTime>.broadcast();
  var liveBuilds = 0;
  late Future<Order> Function(Ref ref) details = (ref) async => _withItems;

  Future<void> open({
    Order? order,
    ThemeMode mode = ThemeMode.light,
    bool settle = true,
    double width = 412,
    double height = 2000,
  }) async {
    tester.view
      ..physicalSize = Size(width, height)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(live.close);
    addTearDown(_ticks.close);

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
          clockProvider.overrideWith((ref) async* {
            yield now;
            yield* _ticks.stream;
          }),
          orderRepositoryProvider.overrideWithValue(repo),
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

  Future<void> tick(DateTime time) async {
    _ticks.add(time);
    await tester.pumpAndSettle();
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

  group('cancel', () {
    final cancelButton = find.descendant(
      of: find.byKey(const Key('tracker-cancel')),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    );
    final dialog = find.byType(AlertDialog);
    final confirm = find.descendant(
      of: dialog,
      matching: find.widgetWithText(TextButton, 'Cancel order'),
    );

    Future<void> openDialog(WidgetTester tester) async {
      await tester.ensureVisible(cancelButton);
      await tester.tap(cancelButton);
      await tester.pumpAndSettle();
      expect(dialog, findsOneWidget);
    }

    testWidgets('is offered below the QR code only while placed', (
      tester,
    ) async {
      final t = _Tracker(tester);
      await t.open(order: _status(OrderStatus.placed));

      expect(cancelButton, findsOneWidget);
      expect(find.text('Cancel order'), findsOneWidget);
      expect(tester.getSize(cancelButton).height, greaterThanOrEqualTo(48));
      expect(
        tester.getTopLeft(cancelButton).dy,
        greaterThan(tester.getBottomLeft(find.byType(OrderQrCard)).dy),
      );
      final style = tester.widget<ButtonStyleButton>(cancelButton).style;
      expect(
        style?.foregroundColor?.resolve({}),
        StatusColors.light.danger.base,
      );

      for (final status in [
        OrderStatus.accepted,
        OrderStatus.preparing,
        OrderStatus.ready,
        OrderStatus.cancelled,
      ]) {
        await t.push(_status(status));
        expect(cancelButton, findsNothing, reason: status.name);
      }
    });

    testWidgets('asks first; Keep order sends nothing', (tester) async {
      final t = _Tracker(tester);
      await t.open(order: _status(OrderStatus.placed));

      await openDialog(tester);
      expect(find.text('Cancel order #A042?'), findsOneWidget);
      expect(find.text('Your pickup time will be released.'), findsOneWidget);

      await tester.tap(find.text('Keep order'));
      await tester.pumpAndSettle();

      expect(dialog, findsNothing);
      verifyNever(() => t.repo.cancel(any()));
      expect(cancelButton, findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('confirming cancels once, says so, and the live cancelled '
        'state follows', (tester) async {
      final t = _Tracker(tester);
      when(() => t.repo.cancel('o1')).thenAnswer((_) async {});
      await t.open(order: _status(OrderStatus.placed));

      await openDialog(tester);
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      verify(() => t.repo.cancel('o1')).called(1);
      expect(
        find.widgetWithText(SnackBar, 'Order #A042 cancelled.'),
        findsOneWidget,
      );

      await t.push(_status(OrderStatus.cancelled));
      expect(find.text('This order was cancelled'), findsOneWidget);
      expect(cancelButton, findsNothing);
      expect(find.byType(QrImageView), findsNothing);
    });

    testWidgets('the button is disabled while cancelling', (tester) async {
      final t = _Tracker(tester);
      final reply = Completer<void>();
      when(() => t.repo.cancel('o1')).thenAnswer((_) => reply.future);
      await t.open(order: _status(OrderStatus.placed));

      await openDialog(tester);
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      expect(tester.widget<ButtonStyleButton>(cancelButton).onPressed, isNull);
      await tester.tap(cancelButton, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);

      reply.complete();
      await tester.pumpAndSettle();
      verify(() => t.repo.cancel('o1')).called(1);
      // Still disabled until the live row says cancelled.
      expect(tester.widget<ButtonStyleButton>(cancelButton).onPressed, isNull);
      await t.push(_status(OrderStatus.cancelled));
      expect(cancelButton, findsNothing);
    });

    testWidgets('if the stall accepted first, the server’s reason is shown', (
      tester,
    ) async {
      final t = _Tracker(tester);
      const error = PostgrestException(message: 'cannot_cancel');
      when(() => t.repo.cancel('o1')).thenThrow(error);
      await t.open(order: _status(OrderStatus.placed));

      await openDialog(tester);
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      verify(() => t.repo.cancel('o1')).called(1);
      expect(
        find.widgetWithText(SnackBar, cancelOrderErrorMessage(error)),
        findsOneWidget,
      );
      expect(find.textContaining('already started'), findsOneWidget);
      expect(find.text('Order #A042 cancelled.'), findsNothing);
      // Usable again (until the live row moves on).
      expect(
        tester.widget<ButtonStyleButton>(cancelButton).onPressed,
        isNotNull,
      );
    });

    testWidgets('accepted while the dialog is open: the confirm still goes '
        'out and the refusal is shown', (tester) async {
      final t = _Tracker(tester);
      const error = PostgrestException(message: 'cannot_cancel');
      when(() => t.repo.cancel('o1')).thenThrow(error);
      await t.open(order: _status(OrderStatus.placed));

      await openDialog(tester);
      await t.push(_status(OrderStatus.accepted));
      expect(cancelButton, findsNothing);
      expect(dialog, findsOneWidget);

      await tester.tap(confirm);
      await tester.pumpAndSettle();

      verify(() => t.repo.cancel('o1')).called(1);
      expect(
        find.widgetWithText(SnackBar, cancelOrderErrorMessage(error)),
        findsOneWidget,
      );
    });
  });

  group('late pickup', () {
    const lateText =
        'Your order has been waiting 17 min. Please collect it soon — the '
        'stall may mark it as not collected.';
    final late = find.byKey(const Key('tracker-late'));

    testWidgets('a ready order waiting 15+ min gets a danger banner', (
      tester,
    ) async {
      final t = _Tracker(tester);
      await t.open(
        order: _live.copyWith(
          status: OrderStatus.ready,
          readyAt: _now.subtract(const Duration(minutes: 17)),
        ),
      );

      expect(find.text(lateText), findsOneWidget);
      // Right under the "Ready for pickup" heading, above the QR code.
      final heading = find.byKey(const Key('tracker-ready-heading'));
      expect(
        tester.getTopLeft(late).dy,
        greaterThan(tester.getTopLeft(heading).dy),
      );
      expect(
        tester.getTopLeft(late).dy,
        lessThan(tester.getTopLeft(find.byType(OrderQrCard)).dy),
      );
      final box = tester.widget<Container>(
        find.descendant(of: late, matching: find.byType(Container)).first,
      );
      expect(
        (box.decoration! as BoxDecoration).color,
        StatusColors.light.danger.container,
      );
    });

    testWidgets('appears only from 15 minutes after ready, as the clock '
        'ticks', (tester) async {
      final t = _Tracker(tester)..now = DateTime(2026, 12, 1, 12, 14, 59);
      await t.open(
        order: _live.copyWith(
          status: OrderStatus.ready,
          readyAt: DateTime(2026, 12, 1, 12),
        ),
      );
      expect(find.text('Ready for pickup'), findsOneWidget);
      expect(late, findsNothing);

      await t.tick(DateTime(2026, 12, 1, 12, 15));
      expect(late, findsOneWidget);
      expect(find.textContaining('has been waiting 15 min.'), findsOneWidget);

      await t.tick(DateTime(2026, 12, 1, 12, 17));
      expect(find.textContaining('has been waiting 17 min.'), findsOneWidget);

      // Collected: no more nudging.
      await t.push(
        _live.copyWith(
          status: OrderStatus.collected,
          readyAt: DateTime(2026, 12, 1, 12),
        ),
      );
      expect(late, findsNothing);
    });

    testWidgets('a not-yet-ready order is never late', (tester) async {
      final t = _Tracker(tester);
      await t.open(
        order: _live.copyWith(
          status: OrderStatus.preparing,
          readyAt: _now.subtract(const Duration(hours: 1)),
        ),
      );

      expect(late, findsNothing);
    });

    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('the banner meets contrast guidelines (${mode.name})', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final t = _Tracker(tester);
        await t.open(
          order: _live.copyWith(
            status: OrderStatus.ready,
            readyAt: _now.subtract(const Duration(minutes: 17)),
          ),
          mode: mode,
        );

        expect(late, findsOneWidget);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  });

  group('dropped connection', () {
    testWidgets('keeps the last order on screen under a Reconnecting banner', (
      tester,
    ) async {
      final t = _Tracker(tester);
      await t.open(order: _status(OrderStatus.preparing));
      expect(find.byType(ReconnectingBanner), findsNothing);

      t.live.addError(const SocketException('offline'));
      await tester.pumpAndSettle();

      expect(find.byType(ReconnectingBanner), findsOneWidget);
      expect(find.text('Reconnecting…'), findsOneWidget);
      expect(find.text('Ready at 12:40'), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
      // The banner sits above the content.
      expect(
        tester.getTopLeft(find.byType(ReconnectingBanner)).dy,
        lessThan(tester.getTopLeft(find.text('Ready at 12:40')).dy),
      );

      await t.push(_status(OrderStatus.ready));
      expect(find.byType(ReconnectingBanner), findsNothing);
      expect(find.text('Ready for pickup'), findsOneWidget);
    });
  });

  group('long text and large fonts', () {
    const longStall =
        'Grandma Somchai’s Original Boat Noodles & Crispy Pork '
        'Kitchen';
    const longDish =
        'Extra Large Spicy Tom Yum Boat Noodles With Pork Balls '
        'And Egg';
    final longNote = List.filled(12, 'no chilli').join(', ').substring(0, 120);

    Order longOrder(OrderStatus status) => _live.copyWith(
      status: status,
      note: longNote,
      delayMinutes: 10,
      readyAt: _now.subtract(const Duration(minutes: 17)),
    );

    for (final status in [
      OrderStatus.placed,
      OrderStatus.ready,
      OrderStatus.cancelled,
    ]) {
      testWidgets('fits 360×800 at 2× text (${status.name})', (tester) async {
        expect(longStall.length, greaterThanOrEqualTo(60));
        expect(longDish.length, greaterThanOrEqualTo(60));
        expect(longNote.length, 120);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final t = _Tracker(tester);
        t.details = (ref) async => _withItems.copyWith(
          stallName: longStall,
          note: longNote,
          items: const [
            OrderItem(
              id: 'i1',
              name: longDish,
              unitPriceCents: 12000,
              quantity: 12,
            ),
          ],
        );
        await t.open(width: 360, height: 800, settle: false);
        t.live.add(longOrder(status));
        await tester.pump();
        expect(tester.takeException(), isNull);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        // The body really is at 2× (the app bar title clamps its own).
        expect(
          MediaQuery.textScalerOf(tester.element(find.byType(ListView)))
              .scale(10),
          20,
        );

        // Scroll to the end so every row is laid out.
        final list = find.byType(Scrollable).first;
        for (var i = 0; i < 12; i++) {
          await tester.drag(list, const Offset(0, -400));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        expect(find.text('Back to stalls'), findsOneWidget);
      });
    }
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
      OrderStatus.placed,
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
