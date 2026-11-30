import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/utils/clock_time.dart';
import '../../../../core/widgets/tone_chip.dart';
import '../../domain/stall_availability.dart';

extension LoadLevelTone on LoadLevel {
  StatusTone get tone => switch (this) {
    LoadLevel.quiet => StatusTone.success,
    LoadLevel.busy => StatusTone.warning,
    LoadLevel.veryBusy => StatusTone.danger,
  };

  IconData get icon => switch (this) {
    LoadLevel.quiet => PhosphorIconsRegular.smiley,
    LoadLevel.busy => PhosphorIconsRegular.users,
    LoadLevel.veryBusy => PhosphorIconsRegular.fire,
  };
}

/// "Opens 10:30" or "Opens tomorrow 10:30".
String opensLabel(StallClosed closed, DateTime now) {
  final time = formatClock(closed.opensAt);
  return closed.opensToday(now) ? 'Opens $time' : 'Opens tomorrow $time';
}

/// The one chip that sums up a stall's state: its load badge when open,
/// otherwise "Not taking orders" or "Closed".
class AvailabilityChip extends StatelessWidget {
  const AvailabilityChip({super.key, required this.availability});

  final StallAvailability availability;

  @override
  Widget build(BuildContext context) => switch (availability) {
    StallOpen(:final load) => ToneChip(
      label: load.label,
      tone: load.tone,
      icon: load.icon,
    ),
    StallPaused() => const ToneChip(
      label: 'Not taking orders',
      tone: StatusTone.neutral,
      icon: PhosphorIconsRegular.pauseCircle,
    ),
    StallFull() => const ToneChip(
      label: 'Full today',
      tone: StatusTone.danger,
      icon: PhosphorIconsRegular.prohibit,
    ),
    StallClosed() => const ToneChip(
      label: 'Closed',
      tone: StatusTone.neutral,
      icon: PhosphorIconsRegular.clock,
    ),
  };
}

/// Secondary line under the chip: earliest pickup, or when it opens.
class AvailabilityDetail extends StatelessWidget {
  const AvailabilityDetail({
    super.key,
    required this.availability,
    required this.now,
  });

  final StallAvailability availability;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, text) = switch (availability) {
      StallOpen(:final earliestPickup) => (
        PhosphorIconsRegular.timer,
        'Earliest pickup ${formatClock(earliestPickup)}',
      ),
      StallPaused() => (
        PhosphorIconsRegular.info,
        'Paused by the stall. Check back soon.',
      ),
      StallFull() => (
        PhosphorIconsRegular.calendarX,
        'Every pickup time today is taken.',
      ),
      final StallClosed closed => (
        PhosphorIconsRegular.calendar,
        opensLabel(closed, now),
      ),
    };
    return Row(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
