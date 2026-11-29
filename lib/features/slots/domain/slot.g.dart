// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'slot.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Slot _$SlotFromJson(Map<String, dynamic> json) => _Slot(
  id: json['id'] as String,
  stallId: json['stall_id'] as String,
  slotTime: const LocalDateTimeConverter().fromJson(
    json['slot_time'] as String,
  ),
  capacity: (json['capacity'] as num).toInt(),
  booked: (json['booked'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$SlotToJson(_Slot instance) => <String, dynamic>{
  'id': instance.id,
  'stall_id': instance.stallId,
  'slot_time': const LocalDateTimeConverter().toJson(instance.slotTime),
  'capacity': instance.capacity,
  'booked': instance.booked,
};
