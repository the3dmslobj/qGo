import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qgo/features/auth/presentation/auth_providers.dart';
import 'package:qgo/features/cart/domain/cart.dart';
import 'package:qgo/features/cart/presentation/cart_providers.dart';
import 'package:qgo/features/orders/data/order_repository.dart';
import 'package:qgo/features/orders/domain/order.dart';
import 'package:qgo/features/orders/presentation/order_providers.dart';
import 'package:qgo/features/slots/domain/slot.dart';
import 'package:qgo/features/stalls/domain/menu_item.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockRepo extends Mock implements OrderRepository {}

const _rice = MenuItem(
  id: 'rice',
  stallId: 'chicken',
  name: 'Khao Man Gai',
  priceCents: 4500,
);
final _slot = Slot(
  id: 'slot-1',
  stallId: 'chicken',
  slotTime: DateTime(2026, 12, 1, 12, 40),
  capacity: 8,
);
final _order = Order(
  id: 'o1',
  orderNo: 'A042',
  stallId: 'chicken',
  slotId: 'slot-1',
  slotTime: DateTime(2026, 12, 1, 12, 40),
  totalCents: 4500,
  qrToken: 'qr',
);

void main() {
  late _MockRepo repo;
  late ProviderContainer container;
  late List<String> requestIds;

  setUp(() {
    repo = _MockRepo();
    requestIds = [];
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        currentUserIdProvider.overrideWithValue('student-1'),
        orderRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    container.listen(placeOrderControllerProvider, (_, _) {});
    container
        .read(cartControllerProvider.notifier)
        .add(_rice, stallName: 'Khao Man Gai Corner');
  });

  void answer(Future<Order> Function() result) {
    when(
      () => repo.placeOrder(
        stallId: any(named: 'stallId'),
        slotId: any(named: 'slotId'),
        lines: any(named: 'lines'),
        note: any(named: 'note'),
        requestId: any(named: 'requestId'),
      ),
    ).thenAnswer((inv) {
      requestIds.add(inv.namedArguments[#requestId] as String);
      return result();
    });
  }

  Future<Order?> submit() => container
      .read(placeOrderControllerProvider.notifier)
      .submit(cart: container.read(cartControllerProvider), slot: _slot);

  test('success returns the order and clears the cart', () async {
    answer(() async => _order);

    final order = await submit();

    expect(order, _order);
    expect(container.read(cartControllerProvider), const Cart());
    expect(container.read(placeOrderControllerProvider).value, _order);
  });

  test('a retry after a failure reuses the same request id', () async {
    answer(() async => throw const PostgrestException(message: 'slot_full'));
    expect(await submit(), isNull);
    expect(container.read(placeOrderControllerProvider).hasError, isTrue);
    // The cart is kept so the student can pick another time.
    expect(container.read(cartControllerProvider).itemCount, 1);

    answer(() async => _order);
    await submit();

    expect(requestIds, hasLength(2));
    expect(requestIds[0], requestIds[1]);
  });

  test('a double tap while placing sends only one request', () async {
    answer(
      () => Future.delayed(const Duration(milliseconds: 10), () => _order),
    );

    final first = submit();
    final second = submit();
    await Future.wait([first, second]);

    expect(requestIds, hasLength(1));
  });

  test('the next checkout gets a fresh request id', () async {
    answer(() async => _order);
    await submit();
    container
        .read(cartControllerProvider.notifier)
        .add(_rice, stallName: 'Khao Man Gai Corner');
    await submit();

    expect(requestIds, hasLength(2));
    expect(requestIds[0], isNot(requestIds[1]));
  });

  test('dismissError clears a shown error', () async {
    answer(() async => throw const PostgrestException(message: 'slot_full'));
    await submit();
    container.read(placeOrderControllerProvider.notifier).dismissError();
    expect(container.read(placeOrderControllerProvider).hasError, isFalse);
  });
}
