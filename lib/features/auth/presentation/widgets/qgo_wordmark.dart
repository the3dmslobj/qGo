import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/qgo_colors.dart';

/// "qGo" wordmark: lowercase q, bold G in the brand colour.
///
/// With [onDark] it's drawn for a cobalt background: a soft white "q" and a
/// solid white "Go".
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
    final style = TextStyle(
      fontSize: size,
      height: 1,
      letterSpacing: -size * 0.03,
      fontWeight: FontWeight.w800,
    );
    return Semantics(
      label: 'qGo',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'q',
            textScaler: TextScaler.noScaling,
            style: style.copyWith(
              color: onDark
                  ? onCobalt.withValues(alpha: 0.78)
                  : scheme.onSurface,
            ),
          ),
          Text(
            'Go',
            textScaler: TextScaler.noScaling,
            style: style.copyWith(color: onDark ? onCobalt : scheme.primary),
          ),
        ],
      ),
    );
  }
}
