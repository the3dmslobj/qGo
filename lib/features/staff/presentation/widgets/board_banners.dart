import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/text_scale.dart';

/// Shown across the top of the board while the stall has paused orders.
class PausedBanner extends StatelessWidget {
  const PausedBanner({super.key, required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone(StatusTone.warning);
    final message = Text(
      'Orders are paused. Students can’t order right now.',
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: tone.onContainer, fontWeight: FontWeight.w600),
    );
    final button = TextButton(
      onPressed: onOpenSettings,
      style: TextButton.styleFrom(foregroundColor: tone.onContainer),
      child: const Text('Open settings'),
    );
    return Material(
      color: tone.container,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.screen, Gap.xs, Gap.sm, Gap.xs),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // With large text the button goes under the message, so the
            // message keeps a readable width.
            final stacked = context.isCramped(constraints.maxWidth, 320);
            return Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    PhosphorIconsRegular.pauseCircle,
                    color: tone.onContainer,
                  ),
                ),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: stacked
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: Gap.xs),
                            message,
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: button,
                            ),
                          ],
                        )
                      : message,
                ),
                if (!stacked) ...[const SizedBox(width: Gap.sm), button],
              ],
            );
          },
        ),
      ),
    );
  }
}
