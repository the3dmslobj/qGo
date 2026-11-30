import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/core/router/routes.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/domain/order_status.dart';
import 'package:qgo/features/staff/data/staff_repository.dart';
import 'package:qgo/features/staff/presentation/board_screen.dart';
import 'package:qgo/features/staff/presentation/staff_providers.dart';
import 'package:qgo/features/stalls/domain/stall.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockRepo extends Mock implements StaffRepository {}

const _stall = Stall(
  id: 's1',
  name: 'Khao Man Gai Corner',
  openFrom: ClockTime(10, 0),
  openUntil: ClockTime(15, 0),
);

const _wide = Size(1200, 1400);
const _narrow = Size(400, 1400);

Order _order(
  String no,
  OrderStatus status, {
  required int hour,
  required int minute,
  int delay = 0,
  String? note,
  String? customer,
}) => Order(
  id: 'o-$no',
  orderNo: no,
  stallId: 's1',
  slotId: 'slot-$hour$minute',
  slotTime: DateTime(2026, 12, 1, hour, minute),
  status: status,
  totalCents: 9000,
  qrToken: 'qr-$no',
  delayMinutes: delay,
  note: note,
  customerName: customer,
);

OrderItem _item(String name, int quantity) =>
    OrderItem(id: name, name: name, unitPriceCents: 4500, quantity: quantity);

// The clock says 12:00.
final _a001 = _order(
  'A001',
  OrderStatus.placed,
  hour: 12,
  minute: 20,
  customer: 'Ploy',
  note: 'No chilli please',
);
final _a003 = _order('A003', OrderStatus.placed, hour: 12, minute: 40);
final _a002 = _order('A002', OrderStatus.accepted, hour: 12, minute: 30);
// Slot 12:10 pushed back to 12:20, so it sorts before A002.
final _a005 = _order(
  'A005',
  OrderStatus.preparing,
  hour: 12,
  minute: 10,
  delay: 10,
);
// Ten minutes past its slot.
final _a004 = _order('A004', OrderStatus.ready, hour: 11, minute: 50);
final _a009 = _order('A009', OrderStatus.placed, hour: 12, minute: 50);
final _done = _order('A000', OrderStatus.collected, hour: 11, minute: 30);

final _all = [_a001, _a002, _a003, _a004, _a005, _a009, _done];

Finder _inColumn(String column, Finder finder) => find.descendant(
  of: find.byKey(ValueKey('column-$column')),
  matching: finder,
);

Finder _action(String orderId) => find.byKey(ValueKey('action-$orderId'));

class _Board {
  _Board(this.tester);

  final WidgetTester tester;
  final repo = _MockRepo();
  final orders = StreamController<List<Order>>.broadcast();

  /// Replaces [orders] as the source for the first load (e.g. an error).
  Stream<List<Order>>? firstLoad;
  int loads = 0;

  /// Calls to the platform channel: sounds and haptics.
  final platformCalls = <MethodCall>[];

  List<MethodCall> get sounds =>
      platformCalls.where((c) => c.method == 'SystemSound.play').toList();

  List<MethodCall> get haptics =>
      platformCalls.where((c) => c.method == 'HapticFeedback.vibrate').toList();

