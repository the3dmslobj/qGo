import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/domain/order_status.dart';
import 'package:qgo/features/staff/domain/board.dart';
import 'package:qgo/features/staff/domain/staff_errors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

DateTime _at(int h, int m, [int s = 0]) => DateTime(2026, 12, 1, h, m, s);

Order _order(
  String no,
  OrderStatus status, {
  required DateTime slot,
  DateTime? created,
  int delay = 0,
}) => Order(
  id: no,
  orderNo: no,
  stallId: 's1',
  slotId: 'slot-$no',
  slotTime: slot,
  status: status,
  totalCents: 4500,
  qrToken: 'qr-$no',
  createdAt: created,
  delayMinutes: delay,
);

void main() {
  group('columns', () {
    test('each active status has a column', () {
      expect(BoardColumn.of(OrderStatus.placed), BoardColumn.newOrders);
      expect(BoardColumn.of(OrderStatus.accepted), BoardColumn.preparing);
      expect(BoardColumn.of(OrderStatus.preparing), BoardColumn.preparing);
      expect(BoardColumn.of(OrderStatus.ready), BoardColumn.ready);
    });

    test('finished orders leave the board', () {
      expect(BoardColumn.of(OrderStatus.collected), isNull);
      expect(BoardColumn.of(OrderStatus.cancelled), isNull);
      expect(BoardColumn.of(OrderStatus.noShow), isNull);
    });

    test('labels', () {
      expect(BoardColumn.values.map((c) => c.label), [
        'New',
        'Preparing',
        'Ready',
      ]);
    });
  });

  group('primaryAction', () {
    test('one tap moves one step', () {
      expect(primaryAction(OrderStatus.placed)!.label, 'Accept');
      expect(primaryAction(OrderStatus.accepted)!.label, 'Start preparing');
      expect(primaryAction(OrderStatus.preparing)!.label, 'Mark ready');
      expect(primaryAction(OrderStatus.ready)!.label, 'Hand over');
    });

    test('every action is an allowed transition', () {
      for (final status in OrderStatus.values) {
        final action = primaryAction(status);
        if (action != null) {
          expect(status.canTransitionTo(action.to), isTrue, reason: '$status');
        }
      }
    });

    test('finished orders have no action', () {
      expect(primaryAction(OrderStatus.collected), isNull);
      expect(primaryAction(OrderStatus.cancelled), isNull);
    });
  });

  group('groupBoard', () {
    test('groups by column, oldest slot first', () {
      final board = groupBoard([
        _order('A3', OrderStatus.placed, slot: _at(12, 30)),
        _order('A1', OrderStatus.placed, slot: _at(12, 10)),
        _order('A2', OrderStatus.preparing, slot: _at(12, 20)),
        _order('A4', OrderStatus.accepted, slot: _at(12, 0)),
        _order('A5', OrderStatus.ready, slot: _at(11, 50)),
        _order('A6', OrderStatus.collected, slot: _at(11, 40)),
        _order('A7', OrderStatus.cancelled, slot: _at(11, 40)),
      ]);

      String ids(BoardColumn c) => board[c]!.map((o) => o.orderNo).join(',');
      expect(ids(BoardColumn.newOrders), 'A1,A3');
      expect(ids(BoardColumn.preparing), 'A4,A2');
      expect(ids(BoardColumn.ready), 'A5');
    });

    test('same slot: the order placed first comes first', () {
      final board = groupBoard([
        _order('B', OrderStatus.placed, slot: _at(12, 0), created: _at(11, 5)),
        _order('A', OrderStatus.placed, slot: _at(12, 0), created: _at(11, 1)),
      ]);
      expect(board[BoardColumn.newOrders]!.map((o) => o.orderNo), ['A', 'B']);
    });

    test('a delay moves an order down by its new ready time', () {
      final board = groupBoard([
        _order('A', OrderStatus.placed, slot: _at(12, 0), delay: 15),
        _order('B', OrderStatus.placed, slot: _at(12, 10)),
      ]);
      expect(board[BoardColumn.newOrders]!.map((o) => o.orderNo), ['B', 'A']);
    });

    test('every column is present even when empty', () {
      final board = groupBoard([]);
      expect(board.keys, BoardColumn.values);
      expect(board.values.every((l) => l.isEmpty), isTrue);
    });
  });

  group('slotCountdown', () {
    test('minutes to go, rounded up', () {
      expect(slotCountdown(_at(12, 40), _at(12, 28)), 'in 12 min');
      expect(slotCountdown(_at(12, 40), _at(12, 28, 30)), 'in 12 min');
      expect(slotCountdown(_at(12, 40), _at(12, 39)), 'in 1 min');
    });

    test('within a minute either side is due now', () {
      expect(slotCountdown(_at(12, 40), _at(12, 39, 30)), 'due now');
      expect(slotCountdown(_at(12, 40), _at(12, 40, 40)), 'due now');
    });

    test('late by whole minutes', () {
      expect(slotCountdown(_at(12, 40), _at(12, 45, 10)), '5 min late');
      expect(isPastDue(_at(12, 40), _at(12, 41)), isTrue);
      expect(isPastDue(_at(12, 40), _at(12, 40, 59)), isFalse);
    });
  });

  group('newlyPlaced', () {
    final orders = [
      _order('A1', OrderStatus.placed, slot: _at(12, 0)),
      _order('A2', OrderStatus.placed, slot: _at(12, 10)),
      _order('A3', OrderStatus.preparing, slot: _at(12, 10)),
    ];

    test('nothing is new on the first load', () {
      expect(newlyPlaced(null, orders), isEmpty);
    });

    test('placed orders not seen before are new', () {
      expect(newlyPlaced({'A1', 'A3'}, orders), {'A2'});
    });

    test('status changes are not new orders', () {
      expect(newlyPlaced({'A1', 'A2'}, orders), isEmpty);
    });
  });

  group('staffErrorMessage', () {
    test('maps SQL codes to plain words', () {
      expect(
        staffErrorMessage(
          const PostgrestException(message: 'invalid_transition'),
        ),
        'This order was already updated. The board shows the latest.',
      );
      expect(
        staffErrorMessage(const PostgrestException(message: 'reason_required')),
        'Choose a reason before cancelling.',
      );
    });

    test('unknown errors fall back to the shared copy', () {
      expect(
        staffErrorMessage(const PostgrestException(message: 'boom')),
        contains('Something went wrong'),
      );
    });
  });
}
