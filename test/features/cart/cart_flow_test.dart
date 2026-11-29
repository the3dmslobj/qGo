import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qgo/core/router/routes.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/features/auth/presentation/auth_providers.dart';
import 'package:qgo/features/cart/presentation/cart_screen.dart';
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
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        routerConfig: _router(),
      ),
    );

String _total(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('cart-total'))).data!;

Future<void> _openCart(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('cart-bar')));
  await tester.pumpAndSettle();
  expect(find.text('Your cart'), findsOneWidget);
}

void main() {
  testWidgets('add, change quantity and remove until the cart is empty', (
    tester,
  ) async {
    await tester.pumpWidget(_app(Stream.value([_rice, _soup])));
    await tester.pumpAndSettle();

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

    await tester.tap(find.byTooltip('One more Soup'));
    await tester.pump();
    expect(_total(tester), '฿120');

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
    await tester.pumpWidget(_app(Stream.value([_rice, _soup])));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add Soup'));
    await tester.pump();
    await _openCart(tester);

    await tester.tap(find.widgetWithText(TextButton, 'Remove'));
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

    await tester.pumpWidget(_app(menu.stream));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add Khao Man Gai'));
    await tester.tap(find.byTooltip('Add Soup'));
    await tester.pump();
    await _openCart(tester);
    expect(find.text('Pickup times and ordering arrive in phase 3.'), findsOne);

    // Staff mark it sold out while the student is looking at the cart.
    menu.add([_rice.copyWith(available: false), _soup]);
    await tester.pumpAndSettle();

    expect(
      find.text('Khao Man Gai sold out. Remove it to continue.'),
      findsOneWidget,
    );
    expect(find.text('Sold out'), findsOneWidget);
    expect(find.byTooltip('One more Khao Man Gai'), findsOneWidget);
    final plus = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.add).first,
    );
    expect(plus.onPressed, isNull);

    await tester.tap(find.widgetWithText(TextButton, 'Remove').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('sold out'), findsNothing);
    expect(_total(tester), '฿15');
  });

  testWidgets('note is limited to 120 characters', (tester) async {
    await tester.pumpWidget(_app(Stream.value([_rice])));
    await tester.pumpAndSettle();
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
      await tester.pumpWidget(_app(Stream.value([_rice]), mode: mode));
      await tester.pumpAndSettle();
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