  Future<void> open({
    Size size = _wide,
    Stall stall = _stall,
    ThemeMode mode = ThemeMode.light,
    List<Order>? initial,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(orders.close);

    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      platformCalls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    final router = GoRouter(
      initialLocation: Routes.staffBoard,
      routes: [
        GoRoute(
          path: Routes.staffBoard,
          builder: (context, state) => const StaffBoardScreen(),
          routes: [
            GoRoute(
              path: 'orders/:orderId',
              builder: (context, state) => Scaffold(
                body: Text('Detail ${state.pathParameters['orderId']}'),
              ),
            ),
          ],
        ),
        GoRoute(
          path: Routes.staffSettings,
          builder: (context, state) =>
              const Scaffold(body: Text('Settings screen')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          staffStallIdProvider.overrideWithValue('s1'),
          myStallProvider.overrideWith((ref) async => stall),
          stallOrdersProvider.overrideWith((ref) {
            loads++;
            return loads == 1 ? firstLoad ?? orders.stream : orders.stream;
          }),
          for (final o in _all)
            orderItemsProvider(o.id).overrideWith(
              (ref) async => o == _a001
                  ? [_item('Khao Man Gai', 2), _item('Soup', 1)]
                  : [_item('Khao Man Gai', 1)],
            ),
          staffRepositoryProvider.overrideWithValue(repo),
          clockProvider.overrideWith(
            (ref) => Stream.value(DateTime(2026, 12, 1, 12, 0)),
          ),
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
    if (initial != null) await push(initial);
  }

  /// Sends a new live snapshot of today's orders.
  Future<void> push(List<Order> list) async {
    orders.add(list);
    await tester.pumpAndSettle();
  }

  void answerSetStatus(Future<void> Function() result) {
    when(() => repo.setStatus(any(), any(), reason: any(named: 'reason')))
        .thenAnswer((_) => result());
  }
}

void main() {
  setUpAll(() => registerFallbackValue(OrderStatus.placed));

  group('layout', () {
    testWidgets('wide: three columns, oldest first, finished orders hidden', (
      tester,
    ) async {
      final board = _Board(tester);
      await board.open(initial: [_a003, _a002, _a001, _a005, _done]);

      expect(find.text('Khao Man Gai Corner'), findsOneWidget);
      expect(find.text('New · 2'), findsOneWidget);
      expect(find.text('Preparing · 2'), findsOneWidget);
      expect(find.text('Ready · 0'), findsOneWidget);
      expect(find.byType(TabBar), findsNothing);

      // Oldest ready time on top.
      double top(String no) => tester.getTopLeft(find.text('#$no')).dy;
      expect(_inColumn('newOrders', find.text('#A001')), findsOneWidget);
      expect(_inColumn('newOrders', find.text('#A003')), findsOneWidget);
      expect(top('A001'), lessThan(top('A003')));
      expect(_inColumn('preparing', find.text('#A005')), findsOneWidget);
      expect(_inColumn('preparing', find.text('#A002')), findsOneWidget);
      expect(top('A005'), lessThan(top('A002')));
      expect(find.text('#A000'), findsNothing);

      expect(find.text('Nothing waiting for pickup'), findsOneWidget);
      expect(find.text('No new orders'), findsNothing);
    });

    testWidgets('a card shows who, when, what and the next step', (
      tester,
    ) async {
      final board = _Board(tester);
      await board.open(initial: [_a001, _a005, _a004]);

      final a001 = find.byKey(const ValueKey('order-o-A001'));
      Finder inA001(String text) =>
          find.descendant(of: a001, matching: find.text(text));
      expect(inA001('#A001'), findsOneWidget);
      expect(inA001('Ploy'), findsOneWidget);
      expect(inA001('12:20'), findsOneWidget);
      expect(inA001('in 20 min'), findsOneWidget);
      expect(inA001('2× Khao Man Gai'), findsOneWidget);
      expect(inA001('1× Soup'), findsOneWidget);
      expect(inA001('No chilli please'), findsOneWidget);
      expect(inA001('Accept'), findsOneWidget);

      // Delayed: the new time, the countdown against it and a "+10" chip.
      final a005 = find.byKey(const ValueKey('order-o-A005'));
      expect(
        find.descendant(of: a005, matching: find.text('12:20')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: a005, matching: find.text('+10 min')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: a005, matching: find.text('Mark ready')),
        findsOneWidget,
      );

      expect(find.text('10 min late'), findsOneWidget);
      expect(find.text('Hand over'), findsOneWidget);

      for (final id in ['o-A001', 'o-A005', 'o-A004']) {
        expect(tester.getSize(_action(id)).height, greaterThanOrEqualTo(64));
      }
    });

    testWidgets('items show a loading line until they arrive', (tester) async {
      final board = _Board(tester);
      await board.open();
      board.orders.add([_a001]);
      await tester.pump();

      expect(find.text('Loading items…'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Loading items…'), findsNothing);
      expect(find.text('2× Khao Man Gai'), findsOneWidget);
    });

    testWidgets('an empty board says so in every column', (tester) async {
      final board = _Board(tester);
      await board.open(initial: [_done]);

      expect(find.text('No new orders'), findsOneWidget);
      expect(find.text('Nothing being prepared'), findsOneWidget);
      expect(find.text('Nothing waiting for pickup'), findsOneWidget);
    });

    testWidgets('narrow: tabs with counts', (tester) async {
      final board = _Board(tester);
      await board.open(size: _narrow, initial: [_a001, _a003, _a002, _done]);

      expect(find.byType(TabBar), findsOneWidget);
      expect(find.text('New (2)'), findsOneWidget);
      expect(find.text('Preparing (1)'), findsOneWidget);
      expect(find.text('Ready (0)'), findsOneWidget);
      expect(find.text('New · 2'), findsNothing);
      expect(find.text('#A001'), findsOneWidget);

      await tester.tap(find.text('Ready (0)'));
      await tester.pumpAndSettle();
      expect(find.text('Nothing waiting for pickup'), findsOneWidget);

      await tester.tap(find.text('Preparing (1)'));
      await tester.pumpAndSettle();
      expect(find.text('#A002'), findsOneWidget);
      expect(find.text('Start preparing'), findsOneWidget);
    });

    testWidgets('tapping a card opens its detail', (tester) async {
      final board = _Board(tester);
      await board.open(initial: [_a001]);

      await tester.tap(find.text('#A001'));
      await tester.pumpAndSettle();
      expect(find.text('Detail o-A001'), findsOneWidget);
    });
  });

  group('actions', () {
    testWidgets('tapping "Mark ready" moves the card to Ready', (tester) async {
      final board = _Board(tester);
      await board.open(initial: [_a001, _a005]);
      board.answerSetStatus(() async {});
      expect(_inColumn('preparing', find.text('#A005')), findsOneWidget);

      await tester.tap(find.text('Mark ready'));
      await tester.pump();

      verify(() => board.repo.setStatus('o-A005', OrderStatus.ready)).called(1);
      // Waiting for the live update: the button can't be tapped twice.
      expect(tester.widget<FilledButton>(_action('o-A005')).onPressed, isNull);

      await board.push([_a001, _a005.copyWith(status: OrderStatus.ready)]);

      expect(_inColumn('ready', find.text('#A005')), findsOneWidget);
      expect(_inColumn('preparing', find.text('#A005')), findsNothing);
      expect(find.text('Ready · 1'), findsOneWidget);
      expect(find.text('Preparing · 0'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('order-o-A005')),
          matching: find.text('Hand over'),
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<FilledButton>(_action('o-A005')).onPressed,
        isNotNull,
      );
    });

    testWidgets('a failed action shows why and re-enables the button', (
      tester,
    ) async {
      final board = _Board(tester);
      await board.open(initial: [_a001]);
      final reply = Completer<void>();
      board.answerSetStatus(() => reply.future);

      await tester.tap(find.text('Accept'));
      await tester.pump();
      expect(tester.widget<FilledButton>(_action('o-A001')).onPressed, isNull);

      // A second tap while running does nothing, and doesn't open the card.
      await tester.tap(_action('o-A001'), warnIfMissed: false);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Detail o-A001'), findsNothing);

      reply.completeError(
        const PostgrestException(message: 'invalid_transition'),
      );
      await tester.pump();
      await tester.pump();

      verify(() => board.repo.setStatus('o-A001', OrderStatus.accepted))
          .called(1);
      expect(
        find.text(
          'This order was already updated. The board shows the latest.',
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<FilledButton>(_action('o-A001')).onPressed,
        isNotNull,
      );
    });
  });

  group('banners', () {
    testWidgets('paused stall shows a banner that opens settings', (
      tester,
    ) async {
      final board = _Board(tester);
      await board.open(stall: _stall.copyWith(paused: true), initial: [_a001]);

      expect(
        find.text('Orders are paused. Students can’t order right now.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Open settings'));
      await tester.pumpAndSettle();
      expect(find.text('Settings screen'), findsOneWidget);
    });

    testWidgets('an open stall has no paused banner', (tester) async {
      final board = _Board(tester);
      await board.open(initial: [_a001]);

      expect(find.textContaining('Orders are paused'), findsNothing);
      expect(find.text('Open settings'), findsNothing);
    });

    testWidgets('a dropped connection keeps the last board and says so', (
      tester,
    ) async {
      final board = _Board(tester);
      await board.open(initial: [_a001, _a005]);
      expect(find.text('Reconnecting…'), findsNothing);

      board.orders.addError(Exception('socket closed'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Reconnecting…'), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Reconnecting…')),
        isSemantics(isLiveRegion: true),
      );
      expect(find.text('#A001'), findsOneWidget);
      expect(find.text('#A005'), findsOneWidget);
      expect(find.text('Couldn’t load this'), findsNothing);

      await board.push([_a001, _a005, _a003]);
      expect(find.text('Reconnecting…'), findsNothing);
      expect(find.text('#A003'), findsOneWidget);
    });

    testWidgets('an error before any data shows a retry', (tester) async {
      final board = _Board(tester)
        ..firstLoad = Stream.error(Exception('offline'));
      await board.open();
      await tester.pump();

      expect(find.text('Couldn’t load this'), findsOneWidget);
      expect(find.text('Reconnecting…'), findsNothing);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(board.loads, 2);
      expect(find.text('Loading orders'), findsOneWidget);

      await board.push([_a001]);
      expect(find.text('#A001'), findsOneWidget);
      expect(find.text('Couldn’t load this'), findsNothing);
    });
  });

  group('new orders', () {
    testWidgets('the first load is silent; a new order rings and flashes', (
      tester,
    ) async {
      final board = _Board(tester);
      await board.open(initial: [_a001, _a002]);

      expect(find.byKey(const ValueKey('flash-o-A001')), findsNothing);
      expect(board.sounds, isEmpty);
      expect(board.haptics, isEmpty);

      board.orders.add([_a001, _a002, _a009]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const ValueKey('flash-o-A009')), findsOneWidget);
      expect(find.byKey(const ValueKey('flash-o-A001')), findsNothing);
      expect(board.sounds.single.arguments, 'SystemSoundType.alert');
      expect(board.haptics.single.arguments, 'HapticFeedbackType.heavyImpact');

      // A status change or the same list again doesn't ring.
      await board.push([
        _a001.copyWith(status: OrderStatus.accepted),
        _a002,
        _a009,
      ]);
      expect(board.sounds, hasLength(1));

      // The flash fades after three seconds.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('flash-o-A009')), findsNothing);
      expect(find.text('#A009'), findsOneWidget);
    });

    testWidgets('leaving the board mid-flash cancels the timers', (
      tester,
    ) async {
      final board = _Board(tester);
      await board.open(initial: [_a001]);
      board.orders.add([_a001, _a009]);
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('flash-o-A009')), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      // No pending timers: the test would fail at the end otherwise.
    });
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('board meets accessibility guidelines (${mode.name})', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final board = _Board(tester);
      await board.open(
        mode: mode,
        stall: _stall.copyWith(paused: true),
        initial: [_a001, _a002, _a005, _a004],
      );

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(
        tester.getSize(_action('o-A001')).height,
        greaterThanOrEqualTo(64),
      );

      // And while reconnecting.
      board.orders.addError(Exception('socket closed'));
      await tester.pump();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }
}
