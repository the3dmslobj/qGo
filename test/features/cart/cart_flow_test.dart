import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qgo/core/router/routes.dart';
import 'package:qgo/core/theme/app_icons.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/features/auth/presentation/auth_providers.dart';
import 'package:qgo/features/cart/presentation/cart_screen.dart';
import 'package:qgo/features/slots/domain/slot.dart';
import 'package:qgo/features/slots/presentation/slot_providers.dart';
import 'package:qgo/features/stalls/domain/menu_item.dart';
import 'package:qgo/features/stalls/domain/stall.dart';
import 'package:qgo/features/stalls/presentation/stall_menu_screen.dart';
import 'package:qgo/features/stalls/presentation/stall_providers.dart';

const _stall = Stall(
  id: 'chicken',
  name: 'Khao Man Gai Corner',
  openFrom: ClockTime(10, 0),
  openUntil: ClockTime(15, 0),
);
const _rice = MenuItem(
  id: 'rice',
  stallId: 'chicken',
  name: 'Khao Man Gai',
  priceCents: 4500,
  category: 'Rice',
  sortOrder: 1,
);
const _soup = MenuItem(
  id: 'soup',
  stallId: 'chicken',
  name: 'Soup',
  priceCents: 1500,
  category: 'Sides',
  sortOrder: 2,
);

// The test clock is 12:00 and prep takes 10 minutes, so 12:10 is the first
// pickable slot.
final _slots = [
  for (final minute in [10, 20, 30])
    Slot(
      id: 'slot-12$minute',
      stallId: _stall.id,
      slotTime: DateTime(2026, 12, 1, 12, minute),
      capacity: 8,
      booked: 3,
    ),
];

GoRouter _router() => GoRouter(
  initialLocation: Routes.stallMenu(_stall.id),
  routes: [
    GoRoute(
      path: Routes.studentHome,
      builder: (context, state) => const Scaffold(body: Text('Home')),
      routes: [
        GoRoute(
          path: 'stalls/:stallId',
          builder: (context, state) =>
              StallMenuScreen(stallId: state.pathParameters['stallId']!),
        ),
        GoRoute(path: 'cart', builder: (context, state) => const CartScreen()),
      ],
    ),
  ],
);

Widget _app(Stream<List<MenuItem>> menu, {ThemeMode mode = ThemeMode.light}) =>
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        currentUserIdProvider.overrideWithValue('student-1'),
        clockProvider.overrideWith(
          (ref) => Stream.value(DateTime(2026, 12, 1, 12, 0)),
        ),
        stallsProvider.overrideWith((ref) => Stream.value([_stall])),
        stallMenuProvider(_stall.id).overrideWith((ref) => menu),
        todaySlotsProvider.overrideWith((ref) => Stream.value(_slots)),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        routerConfig: _router(),
      ),
    );

/// A phone-sized screen, tall enough to show the whole cart.
Future<void> _pump(
  WidgetTester tester,
  Stream<List<MenuItem>> menu, {
  ThemeMode mode = ThemeMode.light,
}) async {
  tester.view
    ..physicalSize = const Size(412, 915) * 3
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(menu, mode: mode));
  await tester.pumpAndSettle();
}

FilledButton _placeOrder(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(const Key('place-order')));

String _total(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('cart-total'))).data!;

Future<void> _openCart(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('cart-bar')));
  await tester.pumpAndSettle();
  expect(find.text('Your order'), findsOneWidget);
}

