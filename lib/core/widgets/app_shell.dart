import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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
      Icons.storefront_outlined,
      Icons.storefront_rounded,
    ),
    ShellDestination(
      'Orders',
      Icons.receipt_long_outlined,
      Icons.receipt_long_rounded,
    ),
    ShellDestination(
      'Profile',
      Icons.person_outline_rounded,
      Icons.person_rounded,
    ),
  ];

  static const staffDestinations = [
    ShellDestination(
      'Board',
      Icons.view_kanban_outlined,
      Icons.view_kanban_rounded,
    ),
    ShellDestination(
      'Menu',
      Icons.restaurant_menu_outlined,
      Icons.restaurant_menu_rounded,
    ),
    ShellDestination('Capacity', Icons.tune_outlined, Icons.tune_rounded),
    ShellDestination(
      'Profile',
      Icons.person_outline_rounded,
      Icons.person_rounded,
    ),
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
