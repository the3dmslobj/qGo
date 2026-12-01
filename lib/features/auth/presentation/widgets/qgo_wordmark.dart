import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/qgo_colors.dart';
import '../../../../core/widgets/qgo_mark.dart';

/// "qGo" wordmark: the app icon's "q" mark (see [QgoMark]) followed by a
/// bold "Go" in the brand colour, on one baseline.
///
/// With [onDark] it's drawn all in white, for a cobalt background.
///
/// A logo, so it keeps its [size] at any system text size (logotypes are
/// exempt from text resizing); it's already large.
class QgoWordmark extends StatelessWidget {
  const QgoWordmark({super.key, this.size = 40, this.onDark = false});

  final double size;

  /// Draws the mark in white, for the cobalt sign-in top and splash.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final onCobalt = context.qgo.onCobalt;
    return Semantics(
      label: 'qGo',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          QgoMark(size: size, color: onDark ? onCobalt : scheme.onSurface),
          // A small gap keeps the stem from touching the G.
          SizedBox(width: size * 0.06),
          Text(
            'Go',
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: size,
              height: 1,
              letterSpacing: -size * 0.03,
              fontWeight: FontWeight.w800,
              color: onDark ? onCobalt : scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}
