import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/qgo_colors.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/clock_time.dart';
import '../../../../core/widgets/tone_chip.dart';
import '../../../orders/domain/late_pickup.dart';
import '../../../orders/domain/order.dart';
import '../../domain/board.dart';
import 'no_show_button.dart';
import 'order_action_button.dart';
import 'order_parts.dart';

/// One order on the staff board: number, who, when, what, and the one-tap
/// next step. Tapping anywhere outside the button opens the detail screen.
///
/// A white, borderless card on the board's soft page: serif number with its
/// chips on the right, a quiet meta line, the items and note, then the big
/// pill action.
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
    final qgo = context.qgo;
    final customer = order.customerName?.trim() ?? '';
    final note = order.note?.trim() ?? '';
    // White on the soft page; in dark mode a step above the page.
    final base = theme.brightness == Brightness.dark
        ? scheme.surfaceContainerHigh
        : scheme.surface;
    final isLate = isLatePickup(order, now);
    final pastDue = isPastDue(order.readyBy, now);
    final meta = theme.textTheme.titleSmall?.copyWith(color: qgo.mute);

    final Duration fade;
    if (MediaQuery.disableAnimationsOf(context)) {
      fade = Duration.zero;
    } else {
      fade = highlighted
          ? const Duration(milliseconds: 200)
          : const Duration(milliseconds: 900);
    }

    final chips = [
      if (highlighted)
        ToneChip(
          key: ValueKey('flash-${order.id}'),
          label: 'New',
          tone: StatusTone.info,
          icon: PhosphorIconsRegular.bellRinging,
        ),
      if (isLate)
        LatePickupChip(order: order, now: now)
      else if (pastDue)
        CountdownChip(readyBy: order.readyBy, now: now),
      if (order.delayMinutes > 0) DelayChip(minutes: order.delayMinutes),
    ];

    return AnimatedContainer(
      duration: fade,
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: highlighted
            ? Color.alphaBlend(scheme.primary.withValues(alpha: 0.12), base)
            : base,
        borderRadius: Radii.card,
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
            padding: const EdgeInsets.fromLTRB(
              Gap.lg + Gap.xs,
              Gap.lg,
              Gap.lg + Gap.xs,
              Gap.lg + Gap.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // A Wrap, not a Row: with large text the chips move under
                // the number instead of squeezing it onto two lines.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: Gap.sm,
                  runSpacing: Gap.xs,
                  children: [
                    Text(
                      order.displayNumber,
                      semanticsLabel: 'Order ${order.orderNo}',
                      style: theme.textTheme.headlineLarge?.copyWith(
                        fontSize: 32,
                        height: 1.1,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (chips.isNotEmpty)
                      Wrap(
                        spacing: Gap.xs,
                        runSpacing: Gap.xs,
                        children: chips,
                      ),
                  ],
                ),
                const SizedBox(height: Gap.xs),
                // "Ploy · 🕑 12:50 · in 19 min"
                Wrap(
                  spacing: Gap.sm,
                  runSpacing: Gap.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (customer.isNotEmpty) Text(customer, style: meta),
                    _Dotted(
                      first: customer.isEmpty,
                      style: meta,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              PhosphorIconsRegular.clock,
                              size: 18,
                              color: qgo.mute,
                            ),
                          ),
                          const SizedBox(width: Gap.xs),
                          Text(
                            formatClock(order.readyBy),
                            semanticsLabel:
                                'Pickup ${formatClock(order.readyBy)}',
                            style: meta?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Late or past due show as a red chip instead.
                    if (!isLate && !pastDue)
                      _Dotted(
                        style: meta,
                        child: Text(
                          slotCountdown(order.readyBy, now),
                          style: meta,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Gap.md),
                OrderItemLines(orderId: order.id),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: Gap.sm),
                  OrderNote(note: note),
                ],
                const SizedBox(height: Gap.lg),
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

/// A meta-line item with a quiet "·" before it (unless [first]).
class _Dotted extends StatelessWidget {
  const _Dotted({required this.child, this.style, this.first = false});

  final Widget child;
  final TextStyle? style;
  final bool first;

  @override
  Widget build(BuildContext context) {
    if (first) return child;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: Text('·', style: style)),
        const SizedBox(width: Gap.sm),
        child,
      ],
    );
  }
}
