import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/qgo_colors.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/tone_chip.dart';
import '../../../orders/domain/late_pickup.dart';
import '../../../orders/domain/order.dart';
import '../../domain/board.dart';
import '../staff_providers.dart';

/// "in 12 min" / "due now" / "5 min late"; red once the order is late.
class CountdownChip extends StatelessWidget {
  const CountdownChip({super.key, required this.readyBy, required this.now});

  final DateTime readyBy;
  final DateTime now;

  @override
  Widget build(BuildContext context) => ToneChip(
    label: slotCountdown(readyBy, now),
    tone: isPastDue(readyBy, now) ? StatusTone.danger : StatusTone.neutral,
    icon: PhosphorIconsRegular.timer,
  );
}

/// "Late · 17 min": a ready order waiting [kLatePickupAfter] or more.
/// Only build it when `isLatePickup(order, now)`.
class LatePickupChip extends StatelessWidget {
  const LatePickupChip({super.key, required this.order, required this.now});

  final Order order;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final minutes = minutesWaiting(order, now);
    return Semantics(
      label: 'Late pickup, waiting $minutes min',
      excludeSemantics: true,
      child: ToneChip(
        key: ValueKey('late-${order.id}'),
        label: 'Late · $minutes min',
        tone: StatusTone.danger,
        icon: PhosphorIconsRegular.alarm,
      ),
    );
  }
}

/// "+10 min" when the stall pushed the ready time back.
class DelayChip extends StatelessWidget {
  const DelayChip({super.key, required this.minutes});

  final int minutes;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Delayed by $minutes min',
    excludeSemantics: true,
    child: ToneChip(
      label: '+$minutes min',
      tone: StatusTone.warning,
      icon: PhosphorIconsRegular.clockClockwise,
    ),
  );
}

/// The order's lines: "2× Khao Man Gai", optionally with line prices.
class OrderItemLines extends ConsumerWidget {
  const OrderItemLines({
    super.key,
    required this.orderId,
    this.showPrices = false,
  });

  final String orderId;
  final bool showPrices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final items = ref.watch(orderItemsProvider(orderId));
    final lineStyle = showPrices
        ? theme.textTheme.bodyLarge
        : theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500);

    if (items.value case final items?) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${item.quantity}× ',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          TextSpan(text: item.name),
                        ],
                      ),
                      style: lineStyle,
                    ),
                  ),
                  if (showPrices) ...[
                    const SizedBox(width: Gap.md),
                    Text(formatBaht(item.totalCents), style: lineStyle),
                  ],
                ],
              ),
            ),
        ],
      );
    }
    if (items.hasError) {
      return Row(
        children: [
          Expanded(
            child: Text(
              'Couldn’t load items.',
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
          ),
          TextButton(
            onPressed: () => ref.invalidate(orderItemsProvider(orderId)),
            child: const Text('Retry'),
          ),
        ],
      );
    }
    return Text(
      'Loading items…',
      style: theme.textTheme.bodySmall?.copyWith(color: muted),
    );
  }
}

/// The student's note in a soft rounded box, so it isn't missed
/// ("no chilli").
class OrderNote extends StatelessWidget {
  const OrderNote({super.key, required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final qgo = context.qgo;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.sm),
      decoration: BoxDecoration(
        color: qgo.surfaceSoft,
        borderRadius: const BorderRadius.all(Radius.circular(Radii.md)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: ExcludeSemantics(
              child: Icon(
                PhosphorIconsRegular.note,
                size: 20,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(width: Gap.sm),
          Expanded(
            child: Text(
              note,
              semanticsLabel: 'Note: $note',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
