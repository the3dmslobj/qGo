// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Order _$OrderFromJson(Map<String, dynamic> json) => _Order(
  id: json['id'] as String,
  orderNo: json['order_no'] as String,
  stallId: json['stall_id'] as String,
  slotId: json['slot_id'] as String,
  slotTime: const LocalDateTimeConverter().fromJson(
    json['slot_time'] as String,
  ),
  status:
      $enumDecodeNullable(_$OrderStatusEnumMap, json['status']) ??
      OrderStatus.placed,
  note: json['note'] as String?,
  totalCents: (json['total_cents'] as num).toInt(),
  qrToken: json['qr_token'] as String,
  readyAt: const NullableLocalDateTimeConverter().fromJson(
    json['ready_at'] as String?,
  ),
  delayMinutes: (json['delay_minutes'] as num?)?.toInt() ?? 0,
  paymentMethod:
      $enumDecodeNullable(_$PaymentMethodEnumMap, json['payment_method']) ??
      PaymentMethod.payAtPickup,
  paymentStatus:
      $enumDecodeNullable(_$PaymentStatusEnumMap, json['payment_status']) ??
      PaymentStatus.unpaid,
  createdAt: const NullableLocalDateTimeConverter().fromJson(
    json['created_at'] as String?,
  ),
  items:
      (json['order_items'] as List<dynamic>?)
          ?.map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <OrderItem>[],
  stallName: _readStallName(json, 'stall_name') as String?,
  customerName: json['customer_name'] as String?,
  cancelReason: json['cancel_reason'] as String?,
);

Map<String, dynamic> _$OrderToJson(_Order instance) => <String, dynamic>{
  'id': instance.id,
  'order_no': instance.orderNo,
  'stall_id': instance.stallId,
  'slot_id': instance.slotId,
  'slot_time': const LocalDateTimeConverter().toJson(instance.slotTime),
  'status': _$OrderStatusEnumMap[instance.status]!,
  'note': instance.note,
  'total_cents': instance.totalCents,
  'qr_token': instance.qrToken,
  'ready_at': const NullableLocalDateTimeConverter().toJson(instance.readyAt),
  'delay_minutes': instance.delayMinutes,
  'payment_method': _$PaymentMethodEnumMap[instance.paymentMethod]!,
  'payment_status': _$PaymentStatusEnumMap[instance.paymentStatus]!,
  'created_at': const NullableLocalDateTimeConverter().toJson(
    instance.createdAt,
  ),
  'order_items': instance.items.map((e) => e.toJson()).toList(),
  'stall_name': instance.stallName,
  'customer_name': instance.customerName,
  'cancel_reason': instance.cancelReason,
};

const _$OrderStatusEnumMap = {
  OrderStatus.placed: 'placed',
  OrderStatus.accepted: 'accepted',
  OrderStatus.preparing: 'preparing',
  OrderStatus.ready: 'ready',
  OrderStatus.collected: 'collected',
  OrderStatus.cancelled: 'cancelled',
  OrderStatus.noShow: 'no_show',
};

const _$PaymentMethodEnumMap = {
  PaymentMethod.payAtPickup: 'pay_at_pickup',
  PaymentMethod.promptpay: 'promptpay',
  PaymentMethod.truemoney: 'truemoney',
};

const _$PaymentStatusEnumMap = {
  PaymentStatus.unpaid: 'unpaid',
  PaymentStatus.paid: 'paid',
  PaymentStatus.refunded: 'refunded',
  PaymentStatus.expired: 'expired',
};

_OrderItem _$OrderItemFromJson(Map<String, dynamic> json) => _OrderItem(
  id: json['id'] as String,
  menuItemId: json['menu_item_id'] as String?,
  name: json['name'] as String,
  unitPriceCents: (json['unit_price_cents'] as num).toInt(),
  quantity: (json['quantity'] as num).toInt(),
);

Map<String, dynamic> _$OrderItemToJson(_OrderItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'menu_item_id': instance.menuItemId,
      'name': instance.name,
      'unit_price_cents': instance.unitPriceCents,
      'quantity': instance.quantity,
    };
