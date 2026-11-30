import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/core/router/routes.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/core/widgets/reconnecting_banner.dart';
import 'package:qgo/features/auth/presentation/auth_providers.dart';
import 'package:qgo/features/cart/domain/cart.dart';
import 'package:qgo/features/cart/presentation/cart_providers.dart';
import 'package:qgo/features/cart/presentation/cart_screen.dart';
import 'package:qgo/features/orders/data/order_repository.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/slots/domain/slot.dart';
import 'package:qgo/features/slots/presentation/slot_providers.dart';
import 'package:qgo/features/stalls/domain/menu_item.dart';
import 'package:qgo/features/stalls/domain/stall.dart';
import 'package:qgo/features/stalls/presentation/stall_menu_screen.dart';
import 'package:qgo/features/stalls/presentation/stall_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockRepo extends Mock implements OrderRepository {}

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

Slot _slot(int hour, int minute, {int booked = 0}) => Slot(
  id: '$hour$minute',
  stallId: _stall.id,
  slotTime: DateTime(2026, 12, 1, hour, minute),
  capacity: 8,
  booked: booked,
);

/// The clock says 12:00 and prep takes 10 minutes, so 12:05 is too soon,
/// 12:10 is full and 12:20 is the earliest time with room.
final _today = [
  _slot(12, 5),
  _slot(12, 10, booked: 8),
  _slot(12, 20, booked: 5),
  _slot(12, 30),
  _slot(12, 40, booked: 7),
];

Finder _chip(String id) => find.byKey(ValueKey('slot-$id'));

final _placeButton = find.byKey(const Key('place-order'));

Order _orderFor(String slotId) => Order(
  id: 'o1',
  orderNo: 'A042',
  stallId: 'chicken',
  slotId: slotId,
  slotTime: DateTime(2026, 12, 1, 12, 30),
  totalCents: 10500,
  qrToken: 'qr',
);

/// Pumps the app on a phone-sized screen and fills the cart with 2 × Khao
/// Man Gai and a Soup (฿105) from the stall menu, then opens the cart.
class _Checkout {
  _Checkout(this.tester);

  final WidgetTester tester;
  final repo = _MockRepo();

  /// What `todaySlotsProvider` emits; read again on every (re)load.
  List<Slot> slots = _today;

  /// Replaces [slots] as the source, e.g. a stream that hasn't emitted yet.
  Stream<List<Slot>>? slotStream;

  /// How many times `todaySlotsProvider` was (re)built.
  int slotLoads = 0;

  /// The stall's live menu; [fill] is what goes in the cart.
  List<MenuItem> menu = const [_rice, _soup];
  Stream<List<MenuItem>>? menuStream;
  List<MenuItem> fill = const [_rice, _rice, _soup];

