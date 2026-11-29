// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stall.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Stall _$StallFromJson(Map<String, dynamic> json) => _Stall(
  id: json['id'] as String,
  name: json['name'] as String,
  description: json['description'] as String?,
  openFrom: const ClockTimeConverter().fromJson(json['open_from'] as String),
  openUntil: const ClockTimeConverter().fromJson(json['open_until'] as String),
  paused: json['paused'] as bool? ?? false,
  prepMinutes: (json['prep_minutes'] as num?)?.toInt() ?? 10,
  slotCapacity: (json['slot_capacity'] as num?)?.toInt() ?? 8,
  sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$StallToJson(_Stall instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'description': instance.description,
  'open_from': const ClockTimeConverter().toJson(instance.openFrom),
  'open_until': const ClockTimeConverter().toJson(instance.openUntil),
  'paused': instance.paused,
  'prep_minutes': instance.prepMinutes,
  'slot_capacity': instance.slotCapacity,
  'sort_order': instance.sortOrder,
};
