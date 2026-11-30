import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/qgo_colors.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/kicker.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/tone_chip.dart';
import '../../orders/domain/order_errors.dart';
import '../../orders/presentation/order_providers.dart';
import '../../slots/domain/slot.dart';
import '../../slots/domain/slot_rules.dart';
import '../../slots/presentation/slot_providers.dart';
import '../../slots/presentation/widgets/slot_picker.dart';
import '../../stalls/domain/stall_availability.dart';
import '../../stalls/presentation/stall_providers.dart';
import '../../stalls/presentation/widgets/availability.dart';
import '../../../core/widgets/reconnecting_body.dart';
import '../domain/cart.dart';
import 'cart_providers.dart';
import 'widgets/quantity_stepper.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  late final _note = TextEditingController(
    text: ref.read(cartControllerProvider).note,
  );

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _remove(CartLine line) {
    final controller = ref.read(cartControllerProvider.notifier);
    final before = ref.read(cartControllerProvider);
    controller.remove(line.item.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed ${line.item.name}'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => controller.restore(before),
          ),
        ),
      );
  }

  Future<void> _place(Cart cart, Slot slot) async {
    final order = await ref
        .read(placeOrderControllerProvider.notifier)
        .submit(cart: cart, slot: slot);
    if (!mounted) return;
    if (order != null) {
      context.go(Routes.order(order.id));
      return;
    }
    final error = ref.read(placeOrderControllerProvider).error;
    if (error != null && isSlotProblem(error)) {
      // Fall back to the earliest open slot and fetch fresh counts.
      ref.read(cartControllerProvider.notifier).selectSlot(null);
      ref.invalidate(todaySlotsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(liveCartProvider);
    final controller = ref.read(cartControllerProvider.notifier);
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final stallsValue = ref.watch(stallsProvider);
    final stall = stallsValue.value
        ?.where((s) => s.id == cart.stallId)
        .firstOrNull;
    final stallId = cart.stallId;
    final menuValue = stallId == null
        ? null
        : ref.watch(stallMenuProvider(stallId));
    final slotsValue = ref.watch(todaySlotsProvider);
    final slots = slotsValue.value;
    final availability = stall == null
        ? null
        : availabilityOf(stall, now, slots: slots);
    final pickable = stall == null || slots == null
        ? const <Slot>[]
        : pickableSlots(slots, stall, now);
    final slot = resolveSlot(pickable, cart.slotId);
    final placing = ref.watch(placeOrderControllerProvider);

    if (cart.isEmpty) {
      return Scaffold(
        appBar: const _BackBar(),
        body: EmptyState(
          icon: PhosphorIconsRegular.shoppingBag,
          title: 'Your cart is empty',
          message: 'Add something from a stall to get started.',
          action: FilledButton(
            onPressed: () => context.go(Routes.studentHome),
            child: const Text('Browse stalls'),
          ),
        ),
      );
    }

    final blocked = _blockedReason(cart, availability, now);
    final theme = Theme.of(context);
    final qgo = context.qgo;
    final reconnecting =
        slotsValue.isReconnecting ||
        (menuValue?.isReconnecting ?? false) ||
        stallsValue.isReconnecting;
    const gutter = EdgeInsets.symmetric(horizontal: Gap.screen + Gap.xs);

    return Scaffold(
      appBar: const _BackBar(),
      bottomNavigationBar: _CheckoutBar(
        totalCents: cart.totalCents,
        slot: slot,
        blocked: blocked != null,
        slotsLoading: slots == null && !slotsValue.hasError,
        placing: placing.isLoading,
        error: placing.hasError
            ? placeOrderErrorMessage(
                placing.error!,
                stallName: cart.stallName ?? 'This stall',
              )
            : null,
        onPlace: slot == null ? null : () => _place(cart, slot),
      ),
      body: ReconnectingBody(
        reconnecting: reconnecting,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
            child: ListView(
              padding: const EdgeInsets.only(bottom: Gap.xl),
              children: [
                Padding(
                  padding: gutter,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Kicker(cart.stallName ?? 'This stall'),
                      const SizedBox(height: Gap.xs),
                      Semantics(
                        header: true,
                        child: Text(
                          'Your order',
                          style: theme.textTheme.headlineLarge,
                        ),
                      ),
                    ],
                  ),
                ),
                if (blocked != null) ...[
                  const SizedBox(height: Gap.md),
                  Padding(
                    padding: gutter,
                    child: ErrorBanner(message: blocked),
                  ),
                ],
                const SizedBox(height: Gap.sm),
                for (final line in cart.lines)
                  Dismissible(
                    key: ValueKey('line-${line.item.id}'),
                    direction: DismissDirection.endToStart,
                    background: const _SwipeBackground(),
                    onDismissed: (_) => _remove(line),
                    child: _LineTile(
                      line: line,
                      onIncrement: () => controller.increment(line.item.id),
                      onDecrement: () => line.quantity <= 1
                          ? _remove(line)
                          : controller.decrement(line.item.id),
                      onRemove: () => _remove(line),
                    ),
                  ),
                const SizedBox(height: Gap.xl),
                const Padding(
                  padding: gutter,
                  child: Kicker('Pickup time', header: true),
                ),
                const SizedBox(height: Gap.md),
                Padding(
                  padding: gutter,
                  child: slots == null
                      ? _SlotsPlaceholder(
                          error: slotsValue.error,
                          onRetry: () => ref.invalidate(todaySlotsProvider),
                        )
                      : SlotPicker(
                          slots: pickable,
                          selected: slot,
                          onSelected: (s) {
                            controller.selectSlot(s.id);
                            ref
                                .read(placeOrderControllerProvider.notifier)
                                .dismissError();
                          },
                        ),
                ),
                const SizedBox(height: Gap.xl),
                const Padding(
                  padding: gutter,
                  child: Kicker('Payment', header: true),
                ),
                const SizedBox(height: Gap.sm),
                Padding(
                  padding: gutter,
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIconsRegular.money,
                        size: 20,
                        color: qgo.mute,
                      ),
                      const SizedBox(width: Gap.sm),
                      Expanded(
                        child: Text(
                          'Pay at pickup',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Gap.xl),
                Padding(
                  padding: gutter,
                  child: TextField(
                    controller: _note,
                    onChanged: controller.setNote,
                    maxLength: kMaxNoteLength,
                    minLines: 1,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Note for the stall (optional)',
                      hintText: 'For example: no chilli',
                      prefixIcon: Icon(PhosphorIconsRegular.notePencil),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Just a back button: the serif title lives in the page.
class _BackBar extends StatelessWidget implements PreferredSizeWidget {
  const _BackBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final canPop = GoRouter.maybeOf(context)?.canPop() ?? false;
    return AppBar(
      automaticallyImplyLeading: false,
      leading: canPop
          ? IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(PhosphorIconsRegular.arrowLeft),
            )
          : null,
    );
  }
}

/// Why checkout is blocked, in words for the student, or `null`.
String? _blockedReason(
  Cart cart,
  StallAvailability? availability,
  DateTime now,
) {
  final soldOut = cart.unavailableLines.map((l) => l.item.name).toList();
  if (soldOut.isNotEmpty) {
    final names = soldOut.length == 1
        ? soldOut.single
        : '${soldOut.sublist(0, soldOut.length - 1).join(', ')} '
              'and ${soldOut.last}';
    final pronoun = soldOut.length == 1 ? 'it' : 'them';
    return '$names sold out. Remove $pronoun to continue.';
  }
  final name = cart.stallName ?? 'This stall';
  return switch (availability) {
    StallPaused() => '$name has paused orders.',
    StallFull() => '$name is fully booked for today.',
    final StallClosed closed => '$name is closed. ${opensLabel(closed, now)}.',
    _ => null,
  };
}

class _LineTile extends StatelessWidget {
  const _LineTile({
    required this.line,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final CartLine line;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final qgo = context.qgo;
    final item = line.item;
    final price = line.quantity == 1
        ? formatBaht(item.priceCents)
        : '${formatBaht(item.priceCents)} each · '
              '${formatBaht(line.totalCents)}';

    return DecoratedBox(
      // Opaque, so the swipe background only shows as the row slides.
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: qgo.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Gap.screen + Gap.xs,
          Gap.md,
          Gap.screen,
          Gap.md,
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
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    price,
                    style: theme.textTheme.bodySmall?.copyWith(color: qgo.mute),
                  ),
                  if (!item.available) ...[
                    const SizedBox(height: Gap.xs),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: Gap.xs,
                      children: [
                        const ToneChip(
                          label: 'Sold out',
                          tone: StatusTone.danger,
                          icon: PhosphorIconsRegular.prohibit,
                        ),
                        TextButton(
                          onPressed: onRemove,
                          child: const Text('Remove'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: Gap.md),
            QuantityStepper(
              quantity: line.quantity,
              itemName: item.name,
              onDecrement: onDecrement,
              onIncrement: item.available && line.quantity < kMaxQuantity
                  ? onIncrement
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground();

  @override
  Widget build(BuildContext context) {
    final tone = context.tone(StatusTone.danger);
    return ColoredBox(
      color: tone.container,
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.only(right: Gap.xl),
          child: Icon(PhosphorIconsRegular.trash, color: tone.onContainer),
        ),
      ),
    );
  }
}

class _SlotsPlaceholder extends StatelessWidget {
  const _SlotsPlaceholder({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    if (error != null) {
      return Row(
        children: [
          Expanded(
            child: Text('Couldn’t load pickup times. ${friendlyError(error)}'),
          ),
          TextButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      );
    }
    return const Row(
      children: [
        SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        SizedBox(width: Gap.md),
        Expanded(child: Text('Loading pickup times…')),
      ],
    );
  }
}

/// The ink "Place order · 12:50  ฿105" pill, with what happens next or why
/// it can't yet.
class _CheckoutBar extends StatelessWidget {
  const _CheckoutBar({
    required this.totalCents,
    required this.slot,
    required this.blocked,
    required this.slotsLoading,
    required this.placing,
    required this.error,
    required this.onPlace,
  });

  final int totalCents;
  final Slot? slot;

  /// Something above (sold out, paused, closed, full) stops checkout.
  final bool blocked;
  final bool slotsLoading;
  final bool placing;
  final String? error;
  final VoidCallback? onPlace;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final qgo = context.qgo;
    final dark = theme.brightness == Brightness.dark;
    final slot = this.slot;
    final enabled = !blocked && !placing && slot != null && onPlace != null;
    final caption = blocked
        ? 'Fix the issue above to continue.'
        : slot != null
        ? 'Pay at pickup · Ready at ${formatClock(slot.slotTime)}'
        : slotsLoading
        ? 'Loading pickup times…'
        : 'No pickup times left today.';
    final label = slot == null
        ? 'Place order'
        : 'Place order · ${formatClock(slot.slotTime)}';
    final textStyle = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w700,
    );

    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: Gap.sm),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Gap.screen,
                Gap.sm,
                Gap.screen,
                Gap.xs,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error != null) ...[
                    ErrorBanner(message: error!),
                    const SizedBox(height: Gap.sm),
                  ],
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: Radii.chip,
                      boxShadow: enabled
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: dark ? 0.5 : 0.16,
                                ),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ]
                          : null,
                    ),
                    child: FilledButton(
                      key: const Key('place-order'),
                      onPressed: enabled ? onPlace : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: qgo.ink,
                        foregroundColor: qgo.onInk,
                        minimumSize: const Size.fromHeight(56),
                        padding: const EdgeInsets.symmetric(
                          horizontal: Gap.lg + Gap.xs,
                          vertical: Gap.sm,
                        ),
                        textStyle: textStyle,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: placing
                                ? Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Semantics(
                                      label: 'Placing your order',
                                      child: SizedBox.square(
                                        dimension: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: qgo.onInk,
                                        ),
                                      ),
                                    ),
                                  )
                                : Text(label),
                          ),
                          const SizedBox(width: Gap.md),
                          Text(
                            formatBaht(totalCents),
                            key: const Key('cart-total'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: Gap.xs),
                  Text(
                    caption,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: qgo.mute),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
