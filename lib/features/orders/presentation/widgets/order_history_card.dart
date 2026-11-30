import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/clock_time.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/tone_chip.dart';
import '../../domain/late_pickup.dart';
import '../../domain/order.dart';
import 'order_history_reorder_button.dart';
import 'order_status_chip.dart';

/// One order in the Orders tab: number, stall, when, status and total.
/// Finished orders get a "Reorder" button.
class OrderHistoryCard extends StatelessWidget {
  const OrderHistoryCard({
    super.key,
    required this.order,
    required this.stallName,
    required this.now,
    required this.onTap,
  });

  final Order order;
  final String stallName;

  /// For the "Late" chip on a ready order that hasn't been collected.
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final active = order.status.isActive;
    final late = isLatePickup(order, now);
    final when = active
        ? 'Ready at ${formatClock(order.readyBy)}'
        : formatOrderDate(order.slotTime);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(Gap.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) => Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.displayNumber,
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                stallName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: Gap.sm),
                        // At most half the row, so large text wraps inside
                        // the chips instead of overflowing.
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth / 2,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              OrderStatusChip(status: order.status),
                              if (late) ...[
                                const SizedBox(height: Gap.xs),
                                const ToneChip(
                                  key: Key('order-late'),
                                  label: 'Late',
                                  tone: StatusTone.danger,
                                  icon: PhosphorIconsRegular.alarm,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (late) ...[
                    const SizedBox(height: Gap.sm),
                    Text(
                      'Waiting ${minutesWaiting(order, now)} min. Please '
                      'collect it soon.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: context.tone(StatusTone.danger).base,
                      ),
                    ),
                  ],
                  const SizedBox(height: Gap.md),
                  Row(
                    children: [
                      Expanded(
                        child: Text(when, style: theme.textTheme.bodyMedium),
                      ),
                      const SizedBox(width: Gap.sm),
                      Text(
                        formatBaht(order.totalCents),
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (!active)
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.md),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: OrderHistoryReorderButton(order: order),
              ),
            ),
        ],
      ),
    );
  }
}

/// Section heading in the Orders tab ("Active", "Past").
class OrderHistorySectionHeader extends StatelessWidget {
  const OrderHistorySectionHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Gap.sm, bottom: Gap.xs),
      child: Semantics(
        header: true,
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// `Tue 1 Dec · 12:40`. Hand-rolled so it reads the same on every device.
String formatOrderDate(DateTime t) =>
    '${_weekdays[t.weekday - 1]} ${t.day} ${_months[t.month - 1]} · '
    '${formatClock(t)}';
