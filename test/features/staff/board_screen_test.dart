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
  DateTime? readyAt,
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
  readyAt: readyAt,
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
// Ready since 11:43: 17 minutes uncollected, a late pickup.
final _a006 = _order(
  'A006',
  OrderStatus.ready,
  hour: 11,
  minute: 40,
  readyAt: DateTime(2026, 12, 1, 11, 43),
);
// Ready since 11:46: late from 12:01.
final _a007 = _order(
  'A007',
  OrderStatus.ready,
  hour: 11,
  minute: 45,
  readyAt: DateTime(2026, 12, 1, 11, 46),
);

final _all = [_a001, _a002, _a003, _a004, _a005, _a006, _a007, _a009, _done];

Finder _inColumn(String column, Finder finder) => find.descendant(
  of: find.byKey(ValueKey('column-$column')),
  matching: finder,
);

Finder _action(String orderId) => find.byKey(ValueKey('action-$orderId'));

Finder _noShow(String orderId) => find.byKey(ValueKey('no-show-$orderId'));

Finder _inCard(String orderId, Finder finder) => find.descendant(
  of: find.byKey(ValueKey('order-$orderId')),
  matching: finder,
);

class _Board {
  _Board(this.tester);

  final WidgetTester tester;
  final repo = _MockRepo();
  final orders = StreamController<List<Order>>.broadcast();

