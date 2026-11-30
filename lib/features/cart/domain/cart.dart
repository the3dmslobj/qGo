import 'package:freezed_annotation/freezed_annotation.dart';

import '../../stalls/domain/menu_item.dart';

part 'cart.freezed.dart';

/// Most of one item a single order can hold.
const kMaxQuantity = 20;

/// Longest note a student can leave for the stall ("no chilli").
const kMaxNoteLength = 120;

@freezed
abstract class CartLine with _$CartLine {
  const factory CartLine({required MenuItem item, required int quantity}) =
      _CartLine;

  const CartLine._();

  int get totalCents => item.priceCents * quantity;
}

/// The student's cart. Holds items from **one stall only**.
///
/// Every change returns a new [Cart]. Prices here are for display: Phase 3's
/// `place_order()` recalculates them from the menu on the server.
@freezed
abstract class Cart with _$Cart {
  const factory Cart({
    String? stallId,
    String? stallName,
    @Default(<CartLine>[]) List<CartLine> lines,
    @Default('') String note,

    /// The pickup slot the student tapped, if any. If it fills up, the
    /// earliest open slot is used instead (see `resolveSlot`).
    String? slotId,
  }) = _Cart;

  const Cart._();

  bool get isEmpty => lines.isEmpty;

  int get itemCount => lines.fold(0, (sum, l) => sum + l.quantity);

  int get totalCents => lines.fold(0, (sum, l) => sum + l.totalCents);

  int quantityOf(String itemId) {
    for (final l in lines) {
      if (l.item.id == itemId) return l.quantity;
    }
    return 0;
  }

  /// True when adding from [otherStallId] would have to clear this cart.
  bool needsNewCartFor(String otherStallId) =>
      lines.isNotEmpty && otherStallId != stallId;

  /// Items that sold out (or left the menu) since they were added.
  List<CartLine> get unavailableLines =>
      lines.where((l) => !l.item.available).toList();

  bool get canCheckout => lines.isNotEmpty && unavailableLines.isEmpty;

  /// Adds one of [item]. Sold-out items are ignored.
  ///
  /// Throws [StateError] if [item] is from another stall: ask the student
  /// first, then call [startNewWith].
  Cart add(MenuItem item, {required String stallName}) {
    if (!item.available) return this;
    if (needsNewCartFor(item.stallId)) {
      throw StateError('Cart holds another stall; start a new cart first.');
    }
    if (quantityOf(item.id) > 0) return increment(item.id);
    return copyWith(
      stallId: item.stallId,
      stallName: stallName,
      lines: [
        ...lines,
        CartLine(item: item, quantity: 1),
      ],
    );
  }

  /// A new cart at [stallId] holding [lines] (e.g. from a past order).
  /// Sold-out lines are dropped and quantities capped.
  static Cart fromLines(
    List<CartLine> lines, {
    required String stallId,
    required String stallName,
  }) {
    final kept = [
      for (final l in lines)
        if (l.item.available && l.item.stallId == stallId && l.quantity > 0)
          l.copyWith(
            quantity: l.quantity > kMaxQuantity ? kMaxQuantity : l.quantity,
          ),
    ];
    if (kept.isEmpty) return const Cart();
    return Cart(stallId: stallId, stallName: stallName, lines: kept);
  }

  /// Clears the cart and starts a new one at [item]'s stall.
  Cart startNewWith(MenuItem item, {required String stallName}) =>
      const Cart().add(item, stallName: stallName);

  Cart increment(String itemId) => _update(
    itemId,
    (l) => l.quantity >= kMaxQuantity || !l.item.available
        ? l
        : l.copyWith(quantity: l.quantity + 1),
  );

  /// Removes one; the line disappears at zero.
  Cart decrement(String itemId) =>
      _update(itemId, (l) => l.copyWith(quantity: l.quantity - 1));

  Cart remove(String itemId) => _update(itemId, (l) => null);

  Cart withSlot(String? id) => copyWith(slotId: id);

  Cart withNote(String value) => copyWith(
    note: value.length > kMaxNoteLength
        ? value.substring(0, kMaxNoteLength)
        : value,
  );

  /// Refreshes each line from the live [menu]: name, price and availability.
  /// Items missing from the menu are treated as sold out.
  Cart syncedWith(List<MenuItem> menu) {
    if (lines.isEmpty) return this;
    final byId = {for (final m in menu) m.id: m};
    return copyWith(
      lines: [
        for (final l in lines)
          l.copyWith(
            item: byId[l.item.id] ?? l.item.copyWith(available: false),
          ),
      ],
    );
  }

  Cart _update(String itemId, CartLine? Function(CartLine) change) {
    final next = <CartLine>[];
    for (final l in lines) {
      final updated = l.item.id == itemId ? change(l) : l;
      if (updated != null && updated.quantity > 0) next.add(updated);
    }
    // An empty cart belongs to no stall, so any stall can be added next.
    return next.isEmpty ? const Cart() : copyWith(lines: next);
  }
}
