import '../../stalls/domain/stall.dart';
import 'slot.dart';

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// The slots a student can see for [stall] at [now]: today's, starting at
/// least `prep_minutes` from now, earliest first. Full slots are included so
/// the picker can show them as "Full".
///
/// Mirrors the checks in the `place_order()` SQL function, which has the
/// final say.
List<Slot> pickableSlots(Iterable<Slot> slots, Stall stall, DateTime now) {
  final cutoff = now.add(Duration(minutes: stall.prepMinutes));
  final result = slots
      .where(
        (s) =>
            s.stallId == stall.id &&
            !s.slotTime.isBefore(cutoff) &&
            _sameDay(s.slotTime, now),
      )
      .toList();
  result.sort((a, b) => a.slotTime.compareTo(b.slotTime));
  return result;
}

/// The first slot in [pickable] that still has room: the earliest ready time.
Slot? earliestOpenSlot(List<Slot> pickable) {
  for (final s in pickable) {
    if (!s.isFull) return s;
  }
  return null;
}

/// The student's chosen slot if it's still pickable and has room, otherwise
/// the earliest one that does. So a slot filling up mid-checkout falls back
/// to the next best time instead of failing.
Slot? resolveSlot(List<Slot> pickable, String? selectedId) {
  if (selectedId != null) {
    for (final s in pickable) {
      if (s.id == selectedId && !s.isFull) return s;
    }
  }
  return earliestOpenSlot(pickable);
}

/// Share of places still free in [stallId]'s slots starting within the next
/// hour, from 0 to 1. With no slots in that window there's no queue: 1.
double openShareNextHour(Iterable<Slot> slots, String stallId, DateTime now) {
  final until = now.add(const Duration(hours: 1));
  var capacity = 0;
  var left = 0;
  for (final s in slots) {
    if (s.stallId != stallId) continue;
    if (s.slotTime.isBefore(now) || !s.slotTime.isBefore(until)) continue;
    capacity += s.capacity;
    left += s.left;
  }
  return capacity == 0 ? 1 : left / capacity;
}
