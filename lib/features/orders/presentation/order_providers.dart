import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/utils/uuid.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../cart/domain/cart.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../slots/domain/slot.dart';
import '../data/order_repository.dart';
import '../domain/order.dart';

part 'order_providers.g.dart';

/// An order with its items and stall name, fetched once. Items never change;
/// use [liveOrderProvider] for status and timing.
@riverpod
Future<Order> order(Ref ref, String orderId) =>
    ref.watch(orderRepositoryProvider).fetch(orderId);

/// The order row, live. Null if it isn't visible to this user.
@riverpod
Stream<Order?> liveOrder(Ref ref, String orderId) =>
    ref.watch(orderRepositoryProvider).watch(orderId);

/// The signed-in student's recent orders, newest first, live.
@riverpod
Stream<List<Order>> myOrders(Ref ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(orderRepositoryProvider).watchMine(uid);
}

/// Places the cart as an order. State is the placed order, `null` before.
///
/// One request id is kept per checkout and reused on retries, so a double
/// tap or a retry after a dropped connection never creates a second order.
@riverpod
class PlaceOrderController extends _$PlaceOrderController {
  String? _requestId;

  @override
  FutureOr<Order?> build() => null;

  /// Returns the order, or `null` if it failed (the error is in [state]).
  Future<Order?> submit({required Cart cart, required Slot slot}) async {
    if (state.isLoading) return null;
    final stallId = cart.stallId;
    if (stallId == null || !cart.canCheckout) return null;

    final requestId = _requestId ??= uuidV4();
    state = const AsyncLoading<Order?>();
    final result = await AsyncValue.guard(
      () => ref
          .read(orderRepositoryProvider)
          .placeOrder(
            stallId: stallId,
            slotId: slot.id,
            lines: cart.lines,
            note: cart.note,
            requestId: requestId,
          ),
    );
    if (!ref.mounted) return result.value;
    state = result;

    final order = result.value;
    if (order != null) {
      _requestId = null;
      ref.read(cartControllerProvider.notifier).clear();
    }
    return order;
  }

  /// Clears a shown error, e.g. after the student picks another slot.
  void dismissError() {
    if (state.hasError) state = const AsyncData<Order?>(null);
  }
}
