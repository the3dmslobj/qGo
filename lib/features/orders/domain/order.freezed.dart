// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'order.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Order {

 String get id; String get orderNo; String get stallId; String get slotId;@LocalDateTimeConverter() DateTime get slotTime; OrderStatus get status; String? get note; int get totalCents; String get qrToken;@NullableLocalDateTimeConverter() DateTime? get readyAt; int get delayMinutes; PaymentMethod get paymentMethod; PaymentStatus get paymentStatus;@NullableLocalDateTimeConverter() DateTime? get createdAt;@JsonKey(name: 'order_items') List<OrderItem> get items;@JsonKey(readValue: _readStallName) String? get stallName;/// The student's display name, copied onto the order for the staff board.
 String? get customerName; String? get cancelReason;
/// Create a copy of Order
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OrderCopyWith<Order> get copyWith => _$OrderCopyWithImpl<Order>(this as Order, _$identity);

  /// Serializes this Order to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Order;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Order&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.orderNo, _this.orderNo) || other.orderNo == _this.orderNo)&&(identical(other.stallId, _this.stallId) || other.stallId == _this.stallId)&&(identical(other.slotId, _this.slotId) || other.slotId == _this.slotId)&&(identical(other.slotTime, _this.slotTime) || other.slotTime == _this.slotTime)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.totalCents, _this.totalCents) || other.totalCents == _this.totalCents)&&(identical(other.qrToken, _this.qrToken) || other.qrToken == _this.qrToken)&&(identical(other.readyAt, _this.readyAt) || other.readyAt == _this.readyAt)&&(identical(other.delayMinutes, _this.delayMinutes) || other.delayMinutes == _this.delayMinutes)&&(identical(other.paymentMethod, _this.paymentMethod) || other.paymentMethod == _this.paymentMethod)&&(identical(other.paymentStatus, _this.paymentStatus) || other.paymentStatus == _this.paymentStatus)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.stallName, _this.stallName) || other.stallName == _this.stallName)&&(identical(other.customerName, _this.customerName) || other.customerName == _this.customerName)&&(identical(other.cancelReason, _this.cancelReason) || other.cancelReason == _this.cancelReason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Order;
  return Object.hash(runtimeType,_this.id,_this.orderNo,_this.stallId,_this.slotId,_this.slotTime,_this.status,_this.note,_this.totalCents,_this.qrToken,_this.readyAt,_this.delayMinutes,_this.paymentMethod,_this.paymentStatus,_this.createdAt,const DeepCollectionEquality().hash(_this.items),_this.stallName,_this.customerName,_this.cancelReason);
}

@override
String toString() {
  final _this = this as Order;
  return 'Order(id: ${_this.id}, orderNo: ${_this.orderNo}, stallId: ${_this.stallId}, slotId: ${_this.slotId}, slotTime: ${_this.slotTime}, status: ${_this.status}, note: ${_this.note}, totalCents: ${_this.totalCents}, qrToken: ${_this.qrToken}, readyAt: ${_this.readyAt}, delayMinutes: ${_this.delayMinutes}, paymentMethod: ${_this.paymentMethod}, paymentStatus: ${_this.paymentStatus}, createdAt: ${_this.createdAt}, items: ${_this.items}, stallName: ${_this.stallName}, customerName: ${_this.customerName}, cancelReason: ${_this.cancelReason})';
}


}

