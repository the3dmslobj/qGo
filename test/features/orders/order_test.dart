import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/core/errors/app_exception.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/domain/order_errors.dart';
import 'package:qgo/features/orders/domain/order_status.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('OrderStatus transitions', () {
    const s = OrderStatus.values;

    test('the happy path moves one step at a time', () {
      expect(OrderStatus.placed.canTransitionTo(OrderStatus.accepted), isTrue);
      expect(
        OrderStatus.accepted.canTransitionTo(OrderStatus.preparing),
        isTrue,
      );
      expect(OrderStatus.preparing.canTransitionTo(OrderStatus.ready), isTrue);
      expect(OrderStatus.ready.canTransitionTo(OrderStatus.collected), isTrue);
    });

    test('steps cannot be skipped or reversed', () {
      expect(OrderStatus.placed.canTransitionTo(OrderStatus.ready), isFalse);
      expect(
        OrderStatus.placed.canTransitionTo(OrderStatus.collected),
        isFalse,
      );
      expect(OrderStatus.ready.canTransitionTo(OrderStatus.preparing), isFalse);
    });

    test('cancel only before ready, no-show only after', () {
      for (final from in [
        OrderStatus.placed,
        OrderStatus.accepted,
        OrderStatus.preparing,
      ]) {
        expect(from.canTransitionTo(OrderStatus.cancelled), isTrue);
        expect(from.canTransitionTo(OrderStatus.noShow), isFalse);
      }
      expect(OrderStatus.ready.canTransitionTo(OrderStatus.cancelled), isFalse);
      expect(OrderStatus.ready.canTransitionTo(OrderStatus.noShow), isTrue);
    });

    test('final statuses go nowhere', () {
      for (final from in [
        OrderStatus.collected,
        OrderStatus.cancelled,
        OrderStatus.noShow,
      ]) {
        expect(from.isFinal, isTrue);
        expect(s.where(from.canTransitionTo), isEmpty);
      }
      expect(OrderStatus.ready.isActive, isTrue);
    });

    test('students can cancel only while placed', () {
      expect(s.where((x) => x.studentCanCancel), [OrderStatus.placed]);
    });
  });

  group('Order JSON', () {
    final row = {
      'id': 'o1',
      'order_no': 'A042',
      'order_day': '2026-12-01',
      'user_id': 'u1',
      'stall_id': 's1',
      'slot_id': 'slot1',
      'slot_time': '2026-12-01T05:40:00+00:00',
      'status': 'no_show',
      'note': 'no chilli',
      'total_cents': 10500,
      'qr_token': 'abc',
      'ready_at': null,
      'delay_minutes': 5,
      'payment_method': 'pay_at_pickup',
      'payment_status': 'unpaid',
      'request_id': null,
      'cancel_reason': null,
      'created_at': '2026-12-01T05:20:00+00:00',
      'updated_at': '2026-12-01T05:20:00+00:00',
    };

    test('parses a place_order result', () {
      final order = Order.fromJson(row);
      expect(order.displayNumber, '#A042');
      expect(order.status, OrderStatus.noShow);
      expect(order.paymentMethod, PaymentMethod.payAtPickup);
      expect(order.paymentMethod.label, 'Pay at pickup');
      expect(order.items, isEmpty);
      expect(order.slotTime, DateTime.utc(2026, 12, 1, 5, 40).toLocal());
      expect(order.readyBy, DateTime.utc(2026, 12, 1, 5, 45).toLocal());
    });

    test('parses joined items and stall name', () {
      final order = Order.fromJson({
        ...row,
        'stalls': {'name': 'Noodle Bar'},
        'order_items': [
          {
            'id': 'i1',
            'order_id': 'o1',
            'menu_item_id': 'm1',
            'name': 'Boat Noodles',
            'unit_price_cents': 4000,
            'quantity': 2,
          },
        ],
      });
      expect(order.stallName, 'Noodle Bar');
      expect(order.items.single.totalCents, 8000);
    });
  });

  group('placeOrderErrorMessage', () {
    String msg(String code, {Object? details}) => placeOrderErrorMessage(
      PostgrestException(message: code, code: 'P0001', details: details),
      stallName: 'Noodle Bar',
    );

    test('uses the copy from the spec', () {
      expect(msg('slot_full'), 'That slot just filled up. Pick another time.');
      expect(msg('stall_paused'), 'Noodle Bar has paused orders.');
      expect(
        msg('item_sold_out', details: 'Khao Man Gai'),
        'Khao Man Gai sold out while you were ordering.',
      );
    });

    test('sold out without a name still reads well', () {
      expect(msg('item_sold_out'), 'An item sold out while you were ordering.');
    });

    test('slot problems are recognised so the picker can reset', () {
      expect(
        isSlotProblem(const PostgrestException(message: 'slot_full')),
        isTrue,
      );
      expect(
        isSlotProblem(const PostgrestException(message: 'slot_too_soon')),
        isTrue,
      );
      expect(
        isSlotProblem(const PostgrestException(message: 'stall_paused')),
        isFalse,
      );
      expect(isSlotProblem(Exception()), isFalse);
    });

    test('anything else falls back to the shared friendly errors', () {
      expect(
        placeOrderErrorMessage(
          const SocketException('x'),
          stallName: 'Noodle Bar',
        ),
        kOfflineMessage,
      );
      expect(msg('something_new'), contains('Something went wrong'));
    });
  });
}
