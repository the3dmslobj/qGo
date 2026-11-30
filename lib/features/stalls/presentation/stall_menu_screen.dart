import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/state_views.dart';
import '../../cart/presentation/add_to_cart.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../cart/presentation/widgets/cart_bar.dart';
import '../../slots/presentation/slot_providers.dart';
import '../domain/menu_item.dart';
import '../domain/stall.dart';
import '../domain/stall_availability.dart';
import 'stall_providers.dart';
import 'widgets/availability.dart';
import 'widgets/menu_item_tile.dart';
import '../../../core/widgets/reconnecting_body.dart';

/// A stall's menu, grouped by category, with the sticky cart bar.
class StallMenuScreen extends ConsumerWidget {
  const StallMenuScreen({super.key, required this.stallId});

  final String stallId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stalls = ref.watch(stallsProvider);
    final stall = stalls.value?.where((s) => s.id == stallId).firstOrNull;
    final menu = ref.watch(stallMenuProvider(stallId));
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final slotsValue = ref.watch(todaySlotsProvider);
    final slots = slotsValue.value;

    if (stalls.hasValue && stall == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: PhosphorIconsRegular.storefront,
          title: 'This stall isn’t available',
          message: 'It may have been removed. Pick another stall.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(stall?.name ?? 'Menu')),
      bottomNavigationBar: const CartBar(),
      body: ReconnectingBody(
        reconnecting:
            menu.isReconnecting ||
            stalls.isReconnecting ||
            slotsValue.isReconnecting,
        child: AsyncValueView<List<MenuItem>>(
          value: menu,
          onRetry: () => ref.invalidate(stallMenuProvider(stallId)),
          loadingLabel: 'Loading menu',
          isEmpty: (items) => items.isEmpty,
          empty: const EmptyState(
            icon: PhosphorIconsRegular.forkKnife,
            title: 'No dishes yet',
            message: 'This stall hasn’t added its menu.',
          ),
          data: (items) => _Menu(
            stall: stall,
            availability: stall == null
                ? null
                : availabilityOf(stall, now, slots: slots),
            now: now,
            sections: groupByCategory(items),
          ),
        ),
      ),
    );
  }
}

class _Menu extends ConsumerWidget {
  const _Menu({
    required this.stall,
    required this.availability,
    required this.now,
    required this.sections,
  });

  final Stall? stall;
  final StallAvailability? availability;
  final DateTime now;
  final List<MenuSection> sections;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(liveCartProvider);
    final controller = ref.read(cartControllerProvider.notifier);
    final stall = this.stall;
    final availability = this.availability;
    final canOrder = stall != null && (availability?.canOrder ?? false);
    final theme = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
        child: ListView(
          padding: const EdgeInsets.only(bottom: Gap.xl),
          children: [
            if (availability != null)
              _StatusHeader(availability: availability, now: now),
            for (final section in sections) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Gap.screen,
                  Gap.lg,
                  Gap.screen,
                  Gap.xs,
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    section.category,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
              for (final item in section.items)
                MenuItemTile(
                  key: ValueKey(item.id),
                  item: item,
                  quantity: cart.stallId == item.stallId
                      ? cart.quantityOf(item.id)
                      : 0,
                  canOrder: canOrder,
                  onAdd: () =>
                      addToCart(context, ref, item, stallName: stall!.name),
                  onIncrement: () => controller.increment(item.id),
                  onDecrement: () => controller.decrement(item.id),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Load badge and earliest pickup, or why the stall can't take orders.
class _StatusHeader extends StatelessWidget {
  const _StatusHeader({required this.availability, required this.now});

  final StallAvailability availability;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(
        Gap.screen,
        Gap.sm,
        Gap.screen,
        Gap.sm,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            // At most half the row, so large text wraps inside the chip.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
              child: AvailabilityChip(availability: availability),
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: AvailabilityDetail(availability: availability, now: now),
            ),
          ],
        ),
      ),
    );
    if (availability.canOrder) return header;

    final tone = context.tone(StatusTone.neutral);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        Semantics(
          liveRegion: true,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: Gap.screen),
            padding: const EdgeInsets.all(Gap.md),
            decoration: BoxDecoration(
              color: tone.container,
              borderRadius: const BorderRadius.all(Radius.circular(Radii.md)),
            ),
            child: Text(
              'You can look at the menu, but ordering is off until the '
              'stall is open and taking orders.',
              style: TextStyle(color: tone.onContainer),
            ),
          ),
        ),
      ],
    );
  }
}
