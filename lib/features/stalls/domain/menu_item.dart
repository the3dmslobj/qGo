import 'package:freezed_annotation/freezed_annotation.dart';

part 'menu_item.freezed.dart';
part 'menu_item.g.dart';

/// Row in `public.menu_items`. Prices are whole satang (฿45 = 4500).
@freezed
abstract class MenuItem with _$MenuItem {
  const factory MenuItem({
    required String id,
    required String stallId,
    required String name,
    String? description,
    required int priceCents,
    @Default('Mains') String category,
    @Default(true) bool available,
    @Default(0) int sortOrder,
  }) = _MenuItem;

  factory MenuItem.fromJson(Map<String, dynamic> json) =>
      _$MenuItemFromJson(json);
}

/// One category heading on a stall menu with its items.
class MenuSection {
  const MenuSection(this.category, this.items);

  final String category;
  final List<MenuItem> items;
}

/// Groups items by category. Categories appear in the order of their first
/// item's `sort_order`, and items keep their `sort_order` within a category.
List<MenuSection> groupByCategory(Iterable<MenuItem> items) {
  final sorted = [...items]
    ..sort((a, b) {
      final bySort = a.sortOrder.compareTo(b.sortOrder);
      return bySort != 0 ? bySort : a.name.compareTo(b.name);
    });
  final byCategory = <String, List<MenuItem>>{};
  for (final item in sorted) {
    byCategory.putIfAbsent(item.category, () => []).add(item);
  }
  return [
    for (final entry in byCategory.entries) MenuSection(entry.key, entry.value),
  ];
}
