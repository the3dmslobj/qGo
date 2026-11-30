import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/qgo_colors.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/cobalt_top.dart';
import '../../../core/widgets/kicker.dart';
import '../../../core/widgets/reconnecting_banner.dart';
import '../../../core/widgets/reconnecting_body.dart';
import '../../../core/widgets/state_views.dart';
import '../../cart/presentation/add_to_cart.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../cart/presentation/widgets/cart_bar.dart';
import '../../slots/presentation/slot_providers.dart';
import '../domain/menu_item.dart';
import '../domain/stall.dart';
import '../domain/stall_availability.dart';
import 'stall_providers.dart';
import 'stalls_screen.dart' show contentSide;
import 'widgets/availability.dart';
import 'widgets/menu_item_tile.dart';

/// A stall's menu: a cobalt top with the stall's name and busy dot, then
/// its dishes grouped by category, with the cart bar at the bottom.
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
      return const CobaltTopScaffold(
        top: SizedBox.shrink(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: PhosphorIconsRegular.storefront,
              title: 'This stall isn’t available',
              message: 'It may have been removed. Pick another stall.',
            ),
          ),
        ],
      );
    }

    final availability = stall == null
        ? null
        : availabilityOf(stall, now, slots: slots);
    final reconnecting =
        menu.isReconnecting ||
        stalls.isReconnecting ||
        slotsValue.isReconnecting;
    final cartEmpty = ref.watch(liveCartProvider.select((c) => c.isEmpty));
    final bottomInset = cartEmpty ? MediaQuery.paddingOf(context).bottom : 0.0;
    final side = contentSide(context);

    return CobaltTopScaffold(
      bottomBar: const CartBar(),
      top: _MenuTop(stall: stall, availability: availability, now: now),
      slivers: [
        if (reconnecting)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, 0, side, Gap.md),
            sliver: const SliverToBoxAdapter(
              child: ClipRRect(
                borderRadius: BorderRadius.all(Radius.circular(Radii.md)),
                child: ReconnectingBanner(),
              ),
            ),
          ),
        if (menu.hasValue && menu.requireValue.isNotEmpty)
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: side),
            sliver: SliverToBoxAdapter(
              child: _Menu(
                stall: stall,
                availability: availability,
                sections: groupByCategory(menu.requireValue),
              ),
            ),
          )
        else
          SliverFillRemaining(
            hasScrollBody: false,
            child: menu.hasValue
                ? const EmptyState(
                    icon: PhosphorIconsRegular.forkKnife,
                    title: 'No dishes yet',
                    message: 'This stall hasn’t added its menu.',
                  )
                : menu.hasError
                ? ErrorState(
                    error: menu.error!,
                    onRetry: () => ref.invalidate(stallMenuProvider(stallId)),
                  )
                : const LoadingView(label: 'Loading menu'),
          ),
        SliverToBoxAdapter(child: SizedBox(height: Gap.xl + bottomInset)),
      ],
    );
  }
}

/// Stall name, description, busy dot and earliest pickup, white on cobalt.
class _MenuTop extends StatelessWidget {
  const _MenuTop({
    required this.stall,
    required this.availability,
    required this.now,
  });

  final Stall? stall;
  final StallAvailability? availability;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final qgo = context.qgo;
    final theme = Theme.of(context);
    final soft = qgo.onCobalt.withValues(alpha: 0.85);
    final description = stall?.description;
    final availability = this.availability;
    final detail = availability == null
        ? null
        : availability.reason ?? availabilityTime(availability, now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            stall?.name ?? 'Menu',
            style: theme.textTheme.headlineLarge?.copyWith(
              color: qgo.onCobalt,
              height: 1.1,
            ),
          ),
        ),
        if (description != null && description.isNotEmpty) ...[
          const SizedBox(height: Gap.xs),
          Text(
            description,
            style: theme.textTheme.bodyMedium?.copyWith(color: soft),
          ),
        ],
        if (availability != null) ...[
          const SizedBox(height: Gap.md),
          Wrap(
            spacing: Gap.lg,
            runSpacing: Gap.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AvailabilityStatus(
                availability: availability,
                color: qgo.onCobalt,
              ),
              if (detail != null)
                Text(
                  detail,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: soft,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Menu extends ConsumerWidget {
  const _Menu({
    required this.stall,
    required this.availability,
    required this.sections,
  });

  final Stall? stall;
  final StallAvailability? availability;
  final List<MenuSection> sections;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(liveCartProvider);
    final controller = ref.read(cartControllerProvider.notifier);
    final stall = this.stall;
    final canOrder = stall != null && (availability?.canOrder ?? false);
    final line = context.qgo.line;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (availability != null && !canOrder) const _OrderingOff(),
        for (final (i, section) in sections.indexed) ...[
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : Gap.xl),
            child: Kicker(section.category, header: true),
          ),
          for (final (j, item) in section.items.indexed) ...[
            if (j > 0) Divider(height: 1, thickness: 1, color: line),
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
      ],
    );
  }
}

/// Shown while the stall is paused, full or closed.
class _OrderingOff extends StatelessWidget {
  const _OrderingOff();

  @override
  Widget build(BuildContext context) {
    final tone = context.tone(StatusTone.neutral);
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.lg),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(Gap.md),
          decoration: BoxDecoration(
            color: context.qgo.surfaceSoft,
            borderRadius: const BorderRadius.all(Radius.circular(Radii.md)),
          ),
          child: Text(
            'You can look at the menu, but ordering is off until the '
            'stall is open and taking orders.',
            style: TextStyle(color: tone.onContainer),
          ),
        ),
      ),
    );
  }
}
