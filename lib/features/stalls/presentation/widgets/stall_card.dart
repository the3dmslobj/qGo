import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/tokens.dart';
import '../../domain/stall.dart';
import '../../domain/stall_availability.dart';
import 'availability.dart';

class StallCard extends StatelessWidget {
  const StallCard({
    super.key,
    required this.stall,
    required this.availability,
    required this.now,
    required this.onTap,
  });

  final Stall stall;
  final StallAvailability availability;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final description = stall.description;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Gap.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        stall.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: Gap.sm),
                    // Never more than half the row, so a long label (or large
                    // text) wraps inside the chip instead of overflowing.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth / 2,
                      ),
                      child: AvailabilityChip(availability: availability),
                    ),
                  ],
                ),
              ),
              if (description != null && description.isNotEmpty) ...[
                const SizedBox(height: Gap.xs),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: Gap.md),
              AvailabilityDetail(availability: availability, now: now),
            ],
          ),
        ),
      ),
    );
  }
}

/// Grey placeholder shaped like a [StallCard], shown while stalls load.
class StallCardSkeleton extends StatelessWidget {
  const StallCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget bar(double? width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: color, borderRadius: Radii.chip),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [bar(160, 20), const Spacer(), bar(64, 24)]),
            const SizedBox(height: Gap.sm),
            bar(null, 14),
            const SizedBox(height: Gap.xs),
            bar(200, 14),
            const SizedBox(height: Gap.md),
            bar(150, 16),
          ],
        ),
      ),
    );
  }
}
