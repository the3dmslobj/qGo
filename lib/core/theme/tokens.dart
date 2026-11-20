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
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;

  static const BorderRadius card = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius chip = BorderRadius.all(Radius.circular(sm));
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
