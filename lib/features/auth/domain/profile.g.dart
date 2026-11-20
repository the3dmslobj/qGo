// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Profile _$ProfileFromJson(Map<String, dynamic> json) => _Profile(
  id: json['id'] as String,
  role:
      $enumDecodeNullable(_$UserRoleEnumMap, json['role']) ?? UserRole.student,
  displayName: json['display_name'] as String?,
  stallId: json['stall_id'] as String?,
  fcmToken: json['fcm_token'] as String?,
);

Map<String, dynamic> _$ProfileToJson(_Profile instance) => <String, dynamic>{
  'id': instance.id,
  'role': _$UserRoleEnumMap[instance.role]!,
  'display_name': instance.displayName,
  'stall_id': instance.stallId,
  'fcm_token': instance.fcmToken,
};

const _$UserRoleEnumMap = {
  UserRole.student: 'student',
  UserRole.staff: 'staff',
};
