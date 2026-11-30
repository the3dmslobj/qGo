import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/core/widgets/reconnecting_banner.dart';
import 'package:qgo/features/auth/presentation/auth_providers.dart';
import 'package:qgo/features/cart/presentation/cart_providers.dart';
import 'package:qgo/features/slots/domain/slot.dart';
import 'package:qgo/features/slots/presentation/slot_providers.dart';
import 'package:qgo/features/stalls/domain/menu_item.dart';
import 'package:qgo/features/stalls/domain/stall.dart';
import 'package:qgo/features/stalls/presentation/stall_menu_screen.dart';
import 'package:qgo/features/stalls/presentation/stall_providers.dart';

const _chicken = Stall(
  id: 'chicken',
  name: 'Khao Man Gai Corner',
  openFrom: ClockTime(10, 0),
  openUntil: ClockTime(15, 0),
);
const _noodles = Stall(
  id: 'noodles',
  name: 'Noodle Bar',
  openFrom: ClockTime(10, 0),
  openUntil: ClockTime(15, 0),
);

const _menu = [
  MenuItem(
    id: 'rice',
    stallId: 'chicken',
    name: 'Khao Man Gai',
    priceCents: 4500,
    category: 'Rice',
    sortOrder: 1,
  ),
  MenuItem(
    id: 'xl',
    stallId: 'chicken',
    name: 'Extra Large',
    priceCents: 6500,
    category: 'Rice',
    available: false,
    sortOrder: 2,
  ),
  MenuItem(
    id: 'soup',
    stallId: 'chicken',
    name: 'Soup',
    priceCents: 1500,
    category: 'Sides',
    sortOrder: 3,
  ),
];
const _boatNoodles = MenuItem(
  id: 'boat',
  stallId: 'noodles',
  name: 'Boat Noodles',
  priceCents: 4000,
);

Widget _app({
  Stall stall = _chicken,
  Stream<List<MenuItem>>? menu,
  ThemeMode mode = ThemeMode.light,
}) => ProviderScope(
  retry: (_, _) => null,
  overrides: [
    currentUserIdProvider.overrideWithValue('student-1'),
    clockProvider.overrideWith(
      (ref) => Stream.value(DateTime(2026, 12, 1, 12, 0)),
    ),
    stallsProvider.overrideWith((ref) => Stream.value([stall, _noodles])),
    // No slots yet: availability falls back to the stall's settings.
    todaySlotsProvider.overrideWith((ref) => Stream.value(<Slot>[])),
    stallMenuProvider('chicken')
        .overrideWith((ref) => menu ?? Stream.value(_menu)),
    stallMenuProvider('noodles')
        .overrideWith((ref) => Stream.value([_boatNoodles])),
  ],
  child: MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: mode,
    home: StallMenuScreen(stallId: stall.id),
  ),
);

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(StallMenuScreen)));