/// @nodoc
abstract mixin class $OrderCopyWith<$Res>  {
  factory $OrderCopyWith(Order value, $Res Function(Order) _then) = _$OrderCopyWithImpl;
@useResult
$Res call({
 String id, String orderNo, String stallId, String slotId,@LocalDateTimeConverter() DateTime slotTime, OrderStatus status, String? note, int totalCents, String qrToken,@NullableLocalDateTimeConverter() DateTime? readyAt, int delayMinutes, PaymentMethod paymentMethod, PaymentStatus paymentStatus,@NullableLocalDateTimeConverter() DateTime? createdAt,@JsonKey(name: 'order_items') List<OrderItem> items,@JsonKey(readValue: _readStallName) String? stallName, String? customerName, String? cancelReason
});




}
/// @nodoc
class _$OrderCopyWithImpl<$Res>
    implements $OrderCopyWith<$Res> {
  _$OrderCopyWithImpl(this._self, this._then);

  final Order _self;
  final $Res Function(Order) _then;

/// Create a copy of Order
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? orderNo = null,Object? stallId = null,Object? slotId = null,Object? slotTime = null,Object? status = null,Object? note = freezed,Object? totalCents = null,Object? qrToken = null,Object? readyAt = freezed,Object? delayMinutes = null,Object? paymentMethod = null,Object? paymentStatus = null,Object? createdAt = freezed,Object? items = null,Object? stallName = freezed,Object? customerName = freezed,Object? cancelReason = freezed,}) {
  return _then(Order(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orderNo: null == orderNo ? _self.orderNo : orderNo // ignore: cast_nullable_to_non_nullable
as String,stallId: null == stallId ? _self.stallId : stallId // ignore: cast_nullable_to_non_nullable
as String,slotId: null == slotId ? _self.slotId : slotId // ignore: cast_nullable_to_non_nullable
as String,slotTime: null == slotTime ? _self.slotTime : slotTime // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as OrderStatus,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,totalCents: null == totalCents ? _self.totalCents : totalCents // ignore: cast_nullable_to_non_nullable
as int,qrToken: null == qrToken ? _self.qrToken : qrToken // ignore: cast_nullable_to_non_nullable
as String,readyAt: freezed == readyAt ? _self.readyAt : readyAt // ignore: cast_nullable_to_non_nullable
as DateTime?,delayMinutes: null == delayMinutes ? _self.delayMinutes : delayMinutes // ignore: cast_nullable_to_non_nullable
as int,paymentMethod: null == paymentMethod ? _self.paymentMethod : paymentMethod // ignore: cast_nullable_to_non_nullable
as PaymentMethod,paymentStatus: null == paymentStatus ? _self.paymentStatus : paymentStatus // ignore: cast_nullable_to_non_nullable
as PaymentStatus,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<OrderItem>,stallName: freezed == stallName ? _self.stallName : stallName // ignore: cast_nullable_to_non_nullable
as String?,customerName: freezed == customerName ? _self.customerName : customerName // ignore: cast_nullable_to_non_nullable
as String?,cancelReason: freezed == cancelReason ? _self.cancelReason : cancelReason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Order].
extension OrderPatterns on Order {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Order value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Order() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Order value)  $default,){
final _that = this;
switch (_that) {
case _Order():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Order value)?  $default,){
final _that = this;
switch (_that) {
case _Order() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String orderNo,  String stallId,  String slotId, @LocalDateTimeConverter()  DateTime slotTime,  OrderStatus status,  String? note,  int totalCents,  String qrToken, @NullableLocalDateTimeConverter()  DateTime? readyAt,  int delayMinutes,  PaymentMethod paymentMethod,  PaymentStatus paymentStatus, @NullableLocalDateTimeConverter()  DateTime? createdAt, @JsonKey(name: 'order_items')  List<OrderItem> items, @JsonKey(readValue: _readStallName)  String? stallName,  String? customerName,  String? cancelReason)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Order() when $default != null:
return $default(_that.id,_that.orderNo,_that.stallId,_that.slotId,_that.slotTime,_that.status,_that.note,_that.totalCents,_that.qrToken,_that.readyAt,_that.delayMinutes,_that.paymentMethod,_that.paymentStatus,_that.createdAt,_that.items,_that.stallName,_that.customerName,_that.cancelReason);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String orderNo,  String stallId,  String slotId, @LocalDateTimeConverter()  DateTime slotTime,  OrderStatus status,  String? note,  int totalCents,  String qrToken, @NullableLocalDateTimeConverter()  DateTime? readyAt,  int delayMinutes,  PaymentMethod paymentMethod,  PaymentStatus paymentStatus, @NullableLocalDateTimeConverter()  DateTime? createdAt, @JsonKey(name: 'order_items')  List<OrderItem> items, @JsonKey(readValue: _readStallName)  String? stallName,  String? customerName,  String? cancelReason)  $default,) {final _that = this;
switch (_that) {
case _Order():
return $default(_that.id,_that.orderNo,_that.stallId,_that.slotId,_that.slotTime,_that.status,_that.note,_that.totalCents,_that.qrToken,_that.readyAt,_that.delayMinutes,_that.paymentMethod,_that.paymentStatus,_that.createdAt,_that.items,_that.stallName,_that.customerName,_that.cancelReason);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String orderNo,  String stallId,  String slotId, @LocalDateTimeConverter()  DateTime slotTime,  OrderStatus status,  String? note,  int totalCents,  String qrToken, @NullableLocalDateTimeConverter()  DateTime? readyAt,  int delayMinutes,  PaymentMethod paymentMethod,  PaymentStatus paymentStatus, @NullableLocalDateTimeConverter()  DateTime? createdAt, @JsonKey(name: 'order_items')  List<OrderItem> items, @JsonKey(readValue: _readStallName)  String? stallName,  String? customerName,  String? cancelReason)?  $default,) {final _that = this;
switch (_that) {
case _Order() when $default != null:
return $default(_that.id,_that.orderNo,_that.stallId,_that.slotId,_that.slotTime,_that.status,_that.note,_that.totalCents,_that.qrToken,_that.readyAt,_that.delayMinutes,_that.paymentMethod,_that.paymentStatus,_that.createdAt,_that.items,_that.stallName,_that.customerName,_that.cancelReason);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Order extends Order {
  const _Order({required this.id, required this.orderNo, required this.stallId, required this.slotId, @LocalDateTimeConverter() required this.slotTime, this.status = OrderStatus.placed, this.note, required this.totalCents, required this.qrToken, @NullableLocalDateTimeConverter() this.readyAt, this.delayMinutes = 0, this.paymentMethod = PaymentMethod.payAtPickup, this.paymentStatus = PaymentStatus.unpaid, @NullableLocalDateTimeConverter() this.createdAt, @JsonKey(name: 'order_items')  List<OrderItem> items = const <OrderItem>[], @JsonKey(readValue: _readStallName) this.stallName, this.customerName, this.cancelReason}): _items = items,super._();
  factory _Order.fromJson(Map<String, dynamic> json) => _$OrderFromJson(json);

@override final  String id;
@override final  String orderNo;
@override final  String stallId;
@override final  String slotId;
@override@LocalDateTimeConverter() final  DateTime slotTime;
@override@JsonKey() final  OrderStatus status;
@override final  String? note;
@override final  int totalCents;
@override final  String qrToken;
@override@NullableLocalDateTimeConverter() final  DateTime? readyAt;
@override@JsonKey() final  int delayMinutes;
@override@JsonKey() final  PaymentMethod paymentMethod;
@override@JsonKey() final  PaymentStatus paymentStatus;
@override@NullableLocalDateTimeConverter() final  DateTime? createdAt;
 final  List<OrderItem> _items;
@override@JsonKey(name: 'order_items') List<OrderItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

@override@JsonKey(readValue: _readStallName) final  String? stallName;
/// The student's display name, copied onto the order for the staff board.
@override final  String? customerName;
@override final  String? cancelReason;

/// Create a copy of Order
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OrderCopyWith<_Order> get copyWith => __$OrderCopyWithImpl<_Order>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OrderToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Order&&(identical(other.id, id) || other.id == id)&&(identical(other.orderNo, orderNo) || other.orderNo == orderNo)&&(identical(other.stallId, stallId) || other.stallId == stallId)&&(identical(other.slotId, slotId) || other.slotId == slotId)&&(identical(other.slotTime, slotTime) || other.slotTime == slotTime)&&(identical(other.status, status) || other.status == status)&&(identical(other.note, note) || other.note == note)&&(identical(other.totalCents, totalCents) || other.totalCents == totalCents)&&(identical(other.qrToken, qrToken) || other.qrToken == qrToken)&&(identical(other.readyAt, readyAt) || other.readyAt == readyAt)&&(identical(other.delayMinutes, delayMinutes) || other.delayMinutes == delayMinutes)&&(identical(other.paymentMethod, paymentMethod) || other.paymentMethod == paymentMethod)&&(identical(other.paymentStatus, paymentStatus) || other.paymentStatus == paymentStatus)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.stallName, stallName) || other.stallName == stallName)&&(identical(other.customerName, customerName) || other.customerName == customerName)&&(identical(other.cancelReason, cancelReason) || other.cancelReason == cancelReason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,orderNo,stallId,slotId,slotTime,status,note,totalCents,qrToken,readyAt,delayMinutes,paymentMethod,paymentStatus,createdAt,const DeepCollectionEquality().hash(_items),stallName,customerName,cancelReason);
}

