import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/features/cart/domain/cart.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/domain/order_status.dart';
import 'package:qgo/features/orders/domain/reorder.dart';
import 'package:qgo/features/orders/domain/tracker.dart';
import 'package:qgo/features/stalls/domain/menu_item.dart';

DateTime _at(int h, int m, [int s = 0]) => DateTime(2026, 12, 1, h, m, s);

Order _order({
  OrderStatus status = OrderStatus.placed,
  int delay = 0,
  List<OrderItem> items = const [],
}) => Order(
  id: 'o1',
  orderNo: 'A042',
  stallId: 'chicken',
  slotId: 'slot',
  slotTime: _at(12, 40),
  status: status,
  totalCents: 0,
  qrToken: 'qr',
  delayMinutes: delay,
  items: items,
);

const _rice = MenuItem(
  id: 'rice',
  stallId: 'chicken',
  name: 'Khao Man Gai',
  priceCents: 5000,
);
const _soup = MenuItem(
  id: 'soup',
  stallId: 'chicken',
  name: 'Soup',
  priceCents: 1500,
);

void main() {
  group('trackerProgress', () {
    test('received covers placed and accepted', () {
      expect(trackerProgress(OrderStatus.placed), 0);
      expect(trackerProgress(OrderStatus.accepted), 0);
    });

    test('preparing, ready and collected move along', () {
      expect(trackerProgress(OrderStatus.preparing), 1);
      expect(trackerProgress(OrderStatus.ready), 2);
      expect(trackerProgress(OrderStatus.collected), 3);
    });

    test('cancelled and no-show leave the stepper', () {
      expect(trackerProgress(OrderStatus.cancelled), isNull);
      expect(trackerProgress(OrderStatus.noShow), isNull);
    });

    test('step labels', () {
      expect(TrackerStep.values.map((s) => s.label), [
        'Received',
        'Preparing',
        'Ready',
      ]);
    });
  });

  group('studentCountdown', () {
    test('minutes left, rounded up', () {
      expect(studentCountdown(_order(), _at(12, 28)), 'Ready in 12 min');
      expect(studentCountdown(_order(), _at(12, 28, 30)), 'Ready in 12 min');
      expect(studentCountdown(_order(), _at(12, 39, 59)), 'Ready in 1 min');
    });

    test('past due reads as any minute now', () {
      expect(studentCountdown(_order(), _at(12, 40)), 'Any minute now');
      expect(studentCountdown(_order(), _at(13, 5)), 'Any minute now');
    });

    test('a delay pushes the countdown back', () {
      expect(
        studentCountdown(_order(delay: 10), _at(12, 40)),
        'Ready in 10 min',
      );
    });

    test('long waits use hours', () {
      expect(studentCountdown(_order(), _at(11, 40)), 'Ready in 1 h');
      expect(studentCountdown(_order(), _at(11, 25)), 'Ready in 1 h 15 min');
    });

    test('finished states say what happened', () {
      final now = _at(12, 0);
      expect(
        studentCountdown(_order(status: OrderStatus.ready), now),
        'Ready for pickup',
      );
      expect(
        studentCountdown(_order(status: OrderStatus.collected), now),
        startsWith('Collected'),
      );
      expect(
        studentCountdown(_order(status: OrderStatus.cancelled), now),
        'Cancelled',
      );
      expect(
        studentCountdown(_order(status: OrderStatus.noShow), now),
        'Not collected',
      );
    });
  });

  group('planReorder', () {
    final past = _order(
      items: const [
        OrderItem(
          id: '1',
          menuItemId: 'rice',
          name: 'Khao Man Gai',
          unitPriceCents: 4500,
          quantity: 2,
        ),
        OrderItem(
          id: '2',
          menuItemId: 'soup',
          name: 'Soup',
          unitPriceCents: 1500,
          quantity: 1,
        ),
        OrderItem(
          id: '3',
          menuItemId: 'gone',
          name: 'Seasonal Special',
          unitPriceCents: 9000,
          quantity: 1,
        ),
      ],
    );

    test('available items keep their quantity at today’s price', () {
      final plan = planReorder(past, const [_rice, _soup]);
      expect(plan.lines.map((l) => (l.item.id, l.quantity)), [
        ('rice', 2),
        ('soup', 1),
      ]);
      expect(plan.lines.first.item.priceCents, 5000);
    });

    test('removed and sold-out items are flagged', () {
      final plan = planReorder(past, [_rice, _soup.copyWith(available: false)]);
      expect(plan.unavailable, ['Soup', 'Seasonal Special']);
      expect(plan.isPartial, isTrue);
      expect(plan.isEmpty, isFalse);
    });

    test('nothing available means an empty plan', () {
      final plan = planReorder(past, const []);
      expect(plan.isEmpty, isTrue);
      expect(plan.unavailable, hasLength(3));
    });

    test('items whose menu row was deleted are flagged', () {
      final orphan = _order(
        items: const [
          OrderItem(id: 'x', name: 'Old dish', unitPriceCents: 1, quantity: 1),
        ],
      );
      expect(planReorder(orphan, const [_rice]).unavailable, ['Old dish']);
    });
  });

  group('Cart.fromLines', () {
    test('builds a cart for the stall, capping quantities', () {
      final cart = Cart.fromLines(
        const [
          CartLine(item: _rice, quantity: 25),
          CartLine(item: _soup, quantity: 1),
        ],
        stallId: 'chicken',
        stallName: 'Khao Man Gai Corner',
      );
      expect(cart.stallName, 'Khao Man Gai Corner');
      expect(cart.quantityOf('rice'), kMaxQuantity);
      expect(cart.itemCount, kMaxQuantity + 1);
    });

    test('drops sold-out lines and lines from other stalls', () {
      final cart = Cart.fromLines(
        [
          CartLine(item: _rice.copyWith(available: false), quantity: 1),
          CartLine(item: _soup.copyWith(stallId: 'other'), quantity: 1),
        ],
        stallId: 'chicken',
        stallName: 'Khao Man Gai Corner',
      );
      expect(cart, const Cart());
    });
  });
}
