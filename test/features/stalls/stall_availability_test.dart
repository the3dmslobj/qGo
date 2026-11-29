import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/features/slots/domain/slot.dart';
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

  group('availabilityOf with slots', () {
    Slot slot(int h, int m, {int capacity = 8, int booked = 0}) => Slot(
      id: '$h:$m',
      stallId: 's1',
      slotTime: _at(h, m),
      capacity: capacity,
      booked: booked,
    );

    test('earliest pickup is the first slot with room', () {
      final a = availabilityOf(
        _stall,
        _at(12, 0),
        slots: [slot(12, 10, booked: 8), slot(12, 20, booked: 3)],
      );
      expect((a as StallOpen).earliestPickup, _at(12, 20));
    });

    test('badge comes from how full the next hour is', () {
      final busy = availabilityOf(
        _stall,
        _at(12, 0),
        slots: [
          for (var m = 10; m <= 50; m += 10) slot(12, m, booked: 7),
          slot(11, 50), // started already: not in the window
        ],
      );
      // 5 slots x 8 places, 5 left → 12.5% open.
      expect((busy as StallOpen).load, LoadLevel.veryBusy);

      final quiet = availabilityOf(
        _stall,
        _at(12, 0),
        slots: [slot(12, 10), slot(12, 20, booked: 2)],
      );
      expect((quiet as StallOpen).load, LoadLevel.quiet);
    });

    test('every slot full means full today', () {
      final a = availabilityOf(
        _stall,
        _at(14, 0),
        slots: [slot(14, 10, booked: 8), slot(14, 20, booked: 8)],
      );
      expect(a, isA<StallFull>());
      expect(a.canOrder, isFalse);
    });

    test('paused wins over full', () {
      final a = availabilityOf(
        _stall.copyWith(paused: true),
        _at(14, 0),
        slots: [slot(14, 10, booked: 8)],
      );
      expect(a, isA<StallPaused>());
    });

    test('no slot left after prep time counts as closed', () {
      final a = availabilityOf(_stall, _at(14, 15), slots: [slot(14, 20)]);
      expect(a, isA<StallClosed>());
    });

    test('other stalls’ slots fall back to the settings grid', () {
      final other = slot(12, 10).copyWith(stallId: 'other', booked: 8);
      final a = availabilityOf(_stall, _at(12, 31), slots: [other]);
      expect((a as StallOpen).earliestPickup, _at(12, 50));
    });
  });
}
