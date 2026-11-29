import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qgo/core/router/routes.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/presentation/order_confirmation_screen.dart';
import 'package:qgo/features/orders/presentation/order_providers.dart';

final _slotTime = DateTime(2026, 12, 1, 12, 40);

final _order = Order(
  id: 'o1',
  orderNo: 'A042',
  stallId: 'noodles',
  slotId: 'slot-1240',
  slotTime: _slotTime,
  note: 'no chilli',
  totalCents: 9500,
  qrToken: 'qr',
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

GoRouter _router() => GoRouter(
  initialLocation: Routes.order('o1'),
  routes: [
    GoRoute(
      path: Routes.studentHome,
      builder: (context, state) => const Scaffold(body: Text('Home')),
    ),
    GoRoute(
      path: '/s/orders/:orderId',
      builder: (context, state) =>
          OrderConfirmationScreen(orderId: state.pathParameters['orderId']!),
    ),
  ],
);

Widget _app(
  Future<Order> Function(Ref ref) load, {
  ThemeMode mode = ThemeMode.light,
}) => ProviderScope(
  retry: (_, _) => null,
  overrides: [orderProvider('o1').overrideWith(load)],
  child: MaterialApp.router(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: mode,
    routerConfig: _router(),
  ),
);

Future<void> _pumpOrder(
  WidgetTester tester, {
  Order? order,
  ThemeMode mode = ThemeMode.light,
}) async {
  // A tall phone, so the whole lazily-built list is on screen and checked.
  tester.view
    ..physicalSize = const Size(1200, 3600)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app((ref) async => order ?? _order, mode: mode));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the order number, pickup time, items and total', (
    tester,
  ) async {
    await _pumpOrder(tester);

    expect(find.text('Order placed'), findsOneWidget);
    expect(find.text('Your order is in'), findsOneWidget);
    expect(find.text('#A042'), findsOneWidget);
    expect(find.text('Pickup at ${formatClock(_slotTime)}'), findsOneWidget);
    expect(find.text('Noodle Bar'), findsOneWidget);
    expect(find.text('Pay at pickup'), findsOneWidget);
    expect(find.text('Received'), findsOneWidget);
    expect(find.text('2 × Boat Noodles'), findsOneWidget);
    expect(find.text('฿80'), findsOneWidget);
    expect(find.text('1 × Thai Iced Tea'), findsOneWidget);
    expect(find.text('฿15'), findsOneWidget);
    expect(find.text('Note: no chilli'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('฿95'), findsOneWidget);
  });

  testWidgets('screen readers hear the order number in words', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpOrder(tester);

    expect(
      find.bySemanticsLabel(RegExp(r'^Order number A042\b')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('a delay pushes the pickup time back', (tester) async {
    await _pumpOrder(tester, order: _order.copyWith(delayMinutes: 10));

    final readyBy = _slotTime.add(const Duration(minutes: 10));
    expect(find.text('Pickup at ${formatClock(readyBy)}'), findsOneWidget);
    expect(find.text('Pickup at ${formatClock(_slotTime)}'), findsNothing);
  });

  testWidgets('hides the note when there is none', (tester) async {
    await _pumpOrder(tester, order: _order.copyWith(note: null));

    expect(find.textContaining('Note:'), findsNothing);
  });

  testWidgets('a failed load offers a retry', (tester) async {
    await tester.pumpWidget(
      _app((ref) async => throw const SocketException('offline')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('#A042'), findsNothing);
  });

  testWidgets('Close goes back home', (tester) async {
    await _pumpOrder(tester);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.byType(OrderConfirmationScreen), findsNothing);
  });

  testWidgets('Back to stalls goes back home', (tester) async {
    await _pumpOrder(tester);

    await tester.tap(find.text('Back to stalls'));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.byType(OrderConfirmationScreen), findsNothing);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('meets tap target and contrast guidelines (${mode.name})', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pumpOrder(tester, mode: mode);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }
}
