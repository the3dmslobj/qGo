import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../cart_providers.dart';

/// Floating cobalt pill at the bottom of the stall screens: "3 items · ฿135"
/// and "View cart". Hidden while the cart is empty.
///
/// It keeps clear of the bottom inset, which on the stalls home also covers
/// the floating tab nav (the shell extends its body under the nav), so the
/// pill sits just above it.
class CartBar extends ConsumerWidget {
  const CartBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(liveCartProvider);
    if (cart.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final count = cart.itemCount;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: Gap.md),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Gap.screen,
          Gap.sm,
          Gap.screen,
          Gap.sm,
        ),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: Radii.chip,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? 0.5 : 0.18),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: FilledButton(
                key: const Key('cart-bar'),
                onPressed: () => context.push(Routes.cart),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  padding: const EdgeInsets.symmetric(
                    horizontal: Gap.lg + Gap.xs,
                    vertical: Gap.sm,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(PhosphorIconsRegular.shoppingBag, size: 20),
                    const SizedBox(width: Gap.sm),
                    // Both labels give way (ellipsis) rather than overflow
                    // with large text; the count gets the bigger share.
                    Expanded(
                      flex: 2,
                      child: Text(
                        '$count ${count == 1 ? 'item' : 'items'} · '
                        '${formatBaht(cart.totalCents)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: Gap.sm),
                    const Flexible(
                      child: Text(
                        'View cart',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                      ),
                    ),
                    const SizedBox(width: Gap.xs),
                    const Icon(PhosphorIconsRegular.caretRight, size: 18),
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
