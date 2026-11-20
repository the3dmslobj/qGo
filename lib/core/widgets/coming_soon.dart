import 'package:material_ui/material_ui.dart';

import 'state_views.dart';

/// Placeholder tab for features scheduled in a later build phase.
class ComingSoon extends StatelessWidget {
  const ComingSoon({
    super.key,
    required this.title,
    required this.icon,
    required this.phase,
    required this.detail,
  });

  final String title;
  final IconData icon;
  final int phase;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: EmptyState(
        icon: icon,
        title: 'Coming in phase $phase',
        message: detail,
      ),
    );
  }
}
