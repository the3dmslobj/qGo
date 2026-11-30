import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/core/theme/app_theme.dart';
import 'package:qgo/core/theme/theme_mode_controller.dart';
import 'package:qgo/core/utils/clock.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/features/auth/domain/profile.dart';
import 'package:qgo/features/auth/presentation/auth_providers.dart';
import 'package:qgo/features/auth/presentation/sign_in_screen.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/domain/order_status.dart';
import 'package:qgo/features/profile/presentation/profile_screen.dart';
import 'package:qgo/features/staff/data/staff_repository.dart';
import 'package:qgo/features/staff/presentation/board_screen.dart';
import 'package:qgo/features/staff/presentation/order_detail_screen.dart';
import 'package:qgo/features/staff/presentation/settings_screen.dart';
import 'package:qgo/features/staff/presentation/staff_providers.dart';
import 'package:qgo/features/stalls/domain/stall.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'a11y_helpers.dart';

class _MockRepo extends Mock implements StaffRepository {}

const _stall = Stall(
  id: 's1',
  name: 'Khao Man Gai Corner',
  openFrom: ClockTime(10, 0),
  openUntil: ClockTime(15, 0),
);

final _order = Order(
  id: 'o1',
  orderNo: 'A042',
  stallId: 's1',
  slotId: 'slot-1220',
  slotTime: DateTime(2026, 12, 1, 12, 20),
  status: OrderStatus.preparing,
  note: 'No chilli please',
  totalCents: 9000,
  qrToken: 'qr',
  customerName: 'Ploy',
);

const _items = [
  OrderItem(id: 'i1', name: 'Khao Man Gai', unitPriceCents: 4500, quantity: 2),
];

/// Labels in the order a screen reader moves through them.
List<String> _readingOrder(WidgetTester tester) => [
  for (final node in tester.semantics.simulatedAccessibilityTraversal())
    if (node.label.isNotEmpty) node.label,
];

/// Where the node that starts with [label] comes in [order], or -1.
int _at(List<String> order, String label) =>
    order.indexWhere((l) => l.startsWith(label));

SemanticsNode _node(WidgetTester tester, String label) =>
    tester.getSemantics(find.bySemanticsLabel(label));

Widget _staff(Widget home) => ProviderScope(
  retry: (_, _) => null,
  overrides: [
    staffStallIdProvider.overrideWithValue('s1'),
    myStallProvider.overrideWith((ref) async => _stall),
    stallOrdersProvider.overrideWith((ref) => Stream.value([_order])),
    orderItemsProvider('o1').overrideWith((ref) async => _items),
    stallInvitesProvider.overrideWith((ref) async => const []),
    staffRepositoryProvider.overrideWithValue(_MockRepo()),
    clockProvider.overrideWith(
      (ref) => Stream.value(DateTime(2026, 12, 1, 12, 0)),
    ),
  ],
  child: themedApp(mode: ThemeMode.light, home: home),
);

void main() {
  testWidgets('sign in: the wordmark is the heading', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      ProviderScope(
        child: themedApp(mode: ThemeMode.light, home: const SignInScreen()),
      ),
    );

    expect(_node(tester, 'qGo'), isSemantics(label: 'qGo', isHeader: true));
    // The icon-only button says what it does.
    expect(find.byTooltip('Show password'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('profile: sections are headings, initials aren\'t read twice', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authSessionProvider.overrideWith((ref) => Stream.value(null)),
          currentProfileProvider.overrideWith(
            (ref) => Stream.value(
              const Profile(id: 'u1', displayName: 'Ploy Srisuk'),
            ),
          ),
        ],
        child: themedApp(mode: ThemeMode.light, home: const ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    for (final section in ['Appearance', 'Account']) {
      expect(_node(tester, section), isSemantics(isHeader: true));
    }
    final order = _readingOrder(tester);
    expect(_at(order, 'Ploy Srisuk'), isNonNegative);
    expect(order.expand((l) => l.split('\n')), isNot(contains('PS')));
    handle.dispose();
  });

  testWidgets('board: each card reads its number before its action', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    tester.view
      ..physicalSize = const Size(1200, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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
        overrides: [
          staffStallIdProvider.overrideWithValue('s1'),
          myStallProvider.overrideWith((ref) async => _stall),
          stallOrdersProvider.overrideWith((ref) => Stream.value([_order])),
          orderItemsProvider('o1').overrideWith((ref) async => _items),
          staffRepositoryProvider.overrideWithValue(_MockRepo()),
          clockProvider.overrideWith(
            (ref) => Stream.value(DateTime(2026, 12, 1, 12, 0)),
          ),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    final order = _readingOrder(tester);
    expect(_at(order, 'Order A042'), isNonNegative);
    expect(_at(order, 'Order A042'), lessThan(order.indexOf('Mark ready')));
    expect(order.join('\n'), contains('Note: No chilli please'));
    // Column titles are headings.
    expect(_node(tester, 'Preparing · 1'), isSemantics(isHeader: true));
    expect(find.byTooltip('Scan to hand over'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('order detail: number, then details, then actions', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _staff(const StaffOrderDetailScreen(orderId: 'o1')),
    );
    await tester.pumpAndSettle();

    final order = _readingOrder(tester);
    final number = _at(order, 'Order A042');
    expect(number, isNonNegative);
    for (final later in ['Items', 'Mark ready', 'Delay order', '+5 min']) {
      expect(order.indexOf(later), greaterThan(number), reason: later);
    }
    expect(_node(tester, 'Items'), isSemantics(isHeader: true));
    expect(_node(tester, 'Delay order'), isSemantics(isHeader: true));
    handle.dispose();
  });

  testWidgets('capacity: the stepper value is announced as it changes', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_staff(const StaffSettingsScreen()));
    await tester.pumpAndSettle();

    expect(
      _node(tester, '8 orders per slot'),
      isSemantics(label: '8 orders per slot', isLiveRegion: true),
    );
    expect(
      _node(tester, '10 minutes prep time'),
      isSemantics(label: '10 minutes prep time', isLiveRegion: true),
    );
    expect(_node(tester, 'Orders per slot'), isSemantics(isHeader: true));
    handle.dispose();
  });
}
