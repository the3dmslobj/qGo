import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/theme/theme_mode_controller.dart';
import 'package:qgo/core/theme/tokens.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/core/widgets/app_shell.dart';
import 'package:qgo/features/auth/domain/profile.dart';
import 'package:qgo/features/auth/presentation/auth_providers.dart';
import 'package:qgo/features/auth/presentation/join_staff_screen.dart';
import 'package:qgo/features/auth/presentation/sign_in_screen.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/domain/order_status.dart';
import 'package:qgo/features/profile/presentation/profile_screen.dart';
import 'package:qgo/features/slots/domain/slot.dart';
import 'package:qgo/features/slots/presentation/widgets/slot_picker.dart';
import 'package:qgo/features/staff/data/staff_repository.dart';
import 'package:qgo/features/staff/domain/staff_invite.dart';
import 'package:qgo/features/staff/presentation/board_screen.dart';
import 'package:qgo/features/staff/presentation/menu_control_screen.dart';
import 'package:qgo/features/staff/presentation/order_detail_screen.dart';
import 'package:qgo/features/staff/presentation/scan_screen.dart';
import 'package:qgo/features/staff/presentation/settings_screen.dart';
import 'package:qgo/features/staff/presentation/staff_providers.dart';
import 'package:qgo/features/stalls/domain/menu_item.dart';
import 'package:qgo/features/stalls/domain/stall.dart';
import 'package:qgo/features/stalls/presentation/stall_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'a11y_helpers.dart';

class _MockRepo extends Mock implements StaffRepository {}

// Worst-case content: long names, the longest note, long dish names.
const _longStall =
    'Grandma Somchai’s Original Boat Noodles & Crispy Pork Kitchen';
const _longCustomer = 'Phattharaphon Wongsakulchai-Srisawat Na Ayutthaya';
const _longDish =
    'Extra Large Spicy Tom Yum Boat Noodles With Pork Balls And Egg';
final _longNote = List.filled(12, 'no chilli').join(', ').substring(0, 120);

const _stall = Stall(
  id: 's1',
  name: _longStall,
  openFrom: ClockTime(10, 0),
  openUntil: ClockTime(15, 0),
  paused: true,
  prepMinutes: 120,
  slotCapacity: 100,
);

final _now = DateTime(2026, 12, 1, 12, 0);

Order _order(
  String no,
  OrderStatus status, {
  int minute = 20,
  int delay = 0,
  DateTime? readyAt,
  String? cancelReason,
}) => Order(
  id: 'o-$no',
  orderNo: no,
  stallId: 's1',
  slotId: 'slot-$minute',
  slotTime: DateTime(2026, 12, 1, 12, minute),
  status: status,
  totalCents: 1234500,
  qrToken: 'qr-$no',
  delayMinutes: delay,
  note: _longNote,
  customerName: _longCustomer,
  readyAt: readyAt,
  cancelReason: cancelReason,
);

final _placed = _order('A001', OrderStatus.placed, delay: 15);
final _accepted = _order('A002', OrderStatus.accepted, minute: 30);
final _preparing = _order('A003', OrderStatus.preparing, delay: 10);
// Ready since 11:43: 17 minutes uncollected, so "Late" and "No-show".
final _late = _order(
  'A004',
  OrderStatus.ready,
  minute: 0,
  readyAt: DateTime(2026, 12, 1, 11, 43),
);
final _ready = _order(
  'A005',
  OrderStatus.ready,
  readyAt: DateTime(2026, 12, 1, 11, 58),
);
final _cancelled = _order(
  'A006',
  OrderStatus.cancelled,
  cancelReason: 'Stall closing early because the gas ran out this afternoon',
);
final _board = [_placed, _accepted, _preparing, _late, _ready];

const _items = [
  OrderItem(id: 'i1', name: _longDish, unitPriceCents: 99900, quantity: 12),
  OrderItem(id: 'i2', name: _longDish, unitPriceCents: 4500, quantity: 1),
];

