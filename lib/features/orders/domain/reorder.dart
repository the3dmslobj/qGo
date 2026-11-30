import '../../cart/domain/cart.dart';
import '../../stalls/domain/menu_item.dart';
import 'order.dart';

/// What happens when a student taps "Reorder" on a past order.
class ReorderPlan {
  const ReorderPlan({required this.lines, required this.unavailable});

  /// Lines that can go straight into the cart, at today's menu prices.
  final List<CartLine> lines;

  /// Names of dishes that are sold out or no longer on the menu.
  final List<String> unavailable;

  bool get isEmpty => lines.isEmpty;
  bool get isPartial => unavailable.isNotEmpty;
}

/// Matches a past order's items against the stall's current [menu].
/// Quantities are kept (capped at the cart maximum); prices come from the
/// menu, not the old order.
ReorderPlan planReorder(Order order, List<MenuItem> menu) {
  final byId = {for (final m in menu) m.id: m};
  final lines = <CartLine>[];
  final unavailable = <String>[];
  for (final item in order.items) {
    final current = item.menuItemId == null ? null : byId[item.menuItemId];
    if (current == null || !current.available) {
      unavailable.add(item.name);
    } else {
      final quantity = item.quantity > kMaxQuantity
          ? kMaxQuantity
          : item.quantity;
      lines.add(CartLine(item: current, quantity: quantity));
    }
  }
  return ReorderPlan(lines: lines, unavailable: unavailable);
}
