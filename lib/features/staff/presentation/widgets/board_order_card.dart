import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/clock_time.dart';
import '../../../../core/widgets/tone_chip.dart';
import '../../../orders/domain/late_pickup.dart';
import '../../../orders/domain/order.dart';
import 'no_show_button.dart';
import 'order_action_button.dart';
import 'order_parts.dart';

/// One order on the staff board: number, who, when, what, and the one-tap
/// next step. Tapping anywhere outside the button opens the detail screen.
///
/// [highlighted] flashes the card (thick primary border, tinted background,
/// "New" chip) when the order has just arrived; the flash fades out when it
/// turns false.
///
/// With reduced motion (`MediaQuery.disableAnimationsOf`), the flash
/// switches on and off without fading.
///
/// A ready order left uncollected for [kLatePickupAfter] shows a red
/// "Late · 17 min" chip in place of its countdown, and a "No-show" button
/// under "Hand over".
class BoardOrderCard extends StatelessWidget {
  const BoardOrderCard({
    super.key,
    required this.order,
    required this.now,
    required this.onOpen,
    this.highlighted = false,
  });

  final Order order;
  final DateTime now;
  final VoidCallback onOpen;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final customer = order.customerName?.trim() ?? '';
    final note = order.note?.trim() ?? '';
    final base = scheme.surfaceContainerLow;
    final isLate = isLatePickup(order, now);

    final Duration fade;
    if (MediaQuery.disableAnimationsOf(context)) {
      fade = Duration.zero;
    } else {
      fade = highlighted
          ? const Duration(milliseconds: 200)
          : const Duration(milliseconds: 900);
    }

    return AnimatedContainer(
      duration: fade,
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: highlighted
            ? Color.alphaBlend(scheme.primary.withValues(alpha: 0.12), base)
            : base,
        borderRadius: Radii.card,
        border: Border.all(color: scheme.outlineVariant),
      ),
      // A foreground border doesn't shift the content as it fades.
      foregroundDecoration: BoxDecoration(
        borderRadius: Radii.card,
        border: Border.all(
          color: highlighted ? scheme.primary : scheme.primary.withAlpha(0),
          width: 3,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: Radii.card,
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(Gap.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // A Wrap, not a Row: with large text the "New" chip moves
                // under the number instead of squeezing it onto two lines.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: Gap.sm,
                  runSpacing: Gap.xs,
                  children: [
                    Text(
                      order.displayNumber,
                      semanticsLabel: 'Order ${order.orderNo}',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (highlighted)
                      ToneChip(
                        key: ValueKey('flash-${order.id}'),
                        label: 'New',
                        tone: StatusTone.info,
                        icon: PhosphorIconsRegular.bellRinging,
                      ),
                  ],
                ),
                if (customer.isNotEmpty)
                  Text(customer, style: theme.textTheme.titleMedium),
                const SizedBox(height: Gap.sm),
                Wrap(
                  spacing: Gap.sm,
                  runSpacing: Gap.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            PhosphorIconsRegular.clock,
                            size: 20,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: Gap.xs),
                        Text(
                          formatClock(order.readyBy),
                          semanticsLabel:
                              'Pickup ${formatClock(order.readyBy)}',
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                    if (isLate)
                      LatePickupChip(order: order, now: now)
                    else
                      CountdownChip(readyBy: order.readyBy, now: now),
                    if (order.delayMinutes > 0)
                      DelayChip(minutes: order.delayMinutes),
                  ],
                ),
                const SizedBox(height: Gap.md),
                OrderItemLines(orderId: order.id),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: Gap.sm),
                  OrderNote(note: note),
                ],
                const SizedBox(height: Gap.md),
                // While the button is disabled (busy), a tap on it must not
                // fall through to the card and open the detail screen.
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: () {},
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OrderActionButton(order: order),
                      if (isLate) ...[
                        const SizedBox(height: Gap.sm),
                        NoShowButton(order: order),
                      ],
                    ],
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
