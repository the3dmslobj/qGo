import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../router/routes.dart';
import '../theme/app_icons.dart';
import 'floating_pill_nav.dart';

class ShellDestination {
  const ShellDestination(this.label, this.icon, this.selectedIcon, this.path);

  final String label;
  final IconData icon;
  final IconData selectedIcon;

  /// The tab's root route. The floating nav shows only there.
  final String path;
}

/// True when [location] is one of the tab roots, so the floating nav shows.
/// Screens opened inside a tab (stall menu, cart, tracker…) hide it.
bool isTabRoot(String location, Iterable<ShellDestination> destinations) {
  final path = location.length > 1 && location.endsWith('/')
      ? location.substring(0, location.length - 1)
      : location;
  return destinations.any((d) => d.path == path);
}

/// Tab scaffold shared by the student and staff areas, with the floating
/// pill navigation on the tab roots.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.shell,
    required this.destinations,
    required this.location,
  });

  final StatefulNavigationShell shell;
  final List<ShellDestination> destinations;

  /// The current route path, e.g. `/s/home/cart`.
  final String location;

  static const studentDestinations = [
    ShellDestination(
      'Stalls',
      PhosphorIconsRegular.storefront,
      PhosphorIconsFill.storefront,
      Routes.studentHome,
    ),
    ShellDestination(
      'Orders',
      PhosphorIconsRegular.receipt,
      PhosphorIconsFill.receipt,
      Routes.studentOrders,
    ),
    ShellDestination(
      'Profile',
      PhosphorIconsRegular.user,
      PhosphorIconsFill.user,
      Routes.studentProfile,
    ),
  ];

  static const staffDestinations = [
    ShellDestination(
      'Board',
      PhosphorIconsRegular.kanban,
      PhosphorIconsFill.kanban,
      Routes.staffBoard,
    ),
    ShellDestination(
      'Menu',
      PhosphorIconsRegular.forkKnife,
      PhosphorIconsFill.forkKnife,
      Routes.staffMenu,
    ),
    ShellDestination(
      'Capacity',
      PhosphorIconsRegular.slidersHorizontal,
      PhosphorIconsFill.slidersHorizontal,
      Routes.staffSettings,
    ),
    ShellDestination(
      'Profile',
      PhosphorIconsRegular.user,
      PhosphorIconsFill.user,
      Routes.staffProfile,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final showNav = isTabRoot(location, destinations);
    return Scaffold(
      // The body runs under the floating nav; MediaQuery's bottom padding
      // grows by the nav's height so content can clear it.
      extendBody: true,
      body: shell,
      bottomNavigationBar: showNav
          ? FloatingPillNav(
              destinations: [
                for (final d in destinations)
                  PillNavItem(d.label, d.icon, d.selectedIcon),
              ],
              selectedIndex: shell.currentIndex,
              onSelected: (i) =>
                  shell.goBranch(i, initialLocation: i == shell.currentIndex),
            )
          : null,
    );
  }
}
