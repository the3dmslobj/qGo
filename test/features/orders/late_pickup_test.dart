import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/core/errors/app_exception.dart';
import 'package:qgo/features/orders/domain/late_pickup.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/domain/order_errors.dart';
import 'package:qgo/features/orders/domain/order_status.dart';
import 'package:qgo/features/staff/domain/staff_errors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

DateTime _at(int h, int m, [int s = 0]) => DateTime(2026, 12, 1, h, m, s);

Order _order(OrderStatus status, {DateTime? readyAt}) => Order(
  id: 'o1',
  orderNo: 'A042',
  stallId: 's1',
  slotId: 'slot',
  slotTime: _at(12, 0),
  status: status,
  totalCents: 0,
  qrToken: 'qr',
  readyAt: readyAt,
);

void main() {
  group('late pickup', () {
    final ready = _order(OrderStatus.ready, readyAt: _at(12, 0));

    test('late from exactly 15 minutes after ready', () {
      expect(isLatePickup(ready, _at(12, 14, 59)), isFalse);
      expect(isLatePickup(ready, _at(12, 15)), isTrue);
      expect(isLatePickup(ready, _at(13, 0)), isTrue);
    });

    test('only ready orders can be late', () {
      for (final s in [
        OrderStatus.preparing,
        OrderStatus.collected,
        OrderStatus.noShow,
        OrderStatus.cancelled,
      ]) {
        expect(
          isLatePickup(_order(s, readyAt: _at(11, 0)), _at(13, 0)),
          isFalse,
        );
      }
    });

    test('a ready order without ready_at is never late', () {
      expect(isLatePickup(_order(OrderStatus.ready), _at(23, 0)), isFalse);
    });

    test('no-show follows the same rule', () {
      expect(canMarkNoShow(ready, _at(12, 10)), isFalse);
      expect(canMarkNoShow(ready, _at(12, 20)), isTrue);
    });

    test('minutes waiting', () {
      expect(minutesWaiting(ready, _at(12, 17, 30)), 17);
      expect(minutesWaiting(ready, _at(11, 59)), 0);
      expect(minutesWaiting(_order(OrderStatus.ready), _at(12, 30)), 0);
    });
  });

  group('handoverErrorMessage', () {
    String msg(String code, {String? no}) =>
        handoverErrorMessage(PostgrestException(message: code, details: no));

    test('names the order when the server sends its number', () {
      expect(msg('not_ready', no: 'A042'), '#A042 isn’t ready yet.');
      expect(
        msg('already_collected', no: 'A042'),
        '#A042 was already collected.',
      );
      expect(msg('order_cancelled', no: 'A042'), '#A042 was cancelled.');
      expect(
        msg('order_no_show', no: 'A042'),
        '#A042 was marked as not collected.',
      );
    });

    test('codes without a number', () {
      expect(msg('other_stall'), 'This order is for another stall.');
      expect(msg('order_not_found'), 'No order matches this code.');
      expect(msg('not_ready'), 'This order isn’t ready yet.');
    });

    test('falls back to the staff copy', () {
      expect(msg('not_late_yet'), contains('15 minutes'));
    });
  });

  test('cancel errors explain what to do', () {
    expect(
      cancelOrderErrorMessage(
        const PostgrestException(message: 'cannot_cancel'),
      ),
      contains('ask at the counter'),
    );
  });

  test('an expired session reads as such', () {
    expect(
      friendlyError(
        const PostgrestException(message: 'JWT expired', code: 'PGRST303'),
      ),
      kSessionExpiredMessage,
    );
    expect(
      friendlyError(const PostgrestException(message: 'not_authenticated')),
      kSessionExpiredMessage,
    );
  });
}