  /// Replaces the fixed 12:00 clock, e.g. to let time pass.
  Stream<DateTime> Function()? clock;

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(Navigator).first));

  Future<void> open({
    Stall stall = _stall,
    ThemeMode mode = ThemeMode.light,
    Size size = const Size(412, 915),
  }) async {
    tester.view
      ..physicalSize = size * 3
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final router = GoRouter(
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
            GoRoute(
              path: 'cart',
              builder: (context, state) => const CartScreen(),
            ),
          ],
        ),
        GoRoute(
          path: '/s/orders/:orderId',
          builder: (context, state) =>
              Scaffold(body: Text('Order ${state.pathParameters['orderId']}')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          currentUserIdProvider.overrideWithValue('student-1'),
          clockProvider.overrideWith(
            (ref) =>
                clock?.call() ?? Stream.value(DateTime(2026, 12, 1, 12, 0)),
          ),
          stallsProvider.overrideWith((ref) => Stream.value([stall])),
          stallMenuProvider(_stall.id)
              .overrideWith((ref) => menuStream ?? Stream.value(menu)),
          todaySlotsProvider.overrideWith((ref) {
            slotLoads++;
            return slotStream ?? Stream.value(slots);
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
    await tester.pumpAndSettle();

    // A paused stall has no add buttons, so fill the cart directly then.
    final cart = container.read(cartControllerProvider.notifier);
    for (final item in fill) {
      cart.add(item, stallName: stall.name);
    }
    await tester.pump();
    await tester.tap(find.byKey(const Key('cart-bar')));
    if (slotStream == null) {
      await tester.pumpAndSettle();
    } else {
      // A loading spinner never settles: just let the route transition end.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('Your order'), findsOneWidget);
  }

  void answer(Future<Order> Function() result) {
    when(
      () => repo.placeOrder(
        stallId: any(named: 'stallId'),
        slotId: any(named: 'slotId'),
        lines: any(named: 'lines'),
        note: any(named: 'note'),
        requestId: any(named: 'requestId'),
      ),
    ).thenAnswer((_) => result());
  }

  Future<void> placeOrder() async {
    await tester.tap(_placeButton);
    await tester.pumpAndSettle();
  }

  bool isSelected(String id) => tester.widget<ChoiceChip>(_chip(id)).selected;

  String get total =>
      tester.widget<Text>(find.byKey(const Key('cart-total'))).data!;

  FilledButton get button => tester.widget<FilledButton>(_placeButton);
}

void main() {
  group('pickup time', () {
    testWidgets('chips show the time and places left', (tester) async {
      final checkout = _Checkout(tester);
      await checkout.open();

      expect(find.text('PICKUP TIME'), findsOneWidget);
      expect(find.text('Pay at pickup'), findsOneWidget);
      expect(find.text('12:20\n3 left'), findsOneWidget);
      expect(find.text('12:30\n8 left'), findsOneWidget);
      expect(find.text('12:40\n1 left'), findsOneWidget);
    });

    testWidgets('a full slot shows "Full" and cannot be picked', (
      tester,
    ) async {
      final checkout = _Checkout(tester);
      await checkout.open();

      expect(find.text('12:10\nFull'), findsOneWidget);
      final full = tester.widget<ChoiceChip>(_chip('1210'));
      expect(full.onSelected, isNull);
      expect(full.isEnabled, isFalse);

      await tester.tap(_chip('1210'), warnIfMissed: false);
      await tester.pump();
      expect(checkout.isSelected('1210'), isFalse);
      expect(checkout.isSelected('1220'), isTrue);
    });

    testWidgets('slots sooner than the prep time are not shown', (
      tester,
    ) async {
      final checkout = _Checkout(tester);
      await checkout.open();

      expect(_chip('125'), findsNothing);
      expect(find.textContaining('12:05'), findsNothing);
      expect(find.byType(ChoiceChip), findsNWidgets(4));
    });

    testWidgets('the earliest open slot is preselected', (tester) async {
      final checkout = _Checkout(tester);
      await checkout.open();

      expect(checkout.isSelected('1220'), isTrue);
      expect(
        tester
            .widgetList<ChoiceChip>(find.byType(ChoiceChip))
            .where((c) => c.selected),
        hasLength(1),
      );
      expect(find.text('Place order · 12:20'), findsOneWidget);
      expect(checkout.total, '฿105');
      expect(find.text('Pay at pickup · Ready at 12:20'), findsOneWidget);
      expect(checkout.button.onPressed, isNotNull);
    });

    testWidgets('tapping another chip selects it and updates "Ready at"', (
      tester,
    ) async {
      final checkout = _Checkout(tester);
      await checkout.open();

      await tester.tap(_chip('1240'));
      await tester.pump();

      expect(checkout.isSelected('1240'), isTrue);
      expect(checkout.isSelected('1220'), isFalse);
      expect(find.text('Pay at pickup · Ready at 12:40'), findsOneWidget);
      expect(checkout.container.read(cartControllerProvider).slotId, '1240');
    });

    testWidgets('no slots left shows a message and blocks ordering', (
      tester,
    ) async {
      final checkout = _Checkout(tester)..slots = [];
      await checkout.open();

      expect(find.text('No pickup times left today.'), findsNWidgets(2));
      expect(find.byType(ChoiceChip), findsNothing);
      expect(checkout.button.onPressed, isNull);
    });

    testWidgets('shows a loading line until slots arrive', (tester) async {
      final pending = StreamController<List<Slot>>.broadcast();
      addTearDown(pending.close);
      final checkout = _Checkout(tester)..slotStream = pending.stream;
      await checkout.open();

      expect(find.text('Loading pickup times…'), findsNWidgets(2));
      expect(checkout.button.onPressed, isNull);

      pending.add(_today);
      await tester.pump();
      expect(find.text('Loading pickup times…'), findsNothing);
      expect(checkout.isSelected('1220'), isTrue);
      expect(checkout.button.onPressed, isNotNull);
    });
  });

  group('placing the order', () {
    testWidgets('sends the selected slot, lines and note, then shows the '
        'order', (tester) async {
      final checkout = _Checkout(tester);
      await checkout.open();
      checkout.answer(() async => _orderFor('1230'));

      await tester.tap(_chip('1230'));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'No chilli');
      await tester.pump();
      await checkout.placeOrder();

      final call = verify(
        () => checkout.repo.placeOrder(
          stallId: 'chicken',
          slotId: '1230',
          lines: captureAny(named: 'lines'),
          note: 'No chilli',
          requestId: any(named: 'requestId'),
        ),
      );
      call.called(1);
      expect(call.captured.single, const [
        CartLine(item: _rice, quantity: 2),
        CartLine(item: _soup, quantity: 1),
      ]);

      expect(find.text('Order o1'), findsOneWidget);
      expect(find.byType(CartScreen), findsNothing);
      expect(checkout.container.read(cartControllerProvider), const Cart());
    });

    testWidgets('a full slot shows why, keeps the cart and falls back to '
        'the earliest slot', (tester) async {
      final checkout = _Checkout(tester);
      await checkout.open();
      await tester.tap(_chip('1230'));
      await tester.pump();
      checkout.answer(() async {
        // Someone else took the last places in 12:30 first.
        checkout.slots = [
          for (final s in _today) s.id == '1230' ? s.copyWith(booked: 8) : s,
        ];
        throw const PostgrestException(message: 'slot_full');
      });

      await checkout.placeOrder();

      expect(
        find.text('That slot just filled up. Pick another time.'),
        findsOneWidget,
      );
      expect(find.byType(CartScreen), findsOneWidget);
      final cart = checkout.container.read(cartControllerProvider);
      expect(cart.itemCount, 3);
      expect(cart.slotId, isNull);
      expect(checkout.isSelected('1220'), isTrue);
      expect(find.text('Pay at pickup · Ready at 12:20'), findsOneWidget);
      // Fresh counts were fetched.
      expect(checkout.slotLoads, 2);
      expect(find.text('12:30\nFull'), findsOneWidget);

      // Picking another time clears the error.
      await tester.tap(_chip('1240'));
      await tester.pump();
      expect(
        find.text('That slot just filled up. Pick another time.'),
        findsNothing,
      );
      expect(checkout.isSelected('1240'), isTrue);
      expect(find.text('Pay at pickup · Ready at 12:40'), findsOneWidget);
    });

    testWidgets('a dish selling out names it', (tester) async {
      final checkout = _Checkout(tester);
      await checkout.open();
      await tester.tap(_chip('1230'));
      await tester.pump();
      checkout.answer(
        () async => throw const PostgrestException(
          message: 'item_sold_out',
          details: 'Khao Man Gai',
        ),
      );

      await checkout.placeOrder();

      expect(
        find.text('Khao Man Gai sold out while you were ordering.'),
        findsOneWidget,
      );
      expect(checkout.container.read(cartControllerProvider).itemCount, 3);
      // Not a slot problem: the chosen time stays and slots aren't refetched.
      expect(checkout.isSelected('1230'), isTrue);
      expect(checkout.slotLoads, 1);
    });

    testWidgets('a double tap while placing sends one request', (tester) async {
      final checkout = _Checkout(tester);
      await checkout.open();
      final reply = Completer<Order>();
      checkout.answer(() => reply.future);

      // Two taps in the same frame both reach the enabled button.
      await tester.tap(_placeButton);
      await tester.tap(_placeButton);
      await tester.pump();

      // While placing, the button shows a spinner and is disabled.
      expect(checkout.button.onPressed, isNull);
      expect(
        find.descendant(
          of: _placeButton,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      await tester.tap(_placeButton, warnIfMissed: false);
      await tester.pump();

      reply.complete(_orderFor('1220'));
      await tester.pumpAndSettle();

      verify(
        () => checkout.repo.placeOrder(
          stallId: 'chicken',
          slotId: '1220',
          lines: any(named: 'lines'),
          note: any(named: 'note'),
          requestId: any(named: 'requestId'),
        ),
      ).called(1);
      verifyNoMoreInteractions(checkout.repo);
      expect(find.text('Order o1'), findsOneWidget);
    });

    testWidgets('a paused stall disables the button', (tester) async {
      final checkout = _Checkout(tester);
      await checkout.open(stall: _stall.copyWith(paused: true));

      expect(find.text('Khao Man Gai Corner has paused orders.'), findsOne);
      expect(find.text('Fix the issue above to continue.'), findsOneWidget);
      expect(checkout.button.onPressed, isNull);

      await tester.tap(_placeButton, warnIfMissed: false);
      await tester.pump();
      verifyZeroInteractions(checkout.repo);
    });
  });

  group('closing time while choosing', () {
    // Closes at 13:00, so 12:50 is the last slot. Prep is 10 minutes.
    final closing = _stall.copyWith(openUntil: const ClockTime(13, 0));
    final lastSlots = [_slot(12, 30), _slot(12, 40), _slot(12, 50)];

    Future<StreamController<DateTime>> openAt(
      WidgetTester tester,
      _Checkout checkout,
    ) async {
      final ticks = StreamController<DateTime>.broadcast();
      addTearDown(ticks.close);
      checkout
        ..slots = lastSlots
        ..clock = () async* {
          yield DateTime(2026, 12, 1, 12, 0);
          yield* ticks.stream;
        };
      await checkout.open(stall: closing);
      return ticks;
    }

    testWidgets('a chosen slot that becomes too soon falls back to the next '
        'one', (tester) async {
      final checkout = _Checkout(tester);
      final ticks = await openAt(tester, checkout);
      await tester.tap(_chip('1240'));
      await tester.pump();
      expect(checkout.isSelected('1240'), isTrue);

      // 12:35 + 10 minutes prep: 12:40 is now too soon.
      ticks.add(DateTime(2026, 12, 1, 12, 35));
      await tester.pumpAndSettle();

      expect(_chip('1240'), findsNothing);
      expect(checkout.isSelected('1250'), isTrue);
      expect(find.text('Pay at pickup · Ready at 12:50'), findsOneWidget);
      expect(checkout.button.onPressed, isNotNull);
    });

    testWidgets('once the last slot’s cut-off passes, nothing can be picked '
        'or placed', (tester) async {
      final checkout = _Checkout(tester);
      final ticks = await openAt(tester, checkout);
      await tester.tap(_chip('1250'));
      await tester.pump();
      expect(checkout.isSelected('1250'), isTrue);

      // 12:41 + 10 minutes prep is past the 12:50 slot.
      ticks.add(DateTime(2026, 12, 1, 12, 41));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.text('No pickup times left today.'), findsOneWidget);
      expect(
        find.text('Khao Man Gai Corner is closed. Opens tomorrow 10:00.'),
        findsOneWidget,
      );
      expect(find.textContaining('Ready at'), findsNothing);
      expect(checkout.button.onPressed, isNull);

      await tester.tap(_placeButton, warnIfMissed: false);
      await tester.pump();
      verifyZeroInteractions(checkout.repo);

      // And after closing time itself.
      ticks.add(DateTime(2026, 12, 1, 13, 5));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(ChoiceChip), findsNothing);
      expect(checkout.button.onPressed, isNull);
    });
  });

  group('dropped connection', () {
    testWidgets('slots: keeps the chips under a Reconnecting banner', (
      tester,
    ) async {
      final slots = StreamController<List<Slot>>()..add(_today);
      addTearDown(slots.close);
      final checkout = _Checkout(tester)..slotStream = slots.stream;
      await checkout.open();
      expect(find.byType(ReconnectingBanner), findsNothing);
      expect(checkout.isSelected('1220'), isTrue);

      slots.addError(const SocketException('offline'));
      await tester.pumpAndSettle();

      expect(find.byType(ReconnectingBanner), findsOneWidget);
      expect(find.text('Reconnecting…'), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNWidgets(4));
      expect(checkout.isSelected('1220'), isTrue);
      expect(find.text('Khao Man Gai'), findsOneWidget);
      expect(find.textContaining('Couldn’t load pickup times'), findsNothing);
      expect(
        tester.getTopLeft(find.byType(ReconnectingBanner)).dy,
        lessThan(tester.getTopLeft(find.text('Khao Man Gai')).dy),
      );

      slots.add(_today);
      await tester.pumpAndSettle();
      expect(find.byType(ReconnectingBanner), findsNothing);
    });

    testWidgets('menu: keeps the cart under a Reconnecting banner', (
      tester,
    ) async {
      final menu = StreamController<List<MenuItem>>()..add([_rice, _soup]);
      addTearDown(menu.close);
      final checkout = _Checkout(tester)..menuStream = menu.stream;
      await checkout.open();
      expect(find.byType(ReconnectingBanner), findsNothing);

      menu.addError(const SocketException('offline'));
      await tester.pumpAndSettle();

      expect(find.byType(ReconnectingBanner), findsOneWidget);
      expect(find.text('Khao Man Gai'), findsOneWidget);
      expect(find.text('Soup'), findsOneWidget);
      expect(find.byKey(const Key('cart-total')), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNWidgets(4));
    });

    testWidgets('slots that fail before loading keep the inline error', (
      tester,
    ) async {
      final checkout = _Checkout(tester)
        ..slotStream = Stream.error(const SocketException('offline'));
      await checkout.open();

      expect(find.byType(ReconnectingBanner), findsNothing);
      expect(find.textContaining('Couldn’t load pickup times'), findsOneWidget);
      expect(checkout.button.onPressed, isNull);
    });
  });

  group('long text and large fonts', () {
    testWidgets('the loading line fits 360×800 at 2× text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final pending = StreamController<List<Slot>>.broadcast();
      addTearDown(pending.close);
      final checkout = _Checkout(tester)..slotStream = pending.stream;
      await checkout.open(size: const Size(360, 800));
      await tester.scrollUntilVisible(
        find.byType(CircularProgressIndicator),
        300,
        scrollable: find
            .descendant(
              of: find.byType(CartScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );

      expect(find.text('Loading pickup times…'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    const longStall =
        'Grandma Somchai’s Original Boat Noodles & Crispy Pork Kitchen';
    const longDish =
        'Extra Large Spicy Tom Yum Boat Noodles With Pork Balls And Egg';
    final longNote = List.filled(12, 'no chilli').join(', ').substring(0, 120);

    for (final soldOut in [false, true]) {
      testWidgets('fit 360×800 at 2× text${soldOut ? ' (sold out)' : ''}', (
        tester,
      ) async {
        expect(longStall.length, greaterThanOrEqualTo(60));
        expect(longDish.length, greaterThanOrEqualTo(60));
        expect(longNote.length, 120);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final big = _rice.copyWith(name: longDish, priceCents: 123400);
        final other = _soup.copyWith(name: '$longDish 2');
        final checkout = _Checkout(tester)
          ..menu = [big, other.copyWith(available: !soldOut)]
          ..fill = [for (var i = 0; i < 12; i++) big, other];
        await checkout.open(
          stall: _stall.copyWith(name: longStall),
          size: const Size(360, 800),
        );
        expect(tester.takeException(), isNull);

        final list = find.descendant(
          of: find.byType(CartScreen),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.byType(TextField),
          300,
          scrollable: list.first,
        );
        expect(tester.takeException(), isNull);
        await tester.enterText(find.byType(TextField), longNote);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(checkout.container.read(cartControllerProvider).note, longNote);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();

        for (var i = 0; i < 2; i++) {
          for (var j = 0; j < 8; j++) {
            await tester.drag(list.first, Offset(0, i == 0 ? -400 : 400));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        }
        expect(checkout.button.onPressed, soldOut ? isNull : isNotNull);
      });
    }
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('checkout meets accessibility guidelines (${mode.name})', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final checkout = _Checkout(tester);
      await checkout.open(mode: mode);
      expect(find.byType(ChoiceChip), findsNWidgets(4));

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      // And with an error banner above the button.
      checkout.answer(
        () async => throw const PostgrestException(message: 'slot_full'),
      );
      await checkout.placeOrder();
      expect(
        find.text('That slot just filled up. Pick another time.'),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }
}
