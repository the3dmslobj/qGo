import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/qgo_colors.dart';
import '../../domain/order_status.dart';
import '../../domain/tracker.dart';

/// Received → Preparing → Ready as a thin three-part bar for the cobalt top
/// of the order tracker.
///
/// Segments up to and including the current step are solid [color] (white
/// on cobalt by default); later ones are a faint track. Each segment has a
/// `tracker-step-<name>` key so tests can read its colour.
///
/// Screen readers hear one live region, e.g. "Step 2 of 3, Preparing", that
/// is announced again whenever the status changes.
class TrackerStepper extends StatelessWidget {
  const TrackerStepper({super.key, required this.status, this.color});

  final OrderStatus status;

  /// The filled colour; defaults to the text colour on cobalt.
  final Color? color;

  /// How strongly the not-yet-reached segments show.
  static const double trackOpacity = 0.28;

  /// What screen readers announce for [status].
  static String semanticsLabelFor(OrderStatus status) {
    final progress = trackerProgress(status);
    final total = TrackerStep.values.length;
    if (progress == null) return status.label;
    if (progress >= total) return 'All $total steps done, ${status.label}';
    return 'Step ${progress + 1} of $total, '
        '${TrackerStep.values[progress].label}';
  }

  @override
  Widget build(BuildContext context) {
    final progress = trackerProgress(status) ?? -1;
    final filled = color ?? context.qgo.onCobalt;
    final track = filled.withValues(alpha: trackOpacity);
    const steps = TrackerStep.values;

    return Semantics(
      container: true,
      liveRegion: true,
      label: semanticsLabelFor(status),
      child: ExcludeSemantics(
        child: Row(
          children: [
            for (var i = 0; i < steps.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Container(
                  key: ValueKey('tracker-step-${steps[i].name}'),
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= progress ? filled : track,
                    borderRadius: const BorderRadius.all(Radius.circular(2)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
