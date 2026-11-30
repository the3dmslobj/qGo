import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/status_colors.dart';
import '../../../../core/utils/clock_time.dart';
import '../../../../core/widgets/status_dot.dart';
import '../../domain/stall_availability.dart';

extension LoadLevelTone on LoadLevel {
  StatusTone get tone => switch (this) {
    LoadLevel.quiet => StatusTone.success,
    LoadLevel.busy => StatusTone.warning,
    LoadLevel.veryBusy => StatusTone.danger,
  };
}

/// "Opens 10:30" or "Opens tomorrow 10:30".
String opensLabel(StallClosed closed, DateTime now) {
  final time = formatClock(closed.opensAt);
  return closed.opensToday(now) ? 'Opens $time' : 'Opens tomorrow $time';
}

extension AvailabilityLook on StallAvailability {
  /// The short state next to the dot: the load level when open, otherwise
  /// "Not taking orders", "Full today" or "Closed".
  String get statusLabel => switch (this) {
    StallOpen(:final load) => load.label,
    StallPaused() => 'Not taking orders',
    StallFull() => 'Full today',
    StallClosed() => 'Closed',
  };

  StatusTone get statusTone => switch (this) {
    StallOpen(:final load) => load.tone,
    StallPaused() => StatusTone.neutral,
    StallFull() => StatusTone.danger,
    StallClosed() => StatusTone.neutral,
  };

  /// Why the stall can't take orders, as a sentence; null while it can, or
  /// when the short time line already says it (closed: "Opens 13:00").
  String? get reason => switch (this) {
    StallPaused() => 'Paused by the stall. Check back soon.',
    StallFull() => 'Every pickup time today is taken.',
    StallOpen() || StallClosed() => null,
  };
}

/// The time line under the status: earliest pickup when open, the opening
/// time when closed, nothing otherwise. [short] gives "from 12:50" for the
/// stall rows; screen readers still hear "Earliest pickup 12:50".
String? availabilityTime(
  StallAvailability availability,
  DateTime now, {
  bool short = false,
}) => switch (availability) {
  StallOpen(:final earliestPickup) =>
    short
        ? 'from ${formatClock(earliestPickup)}'
        : 'Earliest pickup ${formatClock(earliestPickup)}',
  final StallClosed closed => opensLabel(closed, now),
  StallPaused() || StallFull() => null,
};

/// Busy dot and label ("● Quiet", "● Not taking orders").
class AvailabilityStatus extends StatelessWidget {
  const AvailabilityStatus({super.key, required this.availability, this.color});

  final StallAvailability availability;

  /// Label colour; the dot keeps its tone.
  final Color? color;

  @override
  Widget build(BuildContext context) => StatusDot(
    label: availability.statusLabel,
    tone: availability.statusTone,
    color: color,
  );
}
