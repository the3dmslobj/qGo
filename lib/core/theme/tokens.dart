import 'package:material_ui/material_ui.dart';

/// Spacing scale (4pt grid). Use these instead of magic numbers.
abstract final class Gap {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Side gutter for screens.
  static const double screen = 16;
}

abstract final class Radii {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 26;

  /// Cards and grouped rows.
  static const BorderRadius card = BorderRadius.all(Radius.circular(lg));

  /// Chips and pills: fully rounded.
  static const BorderRadius chip = BorderRadius.all(Radius.circular(999));

  /// The white sheet that slides over a cobalt top.
  static const BorderRadius sheet = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}

/// Minimum tap target sizes.
abstract final class TapTarget {
  /// Material / WCAG minimum.
  static const double min = 48;

  /// Staff board: used with busy, sometimes gloved, hands.
  static const double staff = 64;
}

/// Max content width so tablets don't stretch forms edge to edge.
const double kMaxContentWidth = 560;
