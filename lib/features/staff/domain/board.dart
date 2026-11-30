import '../../orders/domain/order.dart';
import '../../orders/domain/order_status.dart';

/// The three columns of the staff order board.
enum BoardColumn {
  newOrders('New'),
  preparing('Preparing'),
  ready('Ready');

  const BoardColumn(this.label);

  final String label;

  /// Where an order sits on the board; `null` once it's off the board
  /// (collected, cancelled, no-show).
  static BoardColumn? of(OrderStatus status) => switch (status) {
    OrderStatus.placed => BoardColumn.newOrders,
    OrderStatus.accepted || OrderStatus.preparing => BoardColumn.preparing,
    OrderStatus.ready => BoardColumn.ready,
    OrderStatus.collected ||
    OrderStatus.cancelled ||
    OrderStatus.noShow => null,
  };
}

/// The one-tap action that moves an order to its next step.
class BoardAction {
  const BoardAction(this.label, this.to);

  final String label;
  final OrderStatus to;
}

/// Accept → Start preparing → Mark ready → Hand over.
BoardAction? primaryAction(OrderStatus status) => switch (status) {
  OrderStatus.placed => const BoardAction('Accept', OrderStatus.accepted),
  OrderStatus.accepted => const BoardAction(
    'Start preparing',
    OrderStatus.preparing,
  ),
  OrderStatus.preparing => const BoardAction('Mark ready', OrderStatus.ready),
  OrderStatus.ready => const BoardAction('Hand over', OrderStatus.collected),
  OrderStatus.collected || OrderStatus.cancelled || OrderStatus.noShow => null,
};

/// Board orders grouped into columns, oldest slot first. Every column is
/// present, possibly empty.
Map<BoardColumn, List<Order>> groupBoard(Iterable<Order> orders) {
  final board = {for (final c in BoardColumn.values) c: <Order>[]};
  for (final order in orders) {
    final column = BoardColumn.of(order.status);
    if (column != null) board[column]!.add(order);
  }
  for (final list in board.values) {
    list.sort(_bySlotThenCreated);
  }
  return board;
}

int _bySlotThenCreated(Order a, Order b) {
  final bySlot = a.readyBy.compareTo(b.readyBy);
  if (bySlot != 0) return bySlot;
  final ac = a.createdAt, bc = b.createdAt;
  if (ac == null || bc == null) return a.orderNo.compareTo(b.orderNo);
  return ac.compareTo(bc);
}

/// "in 12 min", "due now" or "5 min late", against the (delayed) ready time.
String slotCountdown(DateTime readyBy, DateTime now) {
  final minutes = readyBy.difference(now).inSeconds / 60;
  if (minutes >= 1) return 'in ${minutes.ceil()} min';
  if (minutes > -1) return 'due now';
  return '${(-minutes).floor()} min late';
}

/// True once the ready time has passed by a full minute.
bool isPastDue(DateTime readyBy, DateTime now) =>
    now.difference(readyBy).inSeconds >= 60;

/// Ids of "placed" orders in [orders] that weren't in [seen]. The first time
/// the board loads ([seen] is null) nothing counts as new, so opening the
/// app doesn't ring for orders already waiting.
Set<String> newlyPlaced(Set<String>? seen, Iterable<Order> orders) {
  if (seen == null) return const {};
  return {
    for (final o in orders)
      if (o.status == OrderStatus.placed && !seen.contains(o.id)) o.id,
  };
}
