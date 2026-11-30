import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/qgo_colors.dart';
import '../../../../core/theme/tokens.dart';

/// A soft pill with round − 2 + buttons. The buttons look small but each
/// takes a 48dp tap target. At 1, the minus becomes a bin.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.itemName,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final String itemName;
  final VoidCallback onDecrement;

  /// `null` disables "+" (sold out, or at the maximum).
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    final removes = quantity <= 1;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.qgo.surfaceSoft,
        borderRadius: Radii.chip,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RoundButton(
            onPressed: onDecrement,
            tooltip: removes ? 'Remove $itemName' : 'One less $itemName',
            icon: removes
                ? PhosphorIconsRegular.trash
                : PhosphorIconsRegular.minus,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 24),
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
              semanticsLabel: '$quantity in cart',
            ),
          ),
          _RoundButton(
            onPressed: onIncrement,
            tooltip: 'One more $itemName',
            icon: PhosphorIconsRegular.plus,
          ),
        ],
      ),
    );
  }
}

/// A 34dp white circle inside a 48dp tap target.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.onPressed,
    required this.tooltip,
    required this.icon,
  });

  final VoidCallback? onPressed;
  final String tooltip;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = dark ? scheme.surfaceContainerHighest : scheme.surface;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      iconSize: 18,
      style: IconButton.styleFrom(
        backgroundColor: fill,
        disabledBackgroundColor: fill.withValues(alpha: 0.5),
        foregroundColor: scheme.onSurface,
        disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.38),
        minimumSize: const Size.square(34),
        fixedSize: const Size.square(34),
        padding: EdgeInsets.zero,
        shape: const CircleBorder(),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      icon: Icon(icon),
    );
  }
}