  /// The board's clock; starts at the `now` given to [open].
  final clock = StreamController<DateTime>.broadcast();
  late GoRouter router;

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
    DateTime? now,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(orders.close);
    // Not awaited: a closed broadcast stream can't hold up the teardown.
    addTearDown(() => unawaited(clock.close()));
    final start = now ?? DateTime(2026, 12, 1, 12, 0);

    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      platformCalls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    router = GoRouter(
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
          path: Routes.staffScan,
          builder: (context, state) =>
              const Scaffold(body: Text('Scan screen')),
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
          clockProvider.overrideWith((ref) async* {
            yield start;
            yield* clock.stream;
          }),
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

      // Labels too wide for equal tabs (the test font is wide) make the
      // tabs scroll: bring the tab on screen first.
      await tester.ensureVisible(find.text('Ready (0)'));
      await tester.pumpAndSettle();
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
      // A subtle click confirms the step went through.
      expect(
        board.haptics.single.arguments,
        'HapticFeedbackType.selectionClick',
      );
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
      // No success click for a step that didn't happen.
      expect(board.haptics, isEmpty);
      expect(
        tester.widget<FilledButton>(_action('o-A001')).onPressed,
        isNotNull,
      );
    });
  });

  group('late pickup', () {
    testWidgets('"Late" shows only 15+ minutes after the order was ready', (
      tester,
    ) async {
      final board = _Board(tester);
      await board.open(
        initial: [_a004, _a006, _a007],
        now: DateTime(2026, 12, 1, 12, 0, 59),
      );

      // A006: ready 17 min ago. Its chip replaces the slot countdown.
      expect(_inCard('o-A006', find.text('Late · 17 min')), findsOneWidget);
      expect(_inCard('o-A006', find.textContaining('min late')), findsNothing);
      expect(_noShow('o-A006'), findsOneWidget);
      expect(
        tester.getSize(_noShow('o-A006')).height,
        greaterThanOrEqualTo(64),
      );
      expect(
        tester.getSemantics(find.text('Late · 17 min')).label,
        contains('Late pickup, waiting 17 min'),
      );

      // A007: ready 14 min ago. A004: ready, but no ready time known.
      for (final id in ['o-A007', 'o-A004']) {
        expect(_inCard(id, find.textContaining('Late ·')), findsNothing);
        expect(_noShow(id), findsNothing);
        expect(_inCard(id, find.textContaining('min late')), findsOneWidget);
      }

      // A minute later A007 has waited 15 minutes.
      board.clock.add(DateTime(2026, 12, 1, 12, 1));
      await tester.pumpAndSettle();
      expect(_inCard('o-A007', find.text('Late · 15 min')), findsOneWidget);
      expect(_noShow('o-A007'), findsOneWidget);
      expect(_noShow('o-A004'), findsNothing);
    });

    testWidgets('a late order that isn\'t ready has no "Late" chip', (
      tester,
    ) async {
      final board = _Board(tester);
      await board.open(
        initial: [_a006.copyWith(status: OrderStatus.preparing)],
      );
      expect(find.textContaining('Late ·'), findsNothing);
      expect(_noShow('o-A006'), findsNothing);
    });

    testWidgets('"No-show" asks first, then marks the order', (tester) async {
      final board = _Board(tester);
      await board.open(initial: [_a006, _a007]);
      board.answerSetStatus(() async {});

      await tester.tap(_noShow('o-A006'));
      await tester.pumpAndSettle();
      expect(find.text('Detail o-A006'), findsNothing);
      expect(find.text('Mark #A006 as not collected?'), findsOneWidget);
      expect(
        find.text('The student didn’t pick it up. This can’t be undone.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Mark no-show'));
      await tester.pumpAndSettle();
      verify(() => board.repo.setStatus('o-A006', OrderStatus.noShow))
          .called(1);
      expect(find.text('Mark #A006 as not collected?'), findsNothing);
      expect(find.text('#A006 marked as not collected.'), findsOneWidget);
      // Waiting for the live update: can't be sent twice.
      expect(tester.widget<FilledButton>(_noShow('o-A006')).onPressed, isNull);

      await board.push([_a006.copyWith(status: OrderStatus.noShow), _a007]);
      expect(find.text('#A006'), findsNothing);
      expect(find.text('Ready · 1'), findsOneWidget);
    });

    testWidgets('"Keep waiting" sends nothing', (tester) async {
      final board = _Board(tester);
      await board.open(initial: [_a006]);
      board.answerSetStatus(() async {});

      await tester.tap(_noShow('o-A006'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep waiting'));
      await tester.pumpAndSettle();

      expect(find.text('Mark #A006 as not collected?'), findsNothing);
      verifyNever(
        () => board.repo.setStatus(any(), any(), reason: any(named: 'reason')),
      );
      expect(
        tester.widget<FilledButton>(_noShow('o-A006')).onPressed,
        isNotNull,
      );
    });

    testWidgets('a failed no-show shows why and re-enables the button', (
      tester,
    ) async {
      final board = _Board(tester);
      await board.open(initial: [_a006]);
      board.answerSetStatus(
        () async => throw const PostgrestException(message: 'not_late_yet'),
      );

      await tester.tap(_noShow('o-A006'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark no-show'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'You can mark a no-show 15 minutes after the order was ready.',
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<FilledButton>(_noShow('o-A006')).onPressed,
        isNotNull,
      );
    });
  });

  group('scan', () {
    testWidgets('the app bar action opens the scanner', (tester) async {
      final board = _Board(tester);
      await board.open(initial: [_a004]);

      await tester.tap(find.byTooltip('Scan to hand over'));
      await tester.pumpAndSettle();
      expect(find.text('Scan screen'), findsOneWidget);

      // Pushed: back returns to the board.
      board.router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Khao Man Gai Corner'), findsOneWidget);
    });

    testWidgets('the big "Scan QR" button opens the scanner', (tester) async {
      final board = _Board(tester);
      await board.open(size: _narrow, initial: [_a004]);

      final fab = find.byKey(const Key('scan-fab'));
      expect(
        find.descendant(of: fab, matching: find.text('Scan QR')),
        findsOneWidget,
      );
      expect(tester.getSize(fab).height, greaterThanOrEqualTo(64));
      await tester.tap(fab);
      await tester.pumpAndSettle();
      expect(find.text('Scan screen'), findsOneWidget);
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

    testWidgets('with reduced motion the flash switches without fading', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final board = _Board(tester);
      await board.open(initial: [_a001]);
      final card = find.descendant(
        of: find.byKey(const ValueKey('order-o-A009')),
        matching: find.byType(AnimatedContainer),
      );
      // The card's painted background, mid-fade or not.
      Color? background() {
        final box = find.descendant(
          of: card,
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.position == DecorationPosition.background,
          ),
        );
        return (tester.widget<DecoratedBox>(box.first).decoration
                as BoxDecoration)
            .color;
      }

      board.orders.add([_a001, _a009]);
      await tester.pump();
      await tester.pump();
      // Still highlighted and still rings: only the motion goes.
      expect(find.byKey(const ValueKey('flash-o-A009')), findsOneWidget);
      expect(board.sounds, hasLength(1));
      expect(tester.widget<AnimatedContainer>(card).duration, Duration.zero);
      final scheme = Theme.of(tester.element(card)).colorScheme;
      expect(background(), isNotNull);
      expect(background(), isNot(scheme.surface));

      // The flash ends: the very next frame shows the plain card, with no
      // 900ms fade in between.
      await tester.pump(kNewOrderFlash);
      await tester.pump();
      expect(find.byKey(const ValueKey('flash-o-A009')), findsNothing);
      expect(background(), scheme.surface);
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
        initial: [_a001, _a002, _a005, _a004, _a006],
      );

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(
        tester.getSize(_action('o-A001')).height,
        greaterThanOrEqualTo(64),
      );
      expect(find.text('Late · 17 min'), findsOneWidget);

      // And the no-show dialog.
      await tester.tap(_noShow('o-A006'));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.tap(find.text('Keep waiting'));
      await tester.pumpAndSettle();

      // And while reconnecting.
      board.orders.addError(Exception('socket closed'));
      await tester.pump();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }
}
