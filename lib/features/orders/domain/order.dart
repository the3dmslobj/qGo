import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/json_converters.dart';
import 'order_status.dart';

part 'order.freezed.dart';
part 'order.g.dart';

/// Row in `public.orders`, optionally with its items and stall name
/// (`select('*, order_items(*), stalls(name)')`).
@freezed
abstract class Order with _$Order {
  const factory Order({
    required String id,
    required String orderNo,
    required String stallId,
    required String slotId,
    @LocalDateTimeConverter() required DateTime slotTime,
    @Default(OrderStatus.placed) OrderStatus status,
    String? note,
    required int totalCents,
    required String qrToken,
    @NullableLocalDateTimeConverter() DateTime? readyAt,
    @Default(0) int delayMinutes,
    @Default(PaymentMethod.payAtPickup) PaymentMethod paymentMethod,
    @Default(PaymentStatus.unpaid) PaymentStatus paymentStatus,
    @NullableLocalDateTimeConverter() DateTime? createdAt,
    @JsonKey(name: 'order_items') @Default(<OrderItem>[]) List<OrderItem> items,
    @JsonKey(readValue: _readStallName) String? stallName,

    /// The student's display name, copied onto the order for the staff board.
    String? customerName,
    String? cancelReason,
  }) = _Order;

  const Order._();

  factory Order.fromJson(Map<String, dynamic> json) => _$OrderFromJson(json);

  /// "#A042", as shown to students and called out at the counter.
  String get displayNumber => '#$orderNo';

  /// Slot time pushed back by any delay the stall added.
  DateTime get readyBy => slotTime.add(Duration(minutes: delayMinutes));
}

Object? _readStallName(Map<dynamic, dynamic> json, String key) {
  final stall = json['stalls'];
  return stall is Map ? stall['name'] : json['stall_name'];
}

/// Row in `public.order_items`: name and price as they were when ordered.
@freezed
abstract class OrderItem with _$OrderItem {
  const factory OrderItem({
    required String id,
    String? menuItemId,
    required String name,
    required int unitPriceCents,
    required int quantity,
  }) = _OrderItem;

  const OrderItem._();

  factory OrderItem.fromJson(Map<String, dynamic> json) =>
      _$OrderItemFromJson(json);

  int get totalCents => unitPriceCents * quantity;
}
