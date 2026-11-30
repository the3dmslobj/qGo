import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/core/router/routes.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/domain/order_status.dart';
import 'package:qgo/features/staff/data/staff_repository.dart';
import 'package:qgo/features/staff/presentation/order_detail_screen.dart';
import 'package:qgo/features/staff/presentation/staff_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockRepo extends Mock implements StaffRepository {}

// The clock says 12:00; the 12:20 slot was pushed back 10 minutes.
final _order = Order(
  id: 'o1',
  orderNo: 'A042',
  stallId: 's1',
  slotId: 'slot-1220',
  slotTime: DateTime(2026, 12, 1, 12, 20),
  status: OrderStatus.preparing,
  delayMinutes: 10,
  note: 'No chilli please',
  totalCents: 10500,
  qrToken: 'qr',
  customerName: 'Ploy',
);

const _items = [
  OrderItem(id: 'i1', name: 'Khao Man Gai', unitPriceCents: 4500, quantity: 2),
  OrderItem(id: 'i2', name: 'Soup', unitPriceCents: 1500, quantity: 1),
];

// Ready since 11:43: 17 minutes uncollected at 12:00.
final _late = _order.copyWith(
  status: OrderStatus.ready,
  readyAt: DateTime(2026, 12, 1, 11, 43),
);

const _hint = 'You can mark a no-show 15 minutes after it was ready';
final _noShowButton = find.byKey(const ValueKey('no-show-o1'));

Finder _delay(int minutes) => find.byKey(ValueKey('delay-$minutes'));
final _cancelButton = find.byKey(const Key('cancel-order'));
final _confirmCancel = find.byKey(const Key('confirm-cancel'));

class _Detail {
  _Detail(this.tester);

  final WidgetTester tester;
  final repo = _MockRepo();
  final orders = StreamController<List<Order>>.broadcast();

