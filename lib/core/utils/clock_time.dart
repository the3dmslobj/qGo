import 'package:json_annotation/json_annotation.dart';

/// A wall-clock time of day (no date, no timezone), like a Postgres `time`.
///
/// Kept free of Flutter so domain logic stays unit-testable.
final class ClockTime implements Comparable<ClockTime> {
  const ClockTime(this.hour, this.minute)
    : assert(hour >= 0 && hour < 24),
      assert(minute >= 0 && minute < 60);

  /// Parses `HH:MM` or `HH:MM:SS` (seconds are ignored).
  factory ClockTime.parse(String value) {
    final parts = value.split(':');
    if (parts.length < 2) {
      throw FormatException('Expected HH:MM, got "$value"');
    }
    return ClockTime(int.parse(parts[0]), int.parse(parts[1]));
  }

  final int hour;
  final int minute;

  int get minutesOfDay => hour * 60 + minute;

  /// This time on the calendar day of [day], in [day]'s timezone.
  DateTime on(DateTime day) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  /// 24-hour `HH:MM`, as used on Thai menus and receipts.
  String format() => formatHm(hour, minute);

  @override
  int compareTo(ClockTime other) => minutesOfDay - other.minutesOfDay;

  @override
  bool operator ==(Object other) =>
      other is ClockTime && other.minutesOfDay == minutesOfDay;

  @override
  int get hashCode => minutesOfDay.hashCode;

  @override
  String toString() => format();
}

String formatHm(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

/// `12:40` for a [DateTime].
String formatClock(DateTime t) => formatHm(t.hour, t.minute);

/// JSON converter for Postgres `time` columns (`"10:30:00"`).
class ClockTimeConverter implements JsonConverter<ClockTime, String> {
  const ClockTimeConverter();

  @override
  ClockTime fromJson(String json) => ClockTime.parse(json);

  @override
  String toJson(ClockTime object) => '${object.format()}:00';
}
