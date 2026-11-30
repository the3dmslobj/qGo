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

/// Slim notice while the live connection drops; the last data stays visible.
class ReconnectingBanner extends StatelessWidget {
  const ReconnectingBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      liveRegion: true,
      child: Material(
        color: scheme.surfaceContainerHighest,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.screen,
            vertical: Gap.xs,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.sync_problem_rounded,
                  size: 18,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(width: Gap.sm),
              Text(
                'Reconnecting…',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
