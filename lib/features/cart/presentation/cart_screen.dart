import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/tone_chip.dart';
import '../../stalls/domain/stall_availability.dart';
import '../../stalls/presentation/stall_providers.dart';
import '../../stalls/presentation/widgets/availability.dart';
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

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(liveCartProvider);
    final controller = ref.read(cartControllerProvider.notifier);
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final stall = ref
        .watch(stallsProvider)
        .value
        ?.where((s) => s.id == cart.stallId)
        .firstOrNull;
    final availability = stall == null ? null : availabilityOf(stall, now);

    if (cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Your cart')),
        body: EmptyState(
          icon: Icons.shopping_bag_outlined,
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

    return Scaffold(
      appBar: AppBar(title: const Text('Your cart')),
      bottomNavigationBar: _CheckoutBar(blockedReason: blocked),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: Gap.sm),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.screen),
                child: Text(
                  'From ${cart.stallName ?? 'this stall'}',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (blocked != null) ...[
                const SizedBox(height: Gap.md),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Gap.screen),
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
              const Divider(height: Gap.xl),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.screen),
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
                    prefixIcon: Icon(Icons.edit_note_rounded),
                  ),
                ),
              ),
              const SizedBox(height: Gap.sm),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.screen),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Total', style: theme.textTheme.titleMedium),
                    ),
                    Text(
                      formatBaht(cart.totalCents),
                      key: const Key('cart-total'),
                      style: theme.textTheme.titleLarge,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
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
    final item = line.item;
    final muted = theme.colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Gap.screen,
        Gap.sm,
        Gap.screen,
        Gap.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      '${formatBaht(item.priceCents)} each',
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                    if (!item.available) ...[
                      const SizedBox(height: Gap.xs),
                      const ToneChip(
                        label: 'Sold out',
                        tone: StatusTone.danger,
                        icon: Icons.block_rounded,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: Gap.md),
              Text(
                formatBaht(line.totalCents),
                style: theme.textTheme.titleSmall,
              ),
            ],
          ),
          Row(
            children: [
              QuantityStepper(
                quantity: line.quantity,
                itemName: item.name,
                onDecrement: onDecrement,
                onIncrement: item.available && line.quantity < kMaxQuantity
                    ? onIncrement
                    : null,
              ),
              const Spacer(),
              TextButton(onPressed: onRemove, child: const Text('Remove')),
            ],
          ),
        ],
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
          child: Icon(Icons.delete_outline_rounded, color: tone.onContainer),
        ),
      ),
    );
  }
}

/// "Choose pickup time" lives here. Slots and ordering arrive in Phase 3, so
/// for now it explains what's next, or what's blocking checkout.
class _CheckoutBar extends StatelessWidget {
  const _CheckoutBar({required this.blockedReason});

  final String? blockedReason;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Gap.screen,
            Gap.sm,
            Gap.screen,
            Gap.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: null,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                icon: const Icon(Icons.schedule_rounded),
                label: const Text('Choose pickup time'),
              ),
              const SizedBox(height: Gap.xs),
              Text(
                blockedReason == null
                    ? 'Pickup times and ordering arrive in phase 3.'
                    : 'Fix the issue above to continue.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
