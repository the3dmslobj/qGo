// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'stall.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Stall {

 String get id; String get name; String? get description;@ClockTimeConverter() ClockTime get openFrom;@ClockTimeConverter() ClockTime get openUntil; bool get paused; int get prepMinutes; int get slotCapacity; int get sortOrder;
/// Create a copy of Stall
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StallCopyWith<Stall> get copyWith => _$StallCopyWithImpl<Stall>(this as Stall, _$identity);

  /// Serializes this Stall to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Stall;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Stall&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.openFrom, _this.openFrom) || other.openFrom == _this.openFrom)&&(identical(other.openUntil, _this.openUntil) || other.openUntil == _this.openUntil)&&(identical(other.paused, _this.paused) || other.paused == _this.paused)&&(identical(other.prepMinutes, _this.prepMinutes) || other.prepMinutes == _this.prepMinutes)&&(identical(other.slotCapacity, _this.slotCapacity) || other.slotCapacity == _this.slotCapacity)&&(identical(other.sortOrder, _this.sortOrder) || other.sortOrder == _this.sortOrder));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Stall;
  return Object.hash(runtimeType,_this.id,_this.name,_this.description,_this.openFrom,_this.openUntil,_this.paused,_this.prepMinutes,_this.slotCapacity,_this.sortOrder);
}

@override
String toString() {
  final _this = this as Stall;
  return 'Stall(id: ${_this.id}, name: ${_this.name}, description: ${_this.description}, openFrom: ${_this.openFrom}, openUntil: ${_this.openUntil}, paused: ${_this.paused}, prepMinutes: ${_this.prepMinutes}, slotCapacity: ${_this.slotCapacity}, sortOrder: ${_this.sortOrder})';
}


}

/// @nodoc
abstract mixin class $StallCopyWith<$Res>  {
  factory $StallCopyWith(Stall value, $Res Function(Stall) _then) = _$StallCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? description,@ClockTimeConverter() ClockTime openFrom,@ClockTimeConverter() ClockTime openUntil, bool paused, int prepMinutes, int slotCapacity, int sortOrder
});




}
/// @nodoc
class _$StallCopyWithImpl<$Res>
    implements $StallCopyWith<$Res> {
  _$StallCopyWithImpl(this._self, this._then);

  final Stall _self;
  final $Res Function(Stall) _then;

/// Create a copy of Stall
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? description = freezed,Object? openFrom = null,Object? openUntil = null,Object? paused = null,Object? prepMinutes = null,Object? slotCapacity = null,Object? sortOrder = null,}) {
  return _then(Stall(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,openFrom: null == openFrom ? _self.openFrom : openFrom // ignore: cast_nullable_to_non_nullable
as ClockTime,openUntil: null == openUntil ? _self.openUntil : openUntil // ignore: cast_nullable_to_non_nullable
as ClockTime,paused: null == paused ? _self.paused : paused // ignore: cast_nullable_to_non_nullable
as bool,prepMinutes: null == prepMinutes ? _self.prepMinutes : prepMinutes // ignore: cast_nullable_to_non_nullable
as int,slotCapacity: null == slotCapacity ? _self.slotCapacity : slotCapacity // ignore: cast_nullable_to_non_nullable
as int,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [Stall].
extension StallPatterns on Stall {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Stall value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Stall() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Stall value)  $default,){
final _that = this;
switch (_that) {
case _Stall():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Stall value)?  $default,){
final _that = this;
switch (_that) {
case _Stall() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String? description, @ClockTimeConverter()  ClockTime openFrom, @ClockTimeConverter()  ClockTime openUntil,  bool paused,  int prepMinutes,  int slotCapacity,  int sortOrder)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Stall() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.openFrom,_that.openUntil,_that.paused,_that.prepMinutes,_that.slotCapacity,_that.sortOrder);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String? description, @ClockTimeConverter()  ClockTime openFrom, @ClockTimeConverter()  ClockTime openUntil,  bool paused,  int prepMinutes,  int slotCapacity,  int sortOrder)  $default,) {final _that = this;
switch (_that) {
case _Stall():
return $default(_that.id,_that.name,_that.description,_that.openFrom,_that.openUntil,_that.paused,_that.prepMinutes,_that.slotCapacity,_that.sortOrder);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String? description, @ClockTimeConverter()  ClockTime openFrom, @ClockTimeConverter()  ClockTime openUntil,  bool paused,  int prepMinutes,  int slotCapacity,  int sortOrder)?  $default,) {final _that = this;
switch (_that) {
case _Stall() when $default != null:
return $default(_that.id,_that.name,_that.description,_that.openFrom,_that.openUntil,_that.paused,_that.prepMinutes,_that.slotCapacity,_that.sortOrder);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Stall implements Stall {
  const _Stall({required this.id, required this.name, this.description, @ClockTimeConverter() required this.openFrom, @ClockTimeConverter() required this.openUntil, this.paused = false, this.prepMinutes = 10, this.slotCapacity = 8, this.sortOrder = 0});
  factory _Stall.fromJson(Map<String, dynamic> json) => _$StallFromJson(json);

@override final  String id;
@override final  String name;
@override final  String? description;
@override@ClockTimeConverter() final  ClockTime openFrom;
@override@ClockTimeConverter() final  ClockTime openUntil;
@override@JsonKey() final  bool paused;
@override@JsonKey() final  int prepMinutes;
@override@JsonKey() final  int slotCapacity;
@override@JsonKey() final  int sortOrder;

/// Create a copy of Stall
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StallCopyWith<_Stall> get copyWith => __$StallCopyWithImpl<_Stall>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StallToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Stall&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.openFrom, openFrom) || other.openFrom == openFrom)&&(identical(other.openUntil, openUntil) || other.openUntil == openUntil)&&(identical(other.paused, paused) || other.paused == paused)&&(identical(other.prepMinutes, prepMinutes) || other.prepMinutes == prepMinutes)&&(identical(other.slotCapacity, slotCapacity) || other.slotCapacity == slotCapacity)&&(identical(other.sortOrder, sortOrder) || other.sortOrder == sortOrder));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,description,openFrom,openUntil,paused,prepMinutes,slotCapacity,sortOrder);
}

