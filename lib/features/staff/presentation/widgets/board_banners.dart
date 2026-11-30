import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';

/// Shown across the top of the board while the stall has paused orders.
class PausedBanner extends StatelessWidget {
  const PausedBanner({super.key, required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone(StatusTone.warning);
    return Material(
      color: tone.container,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.screen, Gap.xs, Gap.sm, Gap.xs),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.pause_circle_outline_rounded,
                color: tone.onContainer,
              ),
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Text(
                'Orders are paused. Students can’t order right now.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: tone.onContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: Gap.sm),
            TextButton(
              onPressed: onOpenSettings,
              style: TextButton.styleFrom(foregroundColor: tone.onContainer),
              child: const Text('Open settings'),
            ),
          ],
        ),
      ),
    );
  }
}
