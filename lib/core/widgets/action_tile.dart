import 'package:material_ui/material_ui.dart';

import '../theme/qgo_colors.dart';
import '../theme/tokens.dart';

/// A square-ish soft tile with a small cobalt icon well and an uppercase
/// label: the "Show QR / Reorder / Cancel" row on the order tracker.
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.danger = false,
  });

  final IconData icon;
  final String label;

  /// Null disables the tile.
  final VoidCallback? onPressed;

  /// For a destructive action (Cancel): the icon well uses the danger tone.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final qgo = context.qgo;
    final scheme = Theme.of(context).colorScheme;
    final wellColor = danger ? scheme.errorContainer : qgo.cobaltSoft;
    final iconColor = danger ? scheme.onErrorContainer : qgo.onCobaltSoft;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: qgo.surfaceSoft,
        borderRadius: const BorderRadius.all(Radius.circular(Radii.md)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 76),
            child: Padding(
              padding: const EdgeInsets.all(Gap.md),
              child: Opacity(
                opacity: onPressed == null ? 0.45 : 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: wellColor,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(8),
                        ),
                      ),
                      child: Icon(icon, size: 17, color: iconColor),
                    ),
                    const SizedBox(height: Gap.md),
                    Text(
                      label.toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