@override
String toString() {
    return 'Stall(id: $id, name: $name, description: $description, openFrom: $openFrom, openUntil: $openUntil, paused: $paused, prepMinutes: $prepMinutes, slotCapacity: $slotCapacity, sortOrder: $sortOrder)';
}


}

/// @nodoc
abstract mixin class _$StallCopyWith<$Res> implements $StallCopyWith<$Res> {
  factory _$StallCopyWith(_Stall value, $Res Function(_Stall) _then) = __$StallCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? description,@ClockTimeConverter() ClockTime openFrom,@ClockTimeConverter() ClockTime openUntil, bool paused, int prepMinutes, int slotCapacity, int sortOrder
});




}
/// @nodoc
class __$StallCopyWithImpl<$Res>
    implements _$StallCopyWith<$Res> {
  __$StallCopyWithImpl(this._self, this._then);

  final _Stall _self;
  final $Res Function(_Stall) _then;

/// Create a copy of Stall
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? description = freezed,Object? openFrom = null,Object? openUntil = null,Object? paused = null,Object? prepMinutes = null,Object? slotCapacity = null,Object? sortOrder = null,}) {
  return _then(_Stall(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,openFrom: null == openFrom ? _self.openFrom : openFrom // ignore: cast_nullable_to_non_nullable
as ClockTime,openUntil: null == openUntil ? _self.openUntil : openUntil // ignore: cast_nullable_to_non_nullable
as ClockTime,paused: null == paused ? _self.paused : paused // ignore: cast_nullable_to_non_nullable
as bool,prepMinutes: null == prepMinutes ? _self.prepMinutes : prepMinutes // ignore: cast_nullable_to_non_nullable
as int,slotCapacity: null == slotCapacity ? _self.slotCapacity : slotCapacity // ignore: cast_nullable_to_non_nullable
as int,sortOrder: null == sortOrder ? _self.sortOrder : sortOrder // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
