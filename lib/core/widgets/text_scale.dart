import 'package:material_ui/material_ui.dart';

extension TextScaleContext on BuildContext {
  /// How much the system text size enlarges body text: 1 by default, 2 at
  /// 200%. Works with non-linear scalers too.
  double get textScale => MediaQuery.textScalerOf(this).scale(14) / 14;

  /// Whether [width] is too tight for a side-by-side layout that needs
  /// [minWidth] at the default text size, once text is enlarged.
  bool isCramped(double width, double minWidth) => width / textScale < minWidth;
}
