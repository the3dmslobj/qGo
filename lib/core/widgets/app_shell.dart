import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';

class ShellDestination {
  const ShellDestination(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Bottom-navigation scaffold shared by the student and staff areas.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell, required this.destinations});

  final StatefulNavigationShell shell;
  final List<ShellDestination> destinations;

  static const studentDestinations = [
    ShellDestination(
      'Stalls',
      PhosphorIconsRegular.storefront,
      PhosphorIconsFill.storefront,
    ),
    ShellDestination(
      'Orders',
      PhosphorIconsRegular.receipt,
      PhosphorIconsFill.receipt,
    ),
    ShellDestination('Profile', PhosphorIconsFill.user, PhosphorIconsFill.user),
  ];

  static const staffDestinations = [
    ShellDestination(
      'Board',
      PhosphorIconsRegular.kanban,
      PhosphorIconsFill.kanban,
    ),
    ShellDestination(
      'Menu',
      PhosphorIconsRegular.forkKnife,
      PhosphorIconsFill.forkKnife,
    ),
    ShellDestination(
      'Capacity',
      PhosphorIconsRegular.slidersHorizontal,
      PhosphorIconsFill.slidersHorizontal,
    ),
    ShellDestination('Profile', PhosphorIconsFill.user, PhosphorIconsFill.user),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          for (final d in destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: d.label,
            ),
        ],
      ),
    );
  }
}