  Future<void> open({
    ThemeMode mode = ThemeMode.light,
    List<Order>? initial,
    DateTime? now,
  }) async {
    tester.view
      ..physicalSize = const Size(412, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(orders.close);

    final router = GoRouter(
      initialLocation: Routes.staffOrder('o1'),
      routes: [
        GoRoute(
          path: Routes.staffBoard,
          builder: (context, state) => const Scaffold(body: Text('Board')),
          routes: [
            GoRoute(
              path: 'orders/:orderId',
              builder: (context, state) => StaffOrderDetailScreen(
                orderId: state.pathParameters['orderId']!,
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          staffStallIdProvider.overrideWithValue('s1'),
          stallOrdersProvider.overrideWith((ref) => orders.stream),
          orderItemsProvider('o1').overrideWith((ref) async => _items),
          staffRepositoryProvider.overrideWithValue(repo),
          clockProvider.overrideWith(
            (ref) => Stream.value(now ?? DateTime(2026, 12, 1, 12, 0)),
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

  Future<void> push(List<Order> list) async {
    orders.add(list);
    await tester.pumpAndSettle();
  }

  void answerDelay(Future<void> Function() result) {
    when(() => repo.delay(any(), any())).thenAnswer((_) => result());
  }

  void answerSetStatus(Future<void> Function() result) {
    when(() => repo.setStatus(any(), any(), reason: any(named: 'reason')))
        .thenAnswer((_) => result());
  }

  Future<void> openCancelDialog() async {
    await tester.tap(_cancelButton);
    await tester.pumpAndSettle();
    expect(find.text('Cancel #A042?'), findsOneWidget);
  }

  bool get canConfirm =>
      tester.widget<FilledButton>(_confirmCancel).onPressed != null;
}

void main() {
  setUpAll(() => registerFallbackValue(OrderStatus.placed));

  testWidgets('shows the whole order', (tester) async {
    final detail = _Detail(tester);
    await detail.open(initial: [_order]);

    expect(find.text('#A042'), findsWidgets);
    expect(find.text('Ploy'), findsOneWidget);
    expect(find.text('Preparing'), findsOneWidget);
    expect(find.text('Pickup 12:30'), findsOneWidget);
    expect(find.text('Delayed by 10 min'), findsOneWidget);
    expect(find.text('in 30 min'), findsOneWidget);
    expect(find.text('2× Khao Man Gai'), findsOneWidget);
    expect(find.text('฿90'), findsOneWidget);
    expect(find.text('1× Soup'), findsOneWidget);
    expect(find.text('฿15'), findsOneWidget);
    expect(find.text('No chilli please'), findsOneWidget);
    expect(find.text('฿105'), findsOneWidget);
    expect(find.text('Pay at pickup'), findsOneWidget);
    expect(find.text('Mark ready'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('action-o1'))).height,
      greaterThanOrEqualTo(64),
    );
  });

  testWidgets('shows a spinner until the board loads', (tester) async {
    final detail = _Detail(tester);
    await detail.open();

    expect(find.text('Loading order'), findsOneWidget);
    await detail.push([_order]);
    expect(find.text('Ploy'), findsOneWidget);
  });

  testWidgets('an order that left the board says so', (tester) async {
    final detail = _Detail(tester);
    await detail.open(initial: [_order.copyWith(id: 'other')]);

    expect(find.text('This order isn’t on your board any more'), findsOne);
    await tester.tap(find.text('Back to board'));
    await tester.pumpAndSettle();
    expect(find.text('Board'), findsOneWidget);
  });

  testWidgets('the primary action moves the order on', (tester) async {
    final detail = _Detail(tester);
    await detail.open(initial: [_order]);
    detail.answerSetStatus(() async {});

    await tester.tap(find.text('Mark ready'));
    await tester.pump();
    verify(() => detail.repo.setStatus('o1', OrderStatus.ready)).called(1);

    await detail.push([_order.copyWith(status: OrderStatus.ready)]);
    expect(find.text('Hand over'), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);
  });

  group('delay', () {
    testWidgets('each button adds its minutes', (tester) async {
      final detail = _Detail(tester);
      await detail.open(initial: [_order]);
      detail.answerDelay(() async {});

      for (final minutes in [5, 10, 15]) {
        expect(
          tester.getSize(_delay(minutes)).height,
          greaterThanOrEqualTo(64),
        );
        await tester.tap(_delay(minutes));
        // The previous SnackBar animates out before the next one shows.
        await tester.pumpAndSettle();
        verify(() => detail.repo.delay('o1', minutes)).called(1);
        expect(
          find.text(
            'Delayed by $minutes min. The student will see the new time.',
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('buttons are disabled while a delay runs', (tester) async {
      final detail = _Detail(tester);
      await detail.open(initial: [_order]);
      final reply = Completer<void>();
      detail.answerDelay(() => reply.future);

      await tester.tap(_delay(5));
      await tester.pump();
      for (final minutes in [5, 10, 15]) {
        expect(
          tester.widget<OutlinedButton>(_delay(minutes)).onPressed,
          isNull,
        );
      }
      reply.complete();
      await tester.pumpAndSettle();
      expect(tester.widget<OutlinedButton>(_delay(5)).onPressed, isNotNull);
      verify(() => detail.repo.delay('o1', 5)).called(1);
    });

    testWidgets('buttons are disabled once the order is ready', (tester) async {
      final detail = _Detail(tester);
      await detail.open(initial: [_order.copyWith(status: OrderStatus.ready)]);

      for (final minutes in [5, 10, 15]) {
        expect(
          tester.widget<OutlinedButton>(_delay(minutes)).onPressed,
          isNull,
        );
        await tester.tap(_delay(minutes), warnIfMissed: false);
      }
      await tester.pump();
      verifyNever(() => detail.repo.delay(any(), any()));
      // A ready order can't be cancelled any more either.
      expect(_cancelButton, findsNothing);
    });

    testWidgets('a failed delay shows why', (tester) async {
      final detail = _Detail(tester);
      await detail.open(initial: [_order]);
      detail.answerDelay(
        () async => throw const PostgrestException(message: 'delay_too_long'),
      );

      await tester.tap(_delay(15));
      await tester.pump();
      expect(
        find.text('That would delay the order by more than 2 hours.'),
        findsOneWidget,
      );
    });
  });

  group('late pickup', () {
    testWidgets('a late pickup shows "Late" and "Mark as no-show"', (
      tester,
    ) async {
      final detail = _Detail(tester);
      await detail.open(initial: [_late]);

      expect(find.text('Late · 17 min'), findsOneWidget);
      // The chip replaces the slot countdown.
      expect(find.text('in 30 min'), findsNothing);
      expect(find.text('Mark as no-show'), findsOneWidget);
      expect(tester.getSize(_noShowButton).height, greaterThanOrEqualTo(64));
      expect(find.textContaining(_hint), findsNothing);
      expect(find.text('Hand over'), findsOneWidget);
    });

    testWidgets('a ready order that isn\'t late yet says when it can be', (
      tester,
    ) async {
      final detail = _Detail(tester);
      final ready = _order.copyWith(status: OrderStatus.ready);
      await detail.open(
        initial: [ready.copyWith(readyAt: DateTime(2026, 12, 1, 11, 50))],
      );

      expect(find.text('$_hint (in 5 min).'), findsOneWidget);
      expect(find.text('Mark as no-show'), findsNothing);
      expect(find.textContaining('Late ·'), findsNothing);
      expect(find.text('in 30 min'), findsOneWidget);

      // 14½ minutes waited: rounds up to 1 minute left.
      await detail.push([
        ready.copyWith(readyAt: DateTime(2026, 12, 1, 11, 45, 30)),
      ]);
      expect(find.text('$_hint (in 1 min).'), findsOneWidget);

      // No ready time recorded: no countdown in the hint.
      await detail.push([ready]);
      expect(find.text('$_hint.'), findsOneWidget);
    });

    testWidgets('exactly 15 minutes after ready counts as late', (
      tester,
    ) async {
      final detail = _Detail(tester);
      await detail.open(initial: [_late], now: DateTime(2026, 12, 1, 11, 58));
      expect(find.text('Late · 15 min'), findsOneWidget);
      expect(find.text('Mark as no-show'), findsOneWidget);
    });

    testWidgets('orders still being made show no hint', (tester) async {
      final detail = _Detail(tester);
      await detail.open(initial: [_order]);
      expect(find.textContaining(_hint), findsNothing);
      expect(find.text('Mark as no-show'), findsNothing);
    });

    testWidgets('"Mark no-show" sends no-show after confirming', (
      tester,
    ) async {
      final detail = _Detail(tester);
      await detail.open(initial: [_late]);
      detail.answerSetStatus(() async {});

      await tester.tap(find.text('Mark as no-show'));
      await tester.pumpAndSettle();
      expect(find.text('Mark #A042 as not collected?'), findsOneWidget);
      expect(
        find.text('The student didn’t pick it up. This can’t be undone.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Mark no-show'));
      await tester.pumpAndSettle();
      verify(() => detail.repo.setStatus('o1', OrderStatus.noShow)).called(1);
      expect(find.text('#A042 marked as not collected.'), findsOneWidget);

      await detail.push([_late.copyWith(status: OrderStatus.noShow)]);
      expect(find.text('Mark as no-show'), findsNothing);
      expect(find.textContaining('Late ·'), findsNothing);
    });

    testWidgets('"Keep waiting" sends nothing', (tester) async {
      final detail = _Detail(tester);
      await detail.open(initial: [_late]);
      detail.answerSetStatus(() async {});

      await tester.tap(find.text('Mark as no-show'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep waiting'));
      await tester.pumpAndSettle();

      expect(find.text('Mark #A042 as not collected?'), findsNothing);
      verifyNever(
        () => detail.repo.setStatus(any(), any(), reason: any(named: 'reason')),
      );
    });

    testWidgets('a failed no-show shows why', (tester) async {
      final detail = _Detail(tester);
      await detail.open(initial: [_late]);
      detail.answerSetStatus(
        () async => throw const PostgrestException(message: 'not_late_yet'),
      );

      await tester.tap(find.text('Mark as no-show'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark no-show'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'You can mark a no-show 15 minutes after the order was ready.',
        ),
        findsOneWidget,
      );
      expect(tester.widget<OutlinedButton>(_noShowButton).onPressed, isNotNull);
    });
  });

  group('cancel', () {
    testWidgets('needs a reason and sends it', (tester) async {
      final detail = _Detail(tester);
      await detail.open(initial: [_order]);
      detail.answerSetStatus(() async {});

      await detail.openCancelDialog();
      for (final reason in [
        'Sold out',
        'Stall closing early',
        'Student asked',
        'Other',
      ]) {
        expect(find.text(reason), findsOneWidget);
      }
      expect(detail.canConfirm, isFalse);

      await tester.tap(find.text('Sold out'));
      await tester.pump();
      expect(detail.canConfirm, isTrue);

      await tester.tap(_confirmCancel);
      await tester.pumpAndSettle();

      verify(
        () => detail.repo.setStatus(
          'o1',
          OrderStatus.cancelled,
          reason: 'Sold out',
        ),
      ).called(1);
      expect(find.text('Cancel #A042?'), findsNothing);
      expect(find.text('#A042 cancelled.'), findsOneWidget);
    });

    testWidgets('"Other" needs some text', (tester) async {
      final detail = _Detail(tester);
      await detail.open(initial: [_order]);
      detail.answerSetStatus(() async {});

      await detail.openCancelDialog();
      await tester.tap(find.text('Other'));
      await tester.pump();
      expect(detail.canConfirm, isFalse);

      final field = find.byKey(const Key('cancel-reason-text'));
      expect(tester.widget<TextField>(field).maxLength, 120);
      await tester.enterText(field, '   ');
      await tester.pump();
      expect(detail.canConfirm, isFalse);

      await tester.enterText(field, ' Gas ran out ');
      await tester.pump();
      expect(detail.canConfirm, isTrue);

      await tester.tap(_confirmCancel);
      await tester.pumpAndSettle();
      verify(
        () => detail.repo.setStatus(
          'o1',
          OrderStatus.cancelled,
          reason: 'Gas ran out',
        ),
      ).called(1);
    });

    testWidgets('"Keep order" sends nothing', (tester) async {
      final detail = _Detail(tester);
      await detail.open(initial: [_order]);
      detail.answerSetStatus(() async {});

      await detail.openCancelDialog();
      await tester.tap(find.text('Student asked'));
      await tester.pump();
      await tester.tap(find.text('Keep order'));
      await tester.pumpAndSettle();

      expect(find.text('Cancel #A042?'), findsNothing);
      verifyNever(
        () => detail.repo.setStatus(any(), any(), reason: any(named: 'reason')),
      );
    });

    testWidgets('a failed cancel shows why', (tester) async {
      final detail = _Detail(tester);
      await detail.open(initial: [_order]);
      detail.answerSetStatus(
        () async =>
            throw const PostgrestException(message: 'invalid_transition'),
      );

      await detail.openCancelDialog();
      await tester.tap(find.text('Sold out'));
      await tester.pump();
      await tester.tap(_confirmCancel);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'This order was already updated. The board shows the latest.',
        ),
        findsOneWidget,
      );
    });
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('detail meets accessibility guidelines (${mode.name})', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final detail = _Detail(tester);
      await detail.open(mode: mode, initial: [_order]);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(
        tester.getSize(find.byKey(const ValueKey('action-o1'))).height,
        greaterThanOrEqualTo(64),
      );

      // A ready order: disabled delay buttons and a hint.
      await detail.push([_order.copyWith(status: OrderStatus.ready)]);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      // A late pickup, and its no-show dialog.
      await detail.push([_late]);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.tap(find.text('Mark as no-show'));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.tap(find.text('Keep waiting'));
      await tester.pumpAndSettle();

      // And the cancel dialog.
      await detail.push([_order]);
      await detail.openCancelDialog();
      await tester.tap(find.text('Other'));
      await tester.pump();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }
}
