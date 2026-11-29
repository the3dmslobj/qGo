import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/core/router/routes.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/core/utils/clock_time.dart';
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

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(Navigator).first));

  Future<void> open({
    Stall stall = _stall,
    ThemeMode mode = ThemeMode.light,
  }) async {
    tester.view
      ..physicalSize = const Size(412, 915) * 3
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
            (ref) => Stream.value(DateTime(2026, 12, 1, 12, 0)),
          ),
          stallsProvider.overrideWith((ref) => Stream.value([stall])),
          stallMenuProvider(_stall.id)
              .overrideWith((ref) => Stream.value([_rice, _soup])),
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
    for (final item in [_rice, _rice, _soup]) {
      cart.add(item, stallName: _stall.name);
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
    expect(find.text('Your cart'), findsOneWidget);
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

  FilledButton get button => tester.widget<FilledButton>(_placeButton);
}

void main() {
  group('pickup time', () {
    testWidgets('chips show the time and places left', (tester) async {
      final checkout = _Checkout(tester);
      await checkout.open();

      expect(find.text('Pickup time'), findsOneWidget);
      expect(find.text('12:20 · 3 left'), findsOneWidget);
      expect(find.text('12:30 · 8 left'), findsOneWidget);
      expect(find.text('12:40 · 1 left'), findsOneWidget);
    });

    testWidgets('a full slot shows "Full" and cannot be picked', (
      tester,
    ) async {
      final checkout = _Checkout(tester);
      await checkout.open();

      expect(find.text('12:10 · Full'), findsOneWidget);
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
      expect(find.text('Place order · ฿105'), findsOneWidget);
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
      expect(find.text('12:30 · Full'), findsOneWidget);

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
