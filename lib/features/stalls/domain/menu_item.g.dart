// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'menu_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_MenuItem _$MenuItemFromJson(Map<String, dynamic> json) => _MenuItem(
  id: json['id'] as String,
  stallId: json['stall_id'] as String,
  name: json['name'] as String,
  description: json['description'] as String?,
  priceCents: (json['price_cents'] as num).toInt(),
  category: json['category'] as String? ?? 'Mains',
  available: json['available'] as bool? ?? true,
  sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$MenuItemToJson(_MenuItem instance) => <String, dynamic>{
  'id': instance.id,
  'stall_id': instance.stallId,
  'name': instance.name,
  'description': instance.description,
  'price_cents': instance.priceCents,
  'category': instance.category,
  'available': instance.available,
  'sort_order': instance.sortOrder,
};