void main() {
  testWidgets('groups dishes by category with prices', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pump();

    expect(find.text('Khao Man Gai Corner'), findsOneWidget);
    // Category kickers are uppercase headings.
    expect(find.text('RICE'), findsOneWidget);
    expect(find.text('SIDES'), findsOneWidget);
    expect(find.text('฿45'), findsOneWidget);
  });

  testWidgets('the top shows the stall, its busy dot and earliest pickup', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(stall: _chicken.copyWith(description: 'Hainanese chicken rice')),
    );
    await tester.pump();

    expect(find.text('Khao Man Gai Corner'), findsOneWidget);
    expect(find.text('Hainanese chicken rice'), findsOneWidget);
    expect(find.text('Quiet'), findsOneWidget);
    expect(find.text('Earliest pickup 12:10'), findsOneWidget);
  });

  testWidgets('a closed stall says when it opens, without add buttons', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(stall: _chicken.copyWith(openFrom: const ClockTime(13, 0))),
    );
    await tester.pump();

    expect(find.text('Closed'), findsOneWidget);
    expect(find.text('Opens 13:00'), findsOneWidget);
    expect(find.textContaining('ordering is off'), findsOneWidget);
    expect(find.byTooltip('Add Khao Man Gai'), findsNothing);
  });

  testWidgets('a sold-out item is labelled and cannot be added', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pump();

    expect(find.text('Sold out'), findsOneWidget);
    expect(find.byTooltip('Add Khao Man Gai'), findsOneWidget);
    expect(find.byTooltip('Add Extra Large'), findsNothing);
  });

  testWidgets('a paused stall shows the menu without add buttons', (
    tester,
  ) async {
    await tester.pumpWidget(_app(stall: _chicken.copyWith(paused: true)));
    await tester.pump();

    expect(find.text('Not taking orders'), findsOneWidget);
    expect(find.text('Khao Man Gai'), findsOneWidget);
    expect(find.byTooltip('Add Khao Man Gai'), findsNothing);
  });

  testWidgets('adding turns the button into a stepper', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pump();

    await tester.tap(find.byTooltip('Add Khao Man Gai'));
    await tester.pump();

    expect(find.byTooltip('One more Khao Man Gai'), findsOneWidget);
    expect(find.text('1 item · ฿45'), findsOneWidget);
  });

  group('one stall per cart', () {
    Future<void> fillOtherCart(WidgetTester tester) async {
      await tester.pumpWidget(_app());
      await tester.pump();
      _container(tester)
          .read(cartControllerProvider.notifier)
          .add(_boatNoodles, stallName: 'Noodle Bar');
      await tester.pump();

      await tester.tap(find.byTooltip('Add Khao Man Gai'));
      await tester.pumpAndSettle();
      expect(find.text('Start a new cart?'), findsOneWidget);
      expect(
        find.text('Your Noodle Bar cart will be cleared.'),
        findsOneWidget,
      );
    }

    testWidgets('keeping the cart changes nothing', (tester) async {
      await fillOtherCart(tester);
      await tester.tap(find.text('Keep cart'));
      await tester.pumpAndSettle();

      final cart = _container(tester).read(cartControllerProvider);
      expect(cart.stallId, 'noodles');
      expect(cart.itemCount, 1);
    });

    testWidgets('starting a new cart replaces it', (tester) async {
      await fillOtherCart(tester);
      await tester.tap(find.text('Start new cart'));
      await tester.pumpAndSettle();

      final cart = _container(tester).read(cartControllerProvider);
      expect(cart.stallId, 'chicken');
      expect(cart.lines.single.item.id, 'rice');
    });
  });

  testWidgets('a dropped connection keeps the menu under a Reconnecting '
      'banner', (tester) async {
    final menu = StreamController<List<MenuItem>>.broadcast();
    addTearDown(menu.close);
    await tester.pumpWidget(_app(menu: menu.stream));
    menu.add(_menu);
    await tester.pump();
    expect(find.byType(ReconnectingBanner), findsNothing);

    menu.addError(const SocketException('offline'));
    // The stream event lands after the first frame; draw the next one.
    await tester.pump();
    await tester.pump();

    expect(find.byType(ReconnectingBanner), findsOneWidget);
    expect(find.text('Reconnecting…'), findsOneWidget);
    expect(find.text('Khao Man Gai'), findsOneWidget);
    expect(find.byTooltip('Add Khao Man Gai'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    expect(
      tester.getTopLeft(find.byType(ReconnectingBanner)).dy,
      lessThan(tester.getTopLeft(find.text('RICE')).dy),
    );

    menu.add(_menu);
    await tester.pump();
    await tester.pump();
    expect(find.byType(ReconnectingBanner), findsNothing);
  });

  testWidgets('an error before the menu loads keeps the error state', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(menu: Stream.error(const SocketException('offline'))),
    );
    await tester.pump();

    expect(find.byType(ReconnectingBanner), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
  });

  for (final paused in [false, true]) {
    testWidgets('long names and 2× text fit 360×800 '
        '(${paused ? 'paused' : 'open'})', (tester) async {
      tester.view
        ..physicalSize = const Size(360, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const longStall =
          'Grandma Somchai’s Original Boat Noodles & Crispy Pork Kitchen';
      const longDish =
          'Extra Large Spicy Tom Yum Boat Noodles With Pork Balls And Egg';
      expect(longStall.length, greaterThanOrEqualTo(60));
      expect(longDish.length, greaterThanOrEqualTo(60));
      final menu = [
        for (final (i, item) in _menu.indexed)
          item.copyWith(
            name: '$longDish $i',
            description:
                'Slow-simmered broth, hand-pulled noodles, crispy pork '
                'belly and a secret chilli paste.',
            category: 'Noodles, Soups and Other Long Category Names',
          ),
      ];

      await tester.pumpWidget(
        _app(
          stall: _chicken.copyWith(name: longStall, paused: paused),
          menu: Stream.value(menu),
        ),
      );
      await tester.pump();
      // Two dishes in the cart: steppers and the cart bar show too.
      final cart = _container(tester).read(cartControllerProvider.notifier);
      for (var i = 0; i < 12; i++) {
        cart.add(menu.first, stallName: longStall);
      }
      cart.add(menu.last, stallName: longStall);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('cart-bar')), findsOneWidget);

      for (var i = 0; i < 8; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('meets tap target and contrast guidelines (${mode.name})', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_app(mode: mode));
      await tester.pump();
      await tester.tap(find.byTooltip('Add Khao Man Gai'));
      await tester.pump();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }
}
