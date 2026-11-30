import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/domain/order_status.dart';
import 'package:qgo/features/stalls/presentation/widgets/active_order_banner.dart';

Order _order(String id, OrderStatus status, int minute, {int delay = 0}) =>
    Order(
      id: id,
      orderNo: id,
      stallId: 's1',
      slotId: 'slot',
      slotTime: DateTime(2026, 12, 1, 12, minute),
      status: status,
      totalCents: 100,
      qrToken: 'qr',
      delayMinutes: delay,
    );

void main() {
  group('soonestActiveOrder', () {
    test('null without active orders', () {
      expect(soonestActiveOrder(const []), isNull);
      expect(
        soonestActiveOrder([
          _order('a', OrderStatus.collected, 10),
          _order('b', OrderStatus.cancelled, 20),
          _order('c', OrderStatus.noShow, 30),
        ]),
        isNull,
      );
    });

    test('picks the active order ready soonest and counts them', () {
      final result = soonestActiveOrder([
        _order('done', OrderStatus.collected, 0),
        _order('later', OrderStatus.placed, 50),
        _order('soon', OrderStatus.preparing, 40),
        _order('ready', OrderStatus.ready, 45),
      ]);
      expect(result?.soonest.id, 'soon');
      expect(result?.count, 3);
    });

    test('a delay pushes an order back', () {
      final result = soonestActiveOrder([
        _order('delayed', OrderStatus.preparing, 30, delay: 20),
        _order('onTime', OrderStatus.accepted, 40),
      ]);
      expect(result?.soonest.id, 'onTime');
    });
  });
}
