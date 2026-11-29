import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/features/stalls/domain/stall.dart';
import 'package:qgo/features/stalls/domain/stall_availability.dart';

const _stall = Stall(
  id: 's1',
  name: 'Noodle Bar',
  openFrom: ClockTime(10, 30),
  openUntil: ClockTime(14, 30),
  prepMinutes: 10,
);

DateTime _at(int h, int m, [int s = 0]) => DateTime(2026, 12, 1, h, m, s);

void main() {
  group('LoadLevel thresholds', () {
    test('more than half open is quiet', () {
      expect(LoadLevel.fromOpenShare(1), LoadLevel.quiet);
      expect(LoadLevel.fromOpenShare(0.51), LoadLevel.quiet);
    });

    test('exactly half is busy', () {
      expect(LoadLevel.fromOpenShare(0.5), LoadLevel.busy);
    });

    test('20% is still busy', () {
      expect(LoadLevel.fromOpenShare(0.2), LoadLevel.busy);
    });

    test('under 20% is very busy', () {
      expect(LoadLevel.fromOpenShare(0.19), LoadLevel.veryBusy);
      expect(LoadLevel.fromOpenShare(0), LoadLevel.veryBusy);
    });

    test('labels', () {
      expect(LoadLevel.values.map((l) => l.label), [
        'Quiet',
        'Busy',
        'Very busy',
      ]);
    });
  });

  group('earliestPickup', () {
    test('rounds up to the next slot after prep time', () {
      // 12:31 + 10 min prep = 12:41 → 12:50 slot.
      expect(earliestPickup(_stall, _at(12, 31)), _at(12, 50));
    });

    test('exact slot boundary is kept', () {
      // 12:30 + 10 = 12:40, which is a slot start.
      expect(earliestPickup(_stall, _at(12, 30)), _at(12, 40));
    });

    test('leftover seconds push to the next slot', () {
      expect(earliestPickup(_stall, _at(12, 30, 20)), _at(12, 50));
    });

    test('before opening, the first slot is open_from', () {
      expect(earliestPickup(_stall, _at(9, 0)), _at(10, 30));
    });

    test('slot grid follows open_from, not the clock', () {
      const odd = Stall(
        id: 's2',
        name: 'Odd hours',
        openFrom: ClockTime(10, 5),
        openUntil: ClockTime(14, 0),
        prepMinutes: 0,
      );
      expect(earliestPickup(odd, _at(11, 1)), _at(11, 5));
    });

    test('null when past the last slot', () {
      // Last slot is 14:20; 14:15 + 10 = 14:25 → 14:30 is too late.
      expect(earliestPickup(_stall, _at(14, 15)), isNull);
    });
  });

  group('availabilityOf', () {
    test('open during hours with the earliest pickup', () {
      final a = availabilityOf(_stall, _at(12, 31));
      expect(a, isA<StallOpen>());
      a as StallOpen;
      expect(a.earliestPickup, _at(12, 50));
      expect(a.load, LoadLevel.quiet);
      expect(a.canOrder, isTrue);
    });

    test('badge follows the open share', () {
      final a = availabilityOf(_stall, _at(12, 0), openShare: 0.1);
      expect((a as StallOpen).load, LoadLevel.veryBusy);
    });

    test('paused stall cannot take orders', () {
      final a = availabilityOf(_stall.copyWith(paused: true), _at(12, 0));
      expect(a, isA<StallPaused>());
      expect(a.canOrder, isFalse);
    });

    test('before opening shows today’s opening time', () {
      final a = availabilityOf(_stall, _at(9, 0));
      expect(a, isA<StallClosed>());
      a as StallClosed;
      expect(a.opensAt, _at(10, 30));
      expect(a.opensToday(_at(9, 0)), isTrue);
    });

    test('closed hours win over paused', () {
      final a = availabilityOf(_stall.copyWith(paused: true), _at(9, 0));
      expect(a, isA<StallClosed>());
    });

    test('after closing opens tomorrow', () {
      final a = availabilityOf(_stall, _at(15, 0));
      a as StallClosed;
      expect(a.opensAt, DateTime(2026, 12, 2, 10, 30));
      expect(a.opensToday(_at(15, 0)), isFalse);
    });

    test('no slot left before closing counts as closed', () {
      final a = availabilityOf(_stall, _at(14, 15));
      expect(a, isA<StallClosed>());
      expect(a.canOrder, isFalse);
    });
  });
}
