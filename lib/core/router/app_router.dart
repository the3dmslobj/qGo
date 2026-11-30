import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../features/auth/domain/auth_gate.dart';
import '../../features/cart/presentation/cart_screen.dart';
import '../../features/auth/presentation/auth_providers.dart';
import '../../features/auth/presentation/join_staff_screen.dart';
import '../../features/auth/presentation/sign_in_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/orders/presentation/order_tracker_screen.dart';
import '../../features/orders/presentation/orders_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/staff/presentation/board_screen.dart';
import '../../features/staff/presentation/menu_control_screen.dart';
import '../../features/staff/presentation/order_detail_screen.dart';
import '../../features/staff/presentation/scan_screen.dart';
import '../../features/staff/presentation/settings_screen.dart';
import '../../features/stalls/presentation/stall_menu_screen.dart';
import '../../features/stalls/presentation/stalls_screen.dart';
import '../widgets/app_shell.dart';
import 'role_redirect.dart';
import 'routes.dart';

part 'app_router.g.dart';

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  // go_router re-runs `redirect` whenever this notifier fires.
  final gate = ValueNotifier<AuthGate>(ref.read(authGateProvider));
  ref
    ..listen(authGateProvider, (_, next) => gate.value = next)
    ..onDispose(gate.dispose);

  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: gate,
    redirect: (context, state) =>
        resolveRedirect(gate.value, state.matchedLocation),
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: Routes.signIn,
        builder: (context, state) => const SignInScreen(),
      ),
      _studentShell(),
      _staffShell(),
    ],
  );
}

StatefulShellRoute _studentShell() => StatefulShellRoute.indexedStack(
  builder: (context, state, shell) => AppShell(
    shell: shell,
    destinations: AppShell.studentDestinations,
    location: state.uri.path,
  ),
  branches: [
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.studentHome,
          builder: (context, state) => const StallsScreen(),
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
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.studentOrders,
          builder: (context, state) => const OrdersScreen(),
          routes: [
            GoRoute(
              path: ':orderId',
              builder: (context, state) =>
                  OrderTrackerScreen(orderId: state.pathParameters['orderId']!),
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.studentProfile,
          builder: (context, state) => const ProfileScreen(),
          routes: [
            GoRoute(
              path: 'join-staff',
              builder: (context, state) => const JoinStaffScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);

StatefulShellRoute _staffShell() => StatefulShellRoute.indexedStack(
  builder: (context, state, shell) => AppShell(
    shell: shell,
    destinations: AppShell.staffDestinations,
    location: state.uri.path,
  ),
  branches: [
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.staffBoard,
          builder: (context, state) => const StaffBoardScreen(),
          routes: [
            GoRoute(
              path: 'orders/:orderId',
              builder: (context, state) => StaffOrderDetailScreen(
                orderId: state.pathParameters['orderId']!,
              ),
            ),
            GoRoute(
              path: 'scan',
              builder: (context, state) => const StaffScanScreen(),
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.staffMenu,
          builder: (context, state) => const StaffMenuScreen(),
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.staffSettings,
          builder: (context, state) => const StaffSettingsScreen(),
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.staffProfile,
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    ),
  ],
);
