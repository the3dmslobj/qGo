import 'order.dart';
import 'order_status.dart';

/// A ready order counts as late once it has waited this long uncollected.
/// Matches the 15-minute no-show rule in `set_order_status()`.
const kLatePickupAfter = Duration(minutes: 15);

/// True when a ready order has waited [kLatePickupAfter] or more. Worked out
/// from `ready_at`, so no server job is needed.
bool isLatePickup(Order order, DateTime now) {
  final readyAt = order.readyAt;
  if (order.status != OrderStatus.ready || readyAt == null) return false;
  return !now.isBefore(readyAt.add(kLatePickupAfter));
}

/// Whole minutes since the order became ready (0 if not ready yet).
int minutesWaiting(Order order, DateTime now) {
  final readyAt = order.readyAt;
  if (readyAt == null || now.isBefore(readyAt)) return 0;
  return now.difference(readyAt).inMinutes;
}

/// Staff may mark a no-show only for a late pickup.
bool canMarkNoShow(Order order, DateTime now) => isLatePickup(order, now);
