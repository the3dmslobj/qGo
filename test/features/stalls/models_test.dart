import 'package:flutter_test/flutter_test.dart';
import 'package:qgo/core/utils/clock_time.dart';
import 'package:qgo/features/stalls/domain/menu_item.dart';
import 'package:qgo/features/stalls/domain/stall.dart';

MenuItem _item(String name, String category, int sort) => MenuItem(
  id: name,
  stallId: 's1',
  name: name,
  priceCents: 1000,
  category: category,
  sortOrder: sort,
);

void main() {
  test('Stall parses a Supabase row', () {
    final stall = Stall.fromJson({
      'id': 's1',
      'name': 'Noodle Bar',
      'description': null,
      'open_from': '10:30:00',
      'open_until': '14:30:00',
      'paused': true,
      'prep_minutes': 12,
      'slot_capacity': 6,
      'sort_order': 2,
      'created_at': '2026-12-01T03:00:00Z',
    });

    expect(stall.openFrom, const ClockTime(10, 30));
    expect(stall.openUntil, const ClockTime(14, 30));
    expect(stall.paused, isTrue);
    expect(stall.prepMinutes, 12);
  });

  test('MenuItem parses a Supabase row', () {
    final item = MenuItem.fromJson({
      'id': 'm1',
      'stall_id': 's1',
      'name': 'Khao Man Gai',
      'description': 'Steamed chicken',
      'price_cents': 4500,
      'category': 'Rice',
      'available': false,
      'sort_order': 1,
    });

    expect(item.stallId, 's1');
    expect(item.priceCents, 4500);
    expect(item.available, isFalse);
  });

  group('groupByCategory', () {
    test('orders categories by their first item', () {
      final sections = groupByCategory([
        _item('Soup', 'Sides', 5),
        _item('Rice', 'Mains', 1),
        _item('Egg', 'Sides', 4),
        _item('Noodles', 'Mains', 2),
      ]);

      expect(sections.map((s) => s.category), ['Mains', 'Sides']);
      expect(sections[0].items.map((i) => i.name), ['Rice', 'Noodles']);
      expect(sections[1].items.map((i) => i.name), ['Egg', 'Soup']);
    });

    test('empty menu gives no sections', () {
      expect(groupByCategory([]), isEmpty);
    });
  });
}
