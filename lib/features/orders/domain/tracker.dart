import 'order.dart';
import 'order_status.dart';

/// The three steps a student sees: Received → Preparing → Ready.
enum TrackerStep {
  received('Received'),
  preparing('Preparing'),
  ready('Ready');

  const TrackerStep(this.label);

  final String label;
}

/// How far along the stepper an order is: 0 = Received, 1 = Preparing,
/// 2 = Ready, 3 = collected (every step done). `null` when the order left
/// the normal flow (cancelled or not collected).
int? trackerProgress(OrderStatus status) => switch (status) {
  OrderStatus.placed || OrderStatus.accepted => 0,
  OrderStatus.preparing => 1,
  OrderStatus.ready => 2,
  OrderStatus.collected => 3,
  OrderStatus.cancelled || OrderStatus.noShow => null,
};

/// The line under "Ready at 12:42": how long to wait, or what happened.
String studentCountdown(Order order, DateTime now) {
  switch (order.status) {
    case OrderStatus.ready:
      return 'Ready for pickup';
    case OrderStatus.collected:
      return 'Collected. Enjoy your meal!';
    case OrderStatus.cancelled:
      return 'Cancelled';
    case OrderStatus.noShow:
      return 'Not collected';
    case OrderStatus.placed || OrderStatus.accepted || OrderStatus.preparing:
      final seconds = order.readyBy.difference(now).inSeconds;
      if (seconds <= 0) return 'Any minute now';
      final minutes = (seconds / 60).ceil();
      if (minutes < 60) return 'Ready in $minutes min';
      final h = minutes ~/ 60, m = minutes % 60;
      return m == 0 ? 'Ready in $h h' : 'Ready in $h h $m min';
  }
}