void main() {
  testWidgets('add, change quantity and remove until the cart is empty', (
    tester,
  ) async {
    await _pump(tester, Stream.value([_rice, _soup]));

    // No bar while the cart is empty.
    expect(find.byKey(const Key('cart-bar')), findsNothing);

    await tester.tap(find.byTooltip('Add Khao Man Gai'));
    await tester.pump();
    expect(find.text('1 item · ฿45'), findsOneWidget);

    await tester.tap(find.byTooltip('Add Soup'));
    await tester.pump();
    expect(find.text('2 items · ฿60'), findsOneWidget);

    await tester.tap(find.byTooltip('One more Khao Man Gai'));
    await tester.pump();
    expect(find.text('3 items · ฿105'), findsOneWidget);

    await _openCart(tester);
    expect(_total(tester), '฿105');
    expect(find.text('Place order · 12:10'), findsOneWidget);
    expect(find.text('Pay at pickup · Ready at 12:10'), findsOneWidget);

    await tester.tap(find.byTooltip('One more Soup'));
    await tester.pump();
    expect(_total(tester), '฿120');
    expect(find.text('Place order · 12:10'), findsOneWidget);

    await tester.tap(find.byTooltip('One less Khao Man Gai'));
    await tester.pump();
    expect(_total(tester), '฿75');

    // Swipe Soup away.
    await tester.drag(find.text('Soup'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Soup'), findsNothing);
    expect(_total(tester), '฿45');

    // At one, the stepper's minus is a bin that removes the line.
    await tester.tap(find.byTooltip('Remove Khao Man Gai'));
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty'), findsOneWidget);
    expect(find.text('Browse stalls'), findsOneWidget);
  });

  testWidgets('undo brings a removed line back', (tester) async {
    await _pump(tester, Stream.value([_rice, _soup]));
    await tester.tap(find.byTooltip('Add Soup'));
    await tester.pump();
    await _openCart(tester);

    // At one, the stepper's minus is a bin.
    await tester.tap(find.byTooltip('Remove Soup'));
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Soup'), findsOneWidget);
    expect(_total(tester), '฿15');
  });

  testWidgets('an item that sells out in the cart blocks checkout', (
    tester,
  ) async {
    final menu = StreamController<List<MenuItem>>();
    addTearDown(menu.close);
    menu.add([_rice, _soup]);

    await _pump(tester, menu.stream);
    await tester.tap(find.byTooltip('Add Khao Man Gai'));
    await tester.tap(find.byTooltip('Add Soup'));
    await tester.pump();
    await _openCart(tester);
    expect(find.text('Place order · 12:10'), findsOneWidget);
    expect(_total(tester), '฿60');
    expect(find.text('Pay at pickup · Ready at 12:10'), findsOneWidget);
    expect(_placeOrder(tester).onPressed, isNotNull);
    // A separate "Remove" button only shows for sold-out lines.
    expect(find.widgetWithText(TextButton, 'Remove'), findsNothing);

    // Staff mark it sold out while the student is looking at the cart.
    menu.add([_rice.copyWith(available: false), _soup]);
    await tester.pumpAndSettle();

    expect(
      find.text('Khao Man Gai sold out. Remove it to continue.'),
      findsOneWidget,
    );
    expect(find.text('Sold out'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Remove'), findsOneWidget);
    expect(find.byTooltip('One more Khao Man Gai'), findsOneWidget);
    final plus = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, PhosphorIconsRegular.plus).first,
    );
    expect(plus.onPressed, isNull);
    expect(find.text('Fix the issue above to continue.'), findsOneWidget);
    expect(_placeOrder(tester).onPressed, isNull);

    await tester.tap(find.widgetWithText(TextButton, 'Remove').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('sold out'), findsNothing);
    expect(_total(tester), '฿15');
    expect(find.text('Place order · 12:10'), findsOneWidget);
    expect(find.text('Pay at pickup · Ready at 12:10'), findsOneWidget);
    expect(_placeOrder(tester).onPressed, isNotNull);
  });

  testWidgets('note is limited to 120 characters', (tester) async {
    await _pump(tester, Stream.value([_rice]));
    await tester.tap(find.byTooltip('Add Khao Man Gai'));
    await tester.pump();
    await _openCart(tester);

    await tester.enterText(find.byType(TextField), 'x' * 150);
    await tester.pump();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text.length, 120);
    expect(find.text('120/120'), findsOneWidget);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('cart meets accessibility guidelines (${mode.name})', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, Stream.value([_rice]), mode: mode);
      await tester.tap(find.byTooltip('Add Khao Man Gai'));
      await tester.pump();
      await _openCart(tester);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }
}
