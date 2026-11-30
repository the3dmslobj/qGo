import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';

/// Keyword groups, checked in order; the first match picks the icon. Drinks
/// and desserts come first so "Coffee & Rice Cakes" doesn't read as a meal.
/// A keyword matches at the start of a word ("noodle" in "Noodles", but
/// "tea" not in "Steak").
const _rules = <(List<String>, IconData)>[
  (
    ['drink', 'tea', 'coffee', 'smoothie', 'juice', 'cafe', 'café', 'shake'],
    PhosphorIconsRegular.coffee,
  ),
  (['dessert', 'cake', 'bakery'], PhosphorIconsRegular.cake),
  (['ice cream', 'gelato'], PhosphorIconsRegular.iceCream),
  (
    ['salad', 'som tam', 'somtam', 'papaya', 'vegan'],
    PhosphorIconsRegular.leaf,
  ),
  (
    ['noodle', 'ramen', 'pho', 'soup', 'boat', 'tom yum'],
    PhosphorIconsRegular.bowlFood,
  ),
  (['burger'], PhosphorIconsRegular.hamburger),
  (['pizza'], PhosphorIconsRegular.pizza),
  (
    ['chicken', 'rice', 'gai', 'krapow', 'kitchen', 'grill', 'curry'],
    PhosphorIconsRegular.forkKnife,
  ),
];

/// The Phosphor icon shown in a stall's icon tile, picked from keywords in
/// its name (there are no stall photos). Falls back to a storefront.
IconData stallIcon(String stallName) {
  final name = stallName.toLowerCase();
  for (final (words, icon) in _rules) {
    if (words.any((w) => RegExp('\\b${RegExp.escape(w)}').hasMatch(name))) {
      return icon;
    }
  }
  return PhosphorIconsRegular.storefront;
}
