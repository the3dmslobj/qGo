import 'package:material_ui/material_ui.dart';

/// "qGo" wordmark: lowercase q, bold G in the brand colour.
///
/// A logo, so it keeps its [size] at any system text size (logotypes are
/// exempt from text resizing); it's already large.
class QgoWordmark extends StatelessWidget {
  const QgoWordmark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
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
            style: style.copyWith(color: scheme.onSurface),
          ),
          Text(
            'Go',
            textScaler: TextScaler.noScaling,
            style: style.copyWith(color: scheme.primary),
          ),
        ],
      ),
    );
  }
}
