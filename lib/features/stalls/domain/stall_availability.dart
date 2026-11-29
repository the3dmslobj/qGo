import '../../slots/domain/slot.dart';
import '../../slots/domain/slot_rules.dart';
import 'stall.dart';

/// Pickup slots are 10 minutes long, starting at the stall's `open_from`.
const kSlotMinutes = 10;

/// How busy a stall is, from the share of the next hour's slots still open.
enum LoadLevel {
  quiet('Quiet'),
  busy('Busy'),
  veryBusy('Very busy');

  const LoadLevel(this.label);

  final String label;

  /// More than 50% open → quiet, 20–50% → busy, under 20% → very busy.
  static LoadLevel fromOpenShare(double openShare) {
    if (openShare > 0.5) return LoadLevel.quiet;
    if (openShare >= 0.2) return LoadLevel.busy;
    return LoadLevel.veryBusy;
  }
}

/// Whether a student can order from a stall right now, and what to show.
sealed class StallAvailability {
  const StallAvailability();

  bool get canOrder => this is StallOpen;
}

final class StallOpen extends StallAvailability {
  const StallOpen({required this.earliestPickup, required this.load});

  /// Start of the first slot at least `prep_minutes` from now.
  final DateTime earliestPickup;
  final LoadLevel load;
}

/// Staff switched "Pause orders" on.
final class StallPaused extends StallAvailability {
  const StallPaused();
}

/// Open, but every pickup slot left today is fully booked.
final class StallFull extends StallAvailability {
  const StallFull();
}

/// Outside opening hours, or no slot left today.
final class StallClosed extends StallAvailability {
  const StallClosed({required this.opensAt});

  /// Next opening time: later today, or tomorrow.
  final DateTime opensAt;

  bool opensToday(DateTime now) =>
      opensAt.year == now.year &&
      opensAt.month == now.month &&
      opensAt.day == now.day;
}

/// Works out [StallAvailability] for [stall] at [now].
///
/// With today's [slots], the earliest pickup is the first slot with room and
/// the load badge comes from how full the next hour is. Until slots have
/// loaded (or if none exist), it falls back to the stall's settings: the
/// 10-minute grid from `open_from`, with every slot assumed open.
StallAvailability availabilityOf(
  Stall stall,
  DateTime now, {
  Iterable<Slot>? slots,
}) {
  final opens = stall.openFrom.on(now);
  final closes = stall.openUntil.on(now);
  final opensTomorrow = stall.openFrom.on(now.add(const Duration(days: 1)));

  if (now.isBefore(opens)) return StallClosed(opensAt: opens);
  if (!now.isBefore(closes)) return StallClosed(opensAt: opensTomorrow);

  final mine = slots?.where((s) => s.stallId == stall.id).toList() ?? const [];
  if (mine.isEmpty) {
    final pickup = earliestPickup(stall, now);
    if (pickup == null) return StallClosed(opensAt: opensTomorrow);
    if (stall.paused) return const StallPaused();
    return StallOpen(earliestPickup: pickup, load: LoadLevel.quiet);
  }

  final pickable = pickableSlots(mine, stall, now);
  if (pickable.isEmpty) return StallClosed(opensAt: opensTomorrow);
  if (stall.paused) return const StallPaused();
  final earliest = earliestOpenSlot(pickable);
  if (earliest == null) return const StallFull();
  return StallOpen(
    earliestPickup: earliest.slotTime,
    load: LoadLevel.fromOpenShare(openShareNextHour(mine, stall.id, now)),
  );
}

/// Start of the first slot that begins at least `prep_minutes` after [now],
/// or `null` if that would be after today's last slot.
DateTime? earliestPickup(Stall stall, DateTime now) {
  final opens = stall.openFrom.on(now);
  final lastSlot = stall.openUntil
      .on(now)
      .subtract(const Duration(minutes: kSlotMinutes));

  var ready = now.add(Duration(minutes: stall.prepMinutes));
  if (ready.isBefore(opens)) ready = opens;

  // Round up to the slot grid that starts at open_from. Any leftover seconds
  // count as a started minute, so 12:30:20 never maps to a 12:30 slot.
  final sinceOpen = ready.difference(opens);
  var minutes = sinceOpen.inMinutes;
  if (sinceOpen > Duration(minutes: minutes)) minutes += 1;
  final slots = (minutes + kSlotMinutes - 1) ~/ kSlotMinutes;
  final slot = opens.add(Duration(minutes: slots * kSlotMinutes));

  return slot.isAfter(lastSlot) ? null : slot;
}
