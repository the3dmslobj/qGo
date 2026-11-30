import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../stalls/domain/menu_item.dart';
import '../../stalls/presentation/stall_providers.dart';
import '../domain/cart.dart';

part 'cart_providers.g.dart';

/// The student's cart. Kept in memory for the session and cleared when a
/// different user signs in, so carts never leak between accounts.
@Riverpod(keepAlive: true)
class CartController extends _$CartController {
  @override
  Cart build() {
    ref.watch(currentUserIdProvider);
    return const Cart();
  }

  void add(MenuItem item, {required String stallName}) =>
      state = state.add(item, stallName: stallName);

  void startNewWith(MenuItem item, {required String stallName}) =>
      state = state.startNewWith(item, stallName: stallName);

  /// Replaces the cart with [lines], e.g. for "Reorder".
  void replaceWith(
    List<CartLine> lines, {
    required String stallId,
    required String stallName,
  }) => state = Cart.fromLines(lines, stallId: stallId, stallName: stallName);

  void increment(String itemId) => state = state.increment(itemId);

  void decrement(String itemId) => state = state.decrement(itemId);

  void remove(String itemId) => state = state.remove(itemId);

  void setNote(String note) => state = state.withNote(note);

  void selectSlot(String? slotId) => state = state.withSlot(slotId);

  /// Puts back an earlier cart, e.g. for "Undo" after removing a line.
  void restore(Cart previous) => state = previous;

  void clear() => state = const Cart();
}

/// The cart with every line refreshed from its stall's live menu, so an item
/// that sells out while it's in the cart is flagged straight away.
@riverpod
Cart liveCart(Ref ref) {
  final cart = ref.watch(cartControllerProvider);
  final stallId = cart.stallId;
  if (stallId == null) return cart;
  final menu = ref.watch(stallMenuProvider(stallId)).value;
  return menu == null ? cart : cart.syncedWith(menu);
}
