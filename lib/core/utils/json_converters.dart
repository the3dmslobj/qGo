import 'package:json_annotation/json_annotation.dart';

/// Postgres `timestamptz` → a [DateTime] in the device's local time, so
/// `formatClock` shows canteen time (devices in Thailand are on ICT).
class LocalDateTimeConverter implements JsonConverter<DateTime, String> {
  const LocalDateTimeConverter();

  @override
  DateTime fromJson(String json) => DateTime.parse(json).toLocal();

  @override
  String toJson(DateTime object) => object.toUtc().toIso8601String();
}

/// Nullable variant of [LocalDateTimeConverter].
class NullableLocalDateTimeConverter
    implements JsonConverter<DateTime?, String?> {
  const NullableLocalDateTimeConverter();

  @override
  DateTime? fromJson(String? json) =>
      json == null ? null : DateTime.parse(json).toLocal();

  @override
  String? toJson(DateTime? object) => object?.toUtc().toIso8601String();
}
