import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../cart_providers.dart';

/// Sticky bar at the bottom of the stall screens: "3 items · ฿135 · View
/// cart". Hidden while the cart is empty.
class CartBar extends ConsumerWidget {
  const CartBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(liveCartProvider);
    if (cart.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final count = cart.itemCount;
    return Material(
      color: theme.colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.screen,
            vertical: Gap.sm,
          ),
          child: FilledButton(
            key: const Key('cart-bar'),
            onPressed: () => context.push(Routes.cart),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
            ),
            child: Row(
              children: [
                const Icon(PhosphorIconsRegular.shoppingBag),
                const SizedBox(width: Gap.sm),
                // Both labels give way (ellipsis) rather than overflow with
                // large text; the count gets the bigger share.
                Expanded(
                  flex: 2,
                  child: Text(
                    '$count ${count == 1 ? 'item' : 'items'} · '
                    '${formatBaht(cart.totalCents)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Flexible(
                  child: Text(
                    'View cart',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                ),
                const Icon(PhosphorIconsRegular.caretRight),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
