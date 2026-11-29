import 'package:json_annotation/json_annotation.dart';

/// Lifecycle of an order. Mirrors the `order_status` enum and the
/// `order_transition_allowed()` SQL function, which has the final say.
///
/// placed → accepted → preparing → ready → collected.
/// Exits: cancelled (before ready) and no-show (after ready).
enum OrderStatus {
  placed('Received'),
  accepted('Accepted'),
  preparing('Preparing'),
  ready('Ready'),
  collected('Collected'),
  cancelled('Cancelled'),
  @JsonValue('no_show')
  noShow('No-show');

  const OrderStatus(this.label);

  final String label;

  static const _next = <OrderStatus, Set<OrderStatus>>{
    placed: {accepted, cancelled},
    accepted: {preparing, cancelled},
    preparing: {ready, cancelled},
    ready: {collected, noShow},
    collected: {},
    cancelled: {},
    noShow: {},
  };

  bool canTransitionTo(OrderStatus next) => _next[this]!.contains(next);

  /// Still on its way to the student.
  bool get isActive => !isFinal;

  bool get isFinal => _next[this]!.isEmpty;

  /// Students may cancel only before the stall accepts the order.
  bool get studentCanCancel => this == placed;
}

enum PaymentMethod {
  @JsonValue('pay_at_pickup')
  payAtPickup('Pay at pickup'),
  promptpay('PromptPay'),
  truemoney('TrueMoney Wallet');

  const PaymentMethod(this.label);

  final String label;
}

enum PaymentStatus { unpaid, paid, refunded, expired }
