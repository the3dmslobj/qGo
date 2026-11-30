import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/qgo_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../domain/stall.dart';
import '../../domain/stall_availability.dart';
import 'availability.dart';
import 'stall_icon.dart';

/// Text scale from which the busy dot and pickup time move under the name,
/// so long names keep a useful width.
const double _stackFromScale = 1.6;

/// One stall on the student home: icon tile, name and description, and on
/// the right its busy dot and earliest pickup. Stalls that can't take orders
/// are dimmed (muted text, grey tile) with their reason.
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
    final qgo = context.qgo;
    final dimmed = !availability.canOrder;
    final description = stall.description;
    final reason = availability.reason;
    final mute = TextStyle(color: qgo.mute);
    final stack =
        MediaQuery.textScalerOf(context).scale(10) / 10 >= _stackFromScale;

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          stall.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            color: dimmed ? qgo.mute : null,
          ),
        ),
        if (description != null && description.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.merge(mute),
          ),
        ],
        if (reason != null) ...[
          const SizedBox(height: 2),
          Text(reason, style: theme.textTheme.bodySmall?.merge(mute)),
        ],
      ],
    );

    final status = _StatusColumn(
      availability: availability,
      now: now,
      dimmed: dimmed,
      align: stack ? CrossAxisAlignment.start : CrossAxisAlignment.end,
    );

    return Material(
      color: qgo.surfaceSoft,
      borderRadius: Radii.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Gap.md),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (stack) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StallIconTile(name: stall.name, dimmed: dimmed),
                    const SizedBox(width: Gap.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          text,
                          const SizedBox(height: Gap.sm),
                          status,
                        ],
                      ),
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  StallIconTile(name: stall.name, dimmed: dimmed),
                  const SizedBox(width: Gap.md),
                  Expanded(child: text),
                  const SizedBox(width: Gap.md),
                  // Never more than ~40% of the row, so a long label wraps
                  // instead of squeezing the name.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * 0.4,
                    ),
                    child: status,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _StatusColumn extends StatelessWidget {
  const _StatusColumn({
    required this.availability,
    required this.now,
    required this.dimmed,
    required this.align,
  });

  final StallAvailability availability;
  final DateTime now;
  final bool dimmed;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final qgo = context.qgo;
    final time = availabilityTime(availability, now, short: true);
    final spoken = availabilityTime(availability, now);
    final end = align == CrossAxisAlignment.end;
    return Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        AvailabilityStatus(
          availability: availability,
          color: dimmed ? qgo.mute : null,
        ),
        if (time != null) ...[
          const SizedBox(height: 2),
          Semantics(
            label: spoken,
            child: ExcludeSemantics(
              child: Text(
                time,
                textAlign: end ? TextAlign.end : TextAlign.start,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: qgo.mute,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The 52dp rounded square holding the stall's icon (no photos exist).
class StallIconTile extends StatelessWidget {
  const StallIconTile({super.key, required this.name, this.dimmed = false});

  final String name;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final qgo = context.qgo;
    return ExcludeSemantics(
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: dimmed ? qgo.line : qgo.cobaltSoft,
          borderRadius: const BorderRadius.all(Radius.circular(Radii.md)),
        ),
        child: Icon(
          stallIcon(name),
          size: 26,
          color: dimmed ? qgo.mute : qgo.onCobaltSoft,
        ),
      ),
    );
  }
}

/// Placeholder shaped like a [StallCard], shown while stalls load.
class StallCardSkeleton extends StatelessWidget {
  const StallCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final qgo = context.qgo;
    Widget bar(double? width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: qgo.line, borderRadius: Radii.chip),
    );

    return Container(
      padding: const EdgeInsets.all(Gap.md),
      decoration: BoxDecoration(
        color: qgo.surfaceSoft,
        borderRadius: Radii.card,
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: qgo.line,
              borderRadius: const BorderRadius.all(Radius.circular(Radii.md)),
            ),
          ),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(140, 16),
                const SizedBox(height: Gap.sm),
                bar(null, 12),
              ],
            ),
          ),
          const SizedBox(width: Gap.lg),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              bar(56, 12),
              const SizedBox(height: Gap.sm),
              bar(64, 12),
            ],
          ),
        ],
      ),
    );
  }
}