@override
String toString() {
    return 'Order(id: $id, orderNo: $orderNo, stallId: $stallId, slotId: $slotId, slotTime: $slotTime, status: $status, note: $note, totalCents: $totalCents, qrToken: $qrToken, readyAt: $readyAt, delayMinutes: $delayMinutes, paymentMethod: $paymentMethod, paymentStatus: $paymentStatus, createdAt: $createdAt, items: $items, stallName: $stallName, customerName: $customerName, cancelReason: $cancelReason)';
}


}

/// @nodoc
abstract mixin class _$OrderCopyWith<$Res> implements $OrderCopyWith<$Res> {
  factory _$OrderCopyWith(_Order value, $Res Function(_Order) _then) = __$OrderCopyWithImpl;
@override @useResult
$Res call({
 String id, String orderNo, String stallId, String slotId,@LocalDateTimeConverter() DateTime slotTime, OrderStatus status, String? note, int totalCents, String qrToken,@NullableLocalDateTimeConverter() DateTime? readyAt, int delayMinutes, PaymentMethod paymentMethod, PaymentStatus paymentStatus,@NullableLocalDateTimeConverter() DateTime? createdAt,@JsonKey(name: 'order_items') List<OrderItem> items,@JsonKey(readValue: _readStallName) String? stallName, String? customerName, String? cancelReason
});




}
/// @nodoc
class __$OrderCopyWithImpl<$Res>
    implements _$OrderCopyWith<$Res> {
  __$OrderCopyWithImpl(this._self, this._then);

  final _Order _self;
  final $Res Function(_Order) _then;

/// Create a copy of Order
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? orderNo = null,Object? stallId = null,Object? slotId = null,Object? slotTime = null,Object? status = null,Object? note = freezed,Object? totalCents = null,Object? qrToken = null,Object? readyAt = freezed,Object? delayMinutes = null,Object? paymentMethod = null,Object? paymentStatus = null,Object? createdAt = freezed,Object? items = null,Object? stallName = freezed,Object? customerName = freezed,Object? cancelReason = freezed,}) {
  return _then(_Order(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,orderNo: null == orderNo ? _self.orderNo : orderNo // ignore: cast_nullable_to_non_nullable
as String,stallId: null == stallId ? _self.stallId : stallId // ignore: cast_nullable_to_non_nullable
as String,slotId: null == slotId ? _self.slotId : slotId // ignore: cast_nullable_to_non_nullable
as String,slotTime: null == slotTime ? _self.slotTime : slotTime // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as OrderStatus,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,totalCents: null == totalCents ? _self.totalCents : totalCents // ignore: cast_nullable_to_non_nullable
as int,qrToken: null == qrToken ? _self.qrToken : qrToken // ignore: cast_nullable_to_non_nullable
as String,readyAt: freezed == readyAt ? _self.readyAt : readyAt // ignore: cast_nullable_to_non_nullable
as DateTime?,delayMinutes: null == delayMinutes ? _self.delayMinutes : delayMinutes // ignore: cast_nullable_to_non_nullable
as int,paymentMethod: null == paymentMethod ? _self.paymentMethod : paymentMethod // ignore: cast_nullable_to_non_nullable
as PaymentMethod,paymentStatus: null == paymentStatus ? _self.paymentStatus : paymentStatus // ignore: cast_nullable_to_non_nullable
as PaymentStatus,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<OrderItem>,stallName: freezed == stallName ? _self.stallName : stallName // ignore: cast_nullable_to_non_nullable
as String?,customerName: freezed == customerName ? _self.customerName : customerName // ignore: cast_nullable_to_non_nullable
as String?,cancelReason: freezed == cancelReason ? _self.cancelReason : cancelReason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$OrderItem {

 String get id; String? get menuItemId; String get name; int get unitPriceCents; int get quantity;
/// Create a copy of OrderItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OrderItemCopyWith<OrderItem> get copyWith => _$OrderItemCopyWithImpl<OrderItem>(this as OrderItem, _$identity);

  /// Serializes this OrderItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OrderItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OrderItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.menuItemId, _this.menuItemId) || other.menuItemId == _this.menuItemId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.unitPriceCents, _this.unitPriceCents) || other.unitPriceCents == _this.unitPriceCents)&&(identical(other.quantity, _this.quantity) || other.quantity == _this.quantity));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OrderItem;
  return Object.hash(runtimeType,_this.id,_this.menuItemId,_this.name,_this.unitPriceCents,_this.quantity);
}

@override
String toString() {
  final _this = this as OrderItem;
  return 'OrderItem(id: ${_this.id}, menuItemId: ${_this.menuItemId}, name: ${_this.name}, unitPriceCents: ${_this.unitPriceCents}, quantity: ${_this.quantity})';
}


}

/// @nodoc
abstract mixin class $OrderItemCopyWith<$Res>  {
  factory $OrderItemCopyWith(OrderItem value, $Res Function(OrderItem) _then) = _$OrderItemCopyWithImpl;
@useResult
$Res call({
 String id, String? menuItemId, String name, int unitPriceCents, int quantity
});




}
/// @nodoc
class _$OrderItemCopyWithImpl<$Res>
    implements $OrderItemCopyWith<$Res> {
  _$OrderItemCopyWithImpl(this._self, this._then);

  final OrderItem _self;
  final $Res Function(OrderItem) _then;

/// Create a copy of OrderItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? menuItemId = freezed,Object? name = null,Object? unitPriceCents = null,Object? quantity = null,}) {
  return _then(OrderItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,menuItemId: freezed == menuItemId ? _self.menuItemId : menuItemId // ignore: cast_nullable_to_non_nullable
as String?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,unitPriceCents: null == unitPriceCents ? _self.unitPriceCents : unitPriceCents // ignore: cast_nullable_to_non_nullable
as int,quantity: null == quantity ? _self.quantity : quantity // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [OrderItem].
extension OrderItemPatterns on OrderItem {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OrderItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OrderItem() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OrderItem value)  $default,){
final _that = this;
switch (_that) {
case _OrderItem():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OrderItem value)?  $default,){
final _that = this;
switch (_that) {
case _OrderItem() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String? menuItemId,  String name,  int unitPriceCents,  int quantity)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OrderItem() when $default != null:
return $default(_that.id,_that.menuItemId,_that.name,_that.unitPriceCents,_that.quantity);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String? menuItemId,  String name,  int unitPriceCents,  int quantity)  $default,) {final _that = this;
switch (_that) {
case _OrderItem():
return $default(_that.id,_that.menuItemId,_that.name,_that.unitPriceCents,_that.quantity);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String? menuItemId,  String name,  int unitPriceCents,  int quantity)?  $default,) {final _that = this;
switch (_that) {
case _OrderItem() when $default != null:
return $default(_that.id,_that.menuItemId,_that.name,_that.unitPriceCents,_that.quantity);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OrderItem extends OrderItem {
  const _OrderItem({required this.id, this.menuItemId, required this.name, required this.unitPriceCents, required this.quantity}): super._();
  factory _OrderItem.fromJson(Map<String, dynamic> json) => _$OrderItemFromJson(json);

@override final  String id;
@override final  String? menuItemId;
@override final  String name;
@override final  int unitPriceCents;
@override final  int quantity;

/// Create a copy of OrderItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OrderItemCopyWith<_OrderItem> get copyWith => __$OrderItemCopyWithImpl<_OrderItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OrderItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OrderItem&&(identical(other.id, id) || other.id == id)&&(identical(other.menuItemId, menuItemId) || other.menuItemId == menuItemId)&&(identical(other.name, name) || other.name == name)&&(identical(other.unitPriceCents, unitPriceCents) || other.unitPriceCents == unitPriceCents)&&(identical(other.quantity, quantity) || other.quantity == quantity));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,menuItemId,name,unitPriceCents,quantity);
}

@override
String toString() {
    return 'OrderItem(id: $id, menuItemId: $menuItemId, name: $name, unitPriceCents: $unitPriceCents, quantity: $quantity)';
}


}

/// @nodoc
abstract mixin class _$OrderItemCopyWith<$Res> implements $OrderItemCopyWith<$Res> {
  factory _$OrderItemCopyWith(_OrderItem value, $Res Function(_OrderItem) _then) = __$OrderItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String? menuItemId, String name, int unitPriceCents, int quantity
});




}
/// @nodoc
class __$OrderItemCopyWithImpl<$Res>
    implements _$OrderItemCopyWith<$Res> {
  __$OrderItemCopyWithImpl(this._self, this._then);

  final _OrderItem _self;
  final $Res Function(_OrderItem) _then;

/// Create a copy of OrderItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? menuItemId = freezed,Object? name = null,Object? unitPriceCents = null,Object? quantity = null,}) {
  return _then(_OrderItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,menuItemId: freezed == menuItemId ? _self.menuItemId : menuItemId // ignore: cast_nullable_to_non_nullable
as String?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,unitPriceCents: null == unitPriceCents ? _self.unitPriceCents : unitPriceCents // ignore: cast_nullable_to_non_nullable
as int,quantity: null == quantity ? _self.quantity : quantity // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
