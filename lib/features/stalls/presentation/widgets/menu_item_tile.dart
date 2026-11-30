import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/qgo_colors.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/tone_chip.dart';
import '../../../cart/domain/cart.dart';
import '../../../cart/presentation/widgets/quantity_stepper.dart';
import '../../domain/menu_item.dart';

/// One dish: name, description, price, and a round cobalt add button or a
/// stepper. Sold-out dishes are muted with a "Sold out" chip.
class MenuItemTile extends StatelessWidget {
  const MenuItemTile({
    super.key,
    required this.item,
    required this.quantity,
    required this.canOrder,
    required this.onAdd,
    required this.onIncrement,
    required this.onDecrement,
  });

  final MenuItem item;

  /// How many are in the cart already.
  final int quantity;

  /// False while the stall is paused or closed.
  final bool canOrder;
  final VoidCallback onAdd;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final qgo = context.qgo;
    final soldOut = !item.available;
    final description = item.description;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: soldOut ? qgo.mute : null,
                  ),
                ),
                if (description != null && description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: qgo.mute),
                  ),
                ],
                const SizedBox(height: Gap.sm - 2),
                Wrap(
                  spacing: Gap.sm,
                  runSpacing: Gap.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      formatBaht(item.priceCents),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: soldOut ? qgo.mute : null,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (soldOut)
                      const ToneChip(
                        label: 'Sold out',
                        tone: StatusTone.danger,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: Gap.md),
          _trailing(theme.colorScheme),
        ],
      ),
    );
  }

  Widget _trailing(ColorScheme scheme) {
    if (quantity > 0) {
      // Still lets the student take a sold-out item back out.
      return QuantityStepper(
        quantity: quantity,
        itemName: item.name,
        onDecrement: onDecrement,
        onIncrement: item.available && quantity < kMaxQuantity && canOrder
            ? onIncrement
            : null,
      );
    }
    if (!item.available || !canOrder) return const SizedBox.shrink();
    // The app's icon button theme paints icons onSurface; a filled cobalt
    // button needs onPrimary.
    return IconButton.filled(
      onPressed: onAdd,
      tooltip: 'Add ${item.name}',
      style: IconButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
      icon: const Icon(PhosphorIconsRegular.plus, size: 22),
    );
  }
}
