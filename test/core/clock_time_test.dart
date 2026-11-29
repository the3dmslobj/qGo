import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/core/utils/clock_time.dart';

void main() {
  group('ClockTime', () {
    test('parses Postgres time with and without seconds', () {
      expect(ClockTime.parse('10:30:00'), const ClockTime(10, 30));
      expect(ClockTime.parse('08:05'), const ClockTime(8, 5));
    });

    test('rejects malformed input', () {
      expect(() => ClockTime.parse('1030'), throwsFormatException);
    });

    test('formats as 24-hour HH:MM', () {
      expect(const ClockTime(8, 5).format(), '08:05');
      expect(const ClockTime(14, 30).format(), '14:30');
    });

    test('places itself on a given day', () {
      final day = DateTime(2026, 12, 1, 23, 59);
      expect(const ClockTime(10, 30).on(day), DateTime(2026, 12, 1, 10, 30));
    });

    test('orders by time of day', () {
      expect(const ClockTime(10, 0).compareTo(const ClockTime(9, 59)), 1);
      expect(const ClockTime(9, 0) == const ClockTime(9, 0), isTrue);
    });

    test('JSON converter round-trips', () {
      const c = ClockTimeConverter();
      expect(c.toJson(const ClockTime(9, 5)), '09:05:00');
      expect(
        c.fromJson(c.toJson(const ClockTime(9, 5))),
        const ClockTime(9, 5),
      );
    });
  });

  test('formatClock pads hours and minutes', () {
    expect(formatClock(DateTime(2026, 1, 1, 7, 3)), '07:03');
  });
}
