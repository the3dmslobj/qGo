import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/features/slots/domain/slot.dart';
import 'package:qgo/features/slots/domain/slot_rules.dart';
import 'package:qgo/features/stalls/domain/stall.dart';

const _stall = Stall(
  id: 's1',
  name: 'Noodle Bar',
  openFrom: ClockTime(10, 30),
  openUntil: ClockTime(14, 30),
  prepMinutes: 10,
);

DateTime _at(int h, int m) => DateTime(2026, 12, 1, h, m);

Slot _slot(int h, int m, {int capacity = 8, int booked = 0, String? stall}) =>
    Slot(
      id: '${stall ?? 's1'}-$h:$m',
      stallId: stall ?? 's1',
      slotTime: _at(h, m),
      capacity: capacity,
      booked: booked,
    );

void main() {
  group('Slot', () {
    test('parses timestamptz into local time', () {
      final slot = Slot.fromJson({
        'id': 'x',
        'stall_id': 's1',
        'slot_time': '2026-12-01T05:40:00+00:00',
        'capacity': 8,
        'booked': 3,
      });
      expect(slot.slotTime.isUtc, isFalse);
      expect(slot.slotTime, DateTime.utc(2026, 12, 1, 5, 40).toLocal());
      expect(slot.left, 5);
    });

    test('left never goes negative', () {
      expect(_slot(12, 0, capacity: 2, booked: 3).left, 0);
      expect(_slot(12, 0, capacity: 2, booked: 2).isFull, isTrue);
    });
  });

  group('pickableSlots', () {
    test('hides slots sooner than prep time', () {
      final slots = [_slot(12, 30), _slot(12, 40), _slot(12, 50)];
      // 12:31 + 10 min prep = 12:41 → 12:50 onwards.
      expect(pickableSlots(slots, _stall, _at(12, 31)).map((s) => s.slotTime), [
        _at(12, 50),
      ]);
    });

    test('a slot exactly at the prep cut-off is kept', () {
      final slots = [_slot(12, 40)];
      expect(pickableSlots(slots, _stall, _at(12, 30)), hasLength(1));
    });

    test('keeps full slots so they can show as Full, sorted', () {
      final slots = [_slot(13, 0), _slot(12, 50, booked: 8)];
      final pickable = pickableSlots(slots, _stall, _at(12, 0));
      expect(pickable.map((s) => s.slotTime), [_at(12, 50), _at(13, 0)]);
    });

    test('ignores other stalls and other days', () {
      final tomorrow = Slot(
        id: 't',
        stallId: 's1',
        slotTime: DateTime(2026, 12, 2, 11, 0),
        capacity: 8,
      );
      final slots = [_slot(12, 0, stall: 'other'), tomorrow, _slot(12, 0)];
      expect(pickableSlots(slots, _stall, _at(11, 0)).map((s) => s.id), [
        's1-12:0',
      ]);
    });
  });

  group('earliest and selected slot', () {
    final pickable = [
      _slot(12, 50, booked: 8),
      _slot(13, 0, capacity: 4, booked: 1),
      _slot(13, 10),
    ];

    test('earliest open slot skips full ones', () {
      expect(earliestOpenSlot(pickable)!.slotTime, _at(13, 0));
      expect(earliestOpenSlot([_slot(12, 50, booked: 8)]), isNull);
    });

    test('keeps the student’s choice while it has room', () {
      expect(resolveSlot(pickable, 's1-13:10')!.slotTime, _at(13, 10));
    });

    test('falls back to the earliest when the choice fills up', () {
      expect(resolveSlot(pickable, 's1-12:50')!.slotTime, _at(13, 0));
      expect(resolveSlot(pickable, 'gone')!.slotTime, _at(13, 0));
      expect(resolveSlot(pickable, null)!.slotTime, _at(13, 0));
    });
  });

  group('openShareNextHour', () {
    test('share of free places in the next hour', () {
      final slots = [
        _slot(12, 0, capacity: 10, booked: 10), // inside, full
        _slot(12, 30, capacity: 10, booked: 0), // inside, empty
        _slot(13, 0, capacity: 10, booked: 0), // exactly an hour: outside
        _slot(11, 50, capacity: 10, booked: 0), // already started: outside
      ];
      expect(openShareNextHour(slots, 's1', _at(12, 0)), 0.5);
    });

    test('no slots in the window means no queue', () {
      expect(openShareNextHour([], 's1', _at(12, 0)), 1);
    });

    test('only counts the given stall', () {
      final slots = [
        _slot(12, 10, booked: 8, stall: 'other'),
        _slot(12, 10, booked: 2),
      ];
      expect(openShareNextHour(slots, 's1', _at(12, 0)), 0.75);
    });
  });
}
