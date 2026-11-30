import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/status_colors.dart';
import '../theme/tokens.dart';

/// Slim notice while the live connection drops; the last data stays visible.
class ReconnectingBanner extends StatelessWidget {
  const ReconnectingBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final tone = context.tone(StatusTone.warning);
    return Semantics(
      liveRegion: true,
      child: Material(
        color: tone.container,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.screen,
            vertical: Gap.sm,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: Icon(
                  PhosphorIconsRegular.cloudWarning,
                  size: 18,
                  color: tone.onContainer,
                ),
              ),
              const SizedBox(width: Gap.sm),
              Flexible(
                child: Text(
                  'Reconnecting…',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: tone.onContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