List<Override> _staffOverrides(Stream<List<Order>> orders, _MockRepo repo) => [
  staffStallIdProvider.overrideWithValue('s1'),
  myStallProvider.overrideWith((ref) async => _stall),
  stallOrdersProvider.overrideWith((ref) => orders),
  for (final o in [..._board, _cancelled])
    orderItemsProvider(o.id).overrideWith((ref) async => _items),
  staffRepositoryProvider.overrideWithValue(repo),
  clockProvider.overrideWith((ref) => Stream.value(_now)),
];

void main() {
  group('sign in', () {
    for (final mode in kModes) {
      for (final signUp in [false, true]) {
        final label = signUp ? 'create account' : 'sign in';
        testWidgets('$label fits at 2× text (${mode.name})', (tester) async {
          useLargeText(tester);
          final handle = tester.ensureSemantics();
          await tester.pumpWidget(
            ProviderScope(
              child: themedApp(mode: mode, home: const SignInScreen()),
            ),
          );
          expect(tester.takeException(), isNull);
          if (signUp) {
            await expectReachable(tester, find.text('Create account').first);
            await tester.tap(find.text('Create account').first);
            await tester.pumpAndSettle();
          }
          // Show every field's error, with the longest messages.
          await tester.enterText(find.byKey(const ValueKey('email')), 'ploy');
          await tester.enterText(find.byKey(const ValueKey('password')), 'x');
          final submit = find.byType(FilledButton);
          await expectReachable(tester, submit);
          await tester.tap(submit);
          await tester.pumpAndSettle();
          await scrollThrough(tester, verticalScrollable());

          for (final target in [
            find.text('Continue with Google'),
            find.byWidgetPredicate((w) => w is SegmentedButton),
            if (signUp) find.byKey(const ValueKey('name')),
            find.byKey(const ValueKey('email')),
            find.byKey(const ValueKey('password')),
            find.byTooltip('Show password'),
            submit,
            find.textContaining('Stall staff'),
          ]) {
            await expectReachable(tester, target);
          }
          expect(find.textContaining('Enter a valid email'), findsOneWidget);
          expect(find.text('Use at least 8 characters'), findsOneWidget);
          expectNoClippedText(
            tester,
            within: find.byType(Form),
            except: {'Your name', 'University email', 'Password'},
          );
          await expectGuidelines(tester);
          handle.dispose();
        });
      }
    }
  });

  group('join as staff', () {
    for (final mode in kModes) {
      testWidgets('fits at 2× text (${mode.name})', (tester) async {
        useLargeText(tester);
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          ProviderScope(
            child: themedApp(mode: mode, home: const JoinStaffScreen()),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), 'ABC');
        await expectReachable(tester, find.text('Join stall'));
        await tester.tap(find.text('Join stall'));
        await tester.pumpAndSettle();
        await scrollThrough(tester, verticalScrollable());

        await expectReachable(tester, find.byType(TextFormField));
        await expectReachable(tester, find.text('Join stall'));
        expect(find.text('Codes are 10 characters long'), findsOneWidget);
        expectNoClippedText(
          tester,
          within: find.byType(Form),
          // The example code is a placeholder; the text above says how
          // long codes are.
          except: {'Invite code', 'ABCDE12345'},
        );
        await expectGuidelines(tester);
        handle.dispose();
      });
    }
  });

  group('profile', () {
    for (final mode in kModes) {
      for (final staff in [false, true]) {
        final who = staff ? 'staff' : 'student';
        testWidgets('$who fits at 2× text (${mode.name})', (tester) async {
          useLargeText(tester);
          final handle = tester.ensureSemantics();
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();
          final profile = Profile(
            id: 'u1',
            role: staff ? UserRole.staff : UserRole.student,
            displayName: _longCustomer,
            stallId: staff ? 's1' : null,
          );
          final session = Session(
            accessToken: 'token',
            tokenType: 'bearer',
            user: const User(
              id: 'u1',
              appMetadata: {},
              userMetadata: {},
              aud: 'authenticated',
              createdAt: '2026-01-01T00:00:00Z',
              email: 'phattharaphon.wongsakulchai@student.university.ac.th',
            ),
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                authSessionProvider.overrideWith(
                  (ref) => Stream.value(session),
                ),
                currentProfileProvider.overrideWith(
                  (ref) => Stream.value(profile),
                ),
                stallNameProvider('s1').overrideWith((ref) async => _longStall),
              ],
              child: themedApp(mode: mode, home: const ProfileScreen()),
            ),
          );
          await tester.pumpAndSettle();
          await scrollThrough(tester, verticalScrollable());

          for (final target in [
            find.text(_longCustomer),
            find.textContaining(staff ? _longStall : 'Student'),
            find.text('Dark'),
            if (!staff) find.text('Join as stall staff'),
            find.text('Sign out'),
          ]) {
            await expectReachable(tester, target);
          }
          expectNoClippedText(tester, within: find.byType(ListView));
          await expectGuidelines(tester);
          handle.dispose();
        });
      }
    }
  });

  group('staff board (narrow tabs)', () {
    for (final mode in kModes) {
      testWidgets('fits at 2× text (${mode.name})', (tester) async {
        useLargeText(tester);
        final handle = tester.ensureSemantics();
        recordPlatformCalls(tester);
        final orders = StreamController<List<Order>>.broadcast();
        addTearDown(orders.close);
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const StaffBoardScreen(),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            retry: (_, _) => null,
            overrides: _staffOverrides(orders.stream, _MockRepo()),
            child: MaterialApp.router(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: mode,
              routerConfig: router,
            ),
          ),
        );
        await tester.pump();
        orders.add(_board.sublist(1));
        await tester.pumpAndSettle();
        // A new order arrives and flashes.
        orders.add(_board);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.byType(TabBar), findsOneWidget);
        expectNoClippedText(tester, within: find.byType(TabBar));
        expect(find.byKey(const ValueKey('flash-o-A001')), findsOneWidget);

        for (final (i, column) in ['newOrders', 'preparing', 'ready'].indexed) {
          // The tabs may scroll: bring this one on screen first.
          await expectReachable(tester, find.byType(Tab).at(i));
          await tester.tap(find.byType(Tab).at(i));
          await tester.pumpAndSettle();
          final list = verticalScrollable(
            of: find.byKey(ValueKey('column-$column')),
          );
          await scrollThrough(tester, list);
          final actions = find.descendant(
            of: find.byKey(ValueKey('column-$column')),
            matching: find.byWidgetPredicate(
              (w) => w is ButtonStyleButton && w.key is ValueKey<String>,
            ),
          );
          for (final element in actions.evaluate().toList()) {
            final action = find.byKey(element.widget.key!);
            await expectReachable(tester, action);
            expect(
              tester.getSize(action).height,
              greaterThanOrEqualTo(TapTarget.staff),
            );
            // The card's number, read first, isn't squeezed by the chip.
            final id = (element.widget.key! as ValueKey<String>).value
                .replaceFirst(RegExp('^(action|no-show)-'), '');
            final number = find.descendant(
              of: find.byKey(ValueKey('order-$id')),
              matching: find.text('#${id.substring(2)}'),
            );
            expectNotSqueezed(
              tester,
              number,
              fullWidth: tester.getSize(action).width,
            );
          }
          await expectGuidelines(tester);
        }
        expect(find.text(_longCustomer), findsWidgets);
        expect(find.text('Open settings').hitTestable(), findsOneWidget);
        expect(find.byKey(const Key('scan-fab')).hitTestable(), findsOneWidget);

        // Let the flash end, so no timers are left.
        await tester.pump(kNewOrderFlash);
        await tester.pumpAndSettle();
        handle.dispose();
      });
    }
  });

  group('staff order detail', () {
    for (final mode in kModes) {
      for (final order in [_preparing, _late, _ready, _cancelled]) {
        testWidgets('${order.status.name} fits at 2× text (${mode.name})', (
          tester,
        ) async {
          useLargeText(tester);
          final handle = tester.ensureSemantics();
          await tester.pumpWidget(
            ProviderScope(
              retry: (_, _) => null,
              overrides: _staffOverrides(Stream.value([order]), _MockRepo()),
              child: themedApp(
                mode: mode,
                home: StaffOrderDetailScreen(orderId: order.id),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await scrollThrough(tester, verticalScrollable());

          // The number reads in full, before everything else.
          final number = find.text(order.displayNumber).last;
          expectNotSqueezed(
            tester,
            number,
            fullWidth: tester.getSize(find.byType(ListView)).width - 2 * 16,
          );
          for (final target in [
            find.text(_longCustomer),
            find.textContaining('Note:'),
            find.text('Total'),
            find.byKey(ValueKey('action-${order.id}')),
            find.byKey(ValueKey('no-show-${order.id}')),
            find.byKey(const Key('no-show-hint')),
            for (final m in kDelayChoices) find.byKey(ValueKey('delay-$m')),
            find.byKey(const Key('cancel-order')),
            if (order.cancelReason != null) find.textContaining('Reason:'),
          ]) {
            if (target.evaluate().isEmpty) continue;
            await expectReachable(tester, target);
          }
          await expectGuidelines(tester);
          handle.dispose();
        });
      }
    }
  });

  group('scan', () {
    for (final mode in kModes) {
      for (final outcome in ['idle', 'success', 'failure', 'camera off']) {
        testWidgets('$outcome fits at 2× text (${mode.name})', (tester) async {
          useLargeText(tester);
          final handle = tester.ensureSemantics();
          recordPlatformCalls(tester);
          final repo = _MockRepo();
          when(
            () => repo.collect(
              qrToken: any(named: 'qrToken'),
              orderNo: any(named: 'orderNo'),
            ),
          ).thenAnswer((_) async {
            if (outcome == 'failure') {
              throw const PostgrestException(message: 'not_ready');
            }
            return _late.copyWith(status: OrderStatus.collected);
          });
          ValueChanged<String>? onCode;
          void Function(Object)? onError;

          await tester.pumpWidget(
            ProviderScope(
              retry: (_, _) => null,
              overrides: [staffRepositoryProvider.overrideWithValue(repo)],
              child: themedApp(
                mode: mode,
                home: StaffScanScreen(
                  scannerBuilder: (context, code, error) {
                    onCode = code;
                    onError = error;
                    return const ColoredBox(color: Color(0xFF1E1E1E));
                  },
                ),
              ),
            ),
          );
          await tester.pump();
          if (outcome == 'camera off') {
            onError!(Exception('no camera'));
            await tester.pump();
          } else if (outcome != 'idle') {
            onCode!('qr-A004');
            await tester.pump();
            await tester.pump();
          }
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final field = find.byKey(const Key('order-no-field'));
          await expectReachable(tester, field);
          await expectReachable(
            tester,
            find.byKey(const Key('typed-hand-over')),
          );
          // Wide enough to see a whole order number as it's typed.
          expect(tester.getSize(field).width, greaterThanOrEqualTo(200));
          if (outcome == 'success' || outcome == 'failure') {
            final panel = verticalScrollable(
              of: find.byKey(const Key('scan-result')),
            );
            await scrollThrough(tester, panel);
            await expectReachable(
              tester,
              find.byKey(const Key('scan-result-action')),
            );
          }
          await expectGuidelines(tester);
          // Clears the success auto-reset timer.
          await tester.pumpWidget(const SizedBox());
          handle.dispose();
        });
      }
    }
  });

  group('staff menu control', () {
    for (final mode in kModes) {
      testWidgets('fits at 2× text (${mode.name})', (tester) async {
        useLargeText(tester);
        final handle = tester.ensureSemantics();
        final menu = [
          for (var i = 0; i < 6; i++)
            MenuItem(
              id: 'd$i',
              stallId: 's1',
              name: '$_longDish $i',
              priceCents: 1234500,
              category: i < 3 ? 'Noodles and soups of the day' : 'Rice',
              sortOrder: i,
              available: i.isEven,
            ),
        ];
        await tester.pumpWidget(
          ProviderScope(
            retry: (_, _) => null,
            overrides: [
              staffStallIdProvider.overrideWithValue('s1'),
              stallMenuProvider('s1').overrideWith((ref) => Stream.value(menu)),
              staffRepositoryProvider.overrideWithValue(_MockRepo()),
            ],
            child: themedApp(mode: mode, home: const StaffMenuScreen()),
          ),
        );
        await tester.pumpAndSettle();
        await scrollThrough(tester, verticalScrollable());
        for (final item in menu) {
          final tile = find.byKey(ValueKey('dish-${item.id}'));
          await expectReachable(tester, tile);
          expect(
            tester.getSize(tile).height,
            greaterThanOrEqualTo(TapTarget.staff),
          );
        }
        await expectGuidelines(tester);
        handle.dispose();
      });
    }
  });

  group('staff capacity settings', () {
    for (final mode in kModes) {
      testWidgets('fits at 2× text (${mode.name})', (tester) async {
        useLargeText(tester);
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          ProviderScope(
            retry: (_, _) => null,
            overrides: [
              staffStallIdProvider.overrideWithValue('s1'),
              myStallProvider.overrideWith((ref) async => _stall),
              stallInvitesProvider.overrideWith(
                (ref) async => [
                  StaffInvite(code: 'NDLBAR2468', createdAt: DateTime(2026)),
                  StaffInvite(code: 'KMGQRX7FHT', createdAt: DateTime(2026)),
                ],
              ),
              staffRepositoryProvider.overrideWithValue(_MockRepo()),
            ],
            child: themedApp(mode: mode, home: const StaffSettingsScreen()),
          ),
        );
        await tester.pumpAndSettle();
        await scrollThrough(tester, verticalScrollable());
        for (final key in [
          'pause-orders',
          'capacity-minus',
          'capacity-plus',
          'prep-minus',
          'prep-plus',
          'copy-NDLBAR2468',
          'turn-off-KMGQRX7FHT',
          'invite-random',
          'invite-custom',
        ]) {
          await expectReachable(tester, find.byKey(Key(key)));
        }
        expectNoClippedText(tester, within: find.byType(ListView));
        await expectGuidelines(tester);
        handle.dispose();
      });
    }
  });

  group('slot picker', () {
    final slots = [
      for (var i = 0; i < 8; i++)
        Slot(
          id: 's$i',
          stallId: 's1',
          slotTime: DateTime(2026, 12, 1, 12, 10 * (i % 6)),
          capacity: 9,
          booked: i == 2 ? 9 : i,
        ),
    ];

    // 1×: one line with a checkmark. 2× and 3×: two lines (the test font is
    // wider than real ones, so it gets there sooner).
    for (final scale in [1.0, 2.0, 3.0]) {
      for (final mode in kModes) {
        testWidgets('chips show in full at ${scale.toInt()}× text '
            '(${mode.name})', (tester) async {
          useLargeText(tester, scale: scale);
          final handle = tester.ensureSemantics();
          await tester.pumpWidget(
            themedApp(
              mode: mode,
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: SlotPicker(
                    slots: slots,
                    selected: slots[1],
                    onSelected: (_) {},
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expectNoClippedText(tester, within: find.byType(SlotPicker));
          if (scale == 1) expect(find.text('12:10 · 8 left'), findsOneWidget);
          for (final slot in slots) {
            final chip = find.byKey(ValueKey('slot-${slot.id}'));
            await expectReachable(tester, chip);
            // Each chip's label sits inside the chip.
            final label = find.descendant(
              of: chip,
              matching: find.byType(RichText),
            );
            final labelRect = tester.getRect(label.first);
            final chipRect = tester.getRect(chip).inflate(0.5);
            expect(
              chipRect.contains(labelRect.topLeft) &&
                  chipRect.contains(labelRect.bottomRight),
              isTrue,
              reason: 'slot ${slot.id} label spills out of its chip',
            );
          }
          // Read as words, not "12:10 dot 8 left".
          expect(find.bySemanticsLabel('12:10, 8 places left'), findsOneWidget);
          expect(find.bySemanticsLabel('12:20, full'), findsOneWidget);
          await expectGuidelines(tester);
          handle.dispose();
        });
      }
    }
  });

  group('staff shell', () {
    testWidgets('navigation bar fits at 2× text', (tester) async {
      useLargeText(tester);
      final router = GoRouter(
        initialLocation: '/b0',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, shell) => AppShell(
              shell: shell,
              destinations: AppShell.staffDestinations,
              // Test branches use their own paths; show the nav as on a
              // tab root.
              location: AppShell.staffDestinations.first.path,
            ),
            branches: [
              for (var i = 0; i < 4; i++)
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: '/b$i',
                      builder: (context, state) => Text('Branch $i'),
                    ),
                  ],
                ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expectNoClippedText(tester, within: find.byType(NavigationBar));
      await expectGuidelines(tester);
      handle.dispose();
    });
  });
}
