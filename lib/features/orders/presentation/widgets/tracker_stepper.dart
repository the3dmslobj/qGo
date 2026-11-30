import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../domain/order_status.dart';
import '../../domain/tracker.dart';
import 'order_status_chip.dart';

/// Received → Preparing → Ready, coloured with the same status tones as the
/// staff board.
///
/// Done steps are filled with their tone and show a tick, the current step is
/// filled, ringed and labelled in bold, and future steps are muted outlines.
/// Each dot has a `tracker-step-<name>` key so tests can read its colour.
///
/// Screen readers hear one live region, e.g. "Step 2 of 3, Preparing", that
/// is announced again whenever the status changes.
class TrackerStepper extends StatelessWidget {
  const TrackerStepper({super.key, required this.status});

  final OrderStatus status;

  /// The order status each step stands for, so it borrows that status' tone.
  static OrderStatus statusOf(TrackerStep step) => switch (step) {
    TrackerStep.received => OrderStatus.placed,
    TrackerStep.preparing => OrderStatus.preparing,
    TrackerStep.ready => OrderStatus.ready,
  };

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
    const steps = TrackerStep.values;
    final last = steps.length - 1;

    return Semantics(
      container: true,
      liveRegion: true,
      label: semanticsLabelFor(status),
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i <= last; i++)
              Expanded(
                child: _Step(
                  step: steps[i],
                  state: i < progress
                      ? _StepState.done
                      : i == progress
                      ? _StepState.current
                      : _StepState.future,
                  // The line into a step fills once it's reached, in the
                  // previous step's tone; the line out once the next one is.
                  lineIn: i == 0
                      ? null
                      : _Line(i <= progress, statusOf(steps[i - 1]).tone),
                  lineOut: i == last
                      ? null
                      : _Line(i < progress, statusOf(steps[i]).tone),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum _StepState { done, current, future }

/// A half connector beside a dot: filled in [tone] when [reached].
class _Line {
  const _Line(this.reached, this.tone);

  final bool reached;
  final StatusTone tone;
}

const double _dot = 40;

class _Step extends StatelessWidget {
  const _Step({
    required this.step,
    required this.state,
    required this.lineIn,
    required this.lineOut,
  });

  final TrackerStep step;
  final _StepState state;
  final _Line? lineIn;
  final _Line? lineOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = TrackerStepper.statusOf(step);
    final tone = context.tone(status.tone);

    final decoration = switch (state) {
      _StepState.done => BoxDecoration(
        color: tone.base,
        shape: BoxShape.circle,
      ),
      _StepState.current => BoxDecoration(
        color: tone.base,
        shape: BoxShape.circle,
        border: Border.all(color: tone.container, width: 4),
      ),
      _StepState.future => BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: scheme.outlineVariant, width: 2),
      ),
    };
    final icon = state == _StepState.done
        ? PhosphorIconsRegular.check
        : status.icon;
    final iconColor = state == _StepState.future
        ? scheme.onSurfaceVariant
        : scheme.surface;

    Widget line(_Line? l) => Expanded(
      child: l == null
          ? const SizedBox.shrink()
          : Container(
              height: 4,
              color: l.reached
                  ? context.tone(l.tone).base
                  : scheme.outlineVariant,
            ),
    );

    return Column(
      children: [
        Row(
          children: [
            line(lineIn),
            Container(
              key: ValueKey('tracker-step-${step.name}'),
              width: _dot,
              height: _dot,
              decoration: decoration,
              child: Icon(icon, size: 20, color: iconColor),
            ),
            line(lineOut),
          ],
        ),
        const SizedBox(height: Gap.xs),
        Text(
          step.label,
          textAlign: TextAlign.center,
          style: state == _StepState.current
              ? theme.textTheme.labelLarge?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w800,
                )
              : theme.textTheme.labelMedium?.copyWith(
                  color: state == _StepState.done
                      ? scheme.onSurface
                      : scheme.onSurfaceVariant,
                ),
        ),
      ],
    );
  }
}
