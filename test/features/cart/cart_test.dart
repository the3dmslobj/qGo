import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/features/cart/domain/cart.dart';
import 'package:qgo/features/stalls/domain/menu_item.dart';

const _rice = MenuItem(
  id: 'rice',
  stallId: 'chicken',
  name: 'Khao Man Gai',
  priceCents: 4500,
);
const _soup = MenuItem(
  id: 'soup',
  stallId: 'chicken',
  name: 'Soup',
  priceCents: 1500,
);
const _noodles = MenuItem(
  id: 'noodles',
  stallId: 'noodle-bar',
  name: 'Boat Noodles',
  priceCents: 4000,
);

Cart _withRice() => const Cart().add(_rice, stallName: 'Chicken Corner');

void main() {
  group('add', () {
    test('first item sets the stall', () {
      final cart = _withRice();
      expect(cart.stallId, 'chicken');
      expect(cart.stallName, 'Chicken Corner');
      expect(cart.itemCount, 1);
      expect(cart.totalCents, 4500);
    });

    test('adding the same item again increments it', () {
      final cart = _withRice().add(_rice, stallName: 'Chicken Corner');
      expect(cart.lines, hasLength(1));
      expect(cart.quantityOf('rice'), 2);
      expect(cart.totalCents, 9000);
    });

    test('a sold-out item is ignored', () {
      final cart = const Cart().add(
        _rice.copyWith(available: false),
        stallName: 'Chicken Corner',
      );
      expect(cart.isEmpty, isTrue);
    });
  });

  group('one stall per cart', () {
    test('another stall needs a new cart', () {
      final cart = _withRice();
      expect(cart.needsNewCartFor('noodle-bar'), isTrue);
      expect(cart.needsNewCartFor('chicken'), isFalse);
      expect(const Cart().needsNewCartFor('noodle-bar'), isFalse);
    });

    test('adding from another stall without asking throws', () {
      expect(
        () => _withRice().add(_noodles, stallName: 'Noodle Bar'),
        throwsStateError,
      );
    });

    test('startNewWith clears the old cart and note', () {
      final cart = _withRice()
          .withNote('no chilli')
          .startNewWith(_noodles, stallName: 'Noodle Bar');
      expect(cart.stallId, 'noodle-bar');
      expect(cart.lines.single.item, _noodles);
      expect(cart.note, isEmpty);
    });
  });

  group('quantities', () {
    test('increment and decrement', () {
      final cart = _withRice().increment('rice').increment('rice');
      expect(cart.quantityOf('rice'), 3);
      expect(cart.decrement('rice').quantityOf('rice'), 2);
    });

    test('quantity is capped', () {
      var cart = _withRice();
      for (var i = 0; i < kMaxQuantity + 5; i++) {
        cart = cart.increment('rice');
      }
      expect(cart.quantityOf('rice'), kMaxQuantity);
    });

    test('decrementing to zero removes the line', () {
      final cart = _withRice()
          .add(_soup, stallName: 'Chicken Corner')
          .decrement('rice');
      expect(cart.lines.map((l) => l.item.id), ['soup']);
    });

    test('removing the last line empties the cart and frees the stall', () {
      final cart = _withRice().withNote('no chilli').remove('rice');
      expect(cart, const Cart());
      expect(cart.needsNewCartFor('noodle-bar'), isFalse);
    });
  });

  test('total sums every line', () {
    final cart = _withRice()
        .increment('rice')
        .add(_soup, stallName: 'Chicken Corner');
    expect(cart.itemCount, 3);
    expect(cart.totalCents, 4500 * 2 + 1500);
  });

  test('note is capped at 120 characters', () {
    final cart = _withRice().withNote('a' * 200);
    expect(cart.note.length, kMaxNoteLength);
  });

  group('sold out while in the cart', () {
    test('syncing marks the item and blocks checkout', () {
      final cart = _withRice()
          .add(_soup, stallName: 'Chicken Corner')
          .syncedWith([_rice.copyWith(available: false), _soup]);

      expect(cart.unavailableLines.map((l) => l.item.id), ['rice']);
      expect(cart.canCheckout, isFalse);
      expect(cart.remove('rice').canCheckout, isTrue);
    });

    test('an item removed from the menu counts as sold out', () {
      final cart = _withRice().syncedWith([_soup]);
      expect(cart.unavailableLines, hasLength(1));
    });

    test('a sold-out line cannot be incremented', () {
      final cart = _withRice()
          .syncedWith([_rice.copyWith(available: false)])
          .increment('rice');
      expect(cart.quantityOf('rice'), 1);
    });

    test('syncing picks up live price changes', () {
      final cart = _withRice().syncedWith([_rice.copyWith(priceCents: 5000)]);
      expect(cart.totalCents, 5000);
    });

    test('an empty cart cannot check out', () {
      expect(const Cart().canCheckout, isFalse);
    });
  });

  group('pickup slot', () {
    test('selected slot is remembered', () {
      expect(_withRice().withSlot('slot-1').slotId, 'slot-1');
    });

    test('a new cart for another stall forgets the slot', () {
      final cart = _withRice()
          .withSlot('slot-1')
          .startNewWith(_noodles, stallName: 'Noodle Bar');
      expect(cart.slotId, isNull);
    });

    test('emptying the cart forgets the slot', () {
      expect(_withRice().withSlot('slot-1').remove('rice').slotId, isNull);
    });
  });
}
