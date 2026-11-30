import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/tone_chip.dart';
import '../../../cart/domain/cart.dart';
import '../../../cart/presentation/widgets/quantity_stepper.dart';
import '../../domain/menu_item.dart';

/// One dish: name, description, price, and an add button or stepper.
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
    final soldOut = !item.available;
    final muted = theme.colorScheme.onSurfaceVariant;
    final description = item.description;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Gap.screen,
        vertical: Gap.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: soldOut ? muted : null,
                  ),
                ),
                if (description != null && description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                ],
                const SizedBox(height: Gap.xs),
                Wrap(
                  spacing: Gap.sm,
                  runSpacing: Gap.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      formatBaht(item.priceCents),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: soldOut ? muted : null,
                      ),
                    ),
                    if (soldOut)
                      const ToneChip(
                        label: 'Sold out',
                        tone: StatusTone.neutral,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: Gap.md),
          _trailing(),
        ],
      ),
    );
  }

  Widget _trailing() {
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
    return IconButton.filledTonal(
      onPressed: onAdd,
      tooltip: 'Add ${item.name}',
      icon: const Icon(PhosphorIconsRegular.plus),
    );
  }
}
