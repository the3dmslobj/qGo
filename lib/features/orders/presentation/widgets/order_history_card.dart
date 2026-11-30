import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/qgo_colors.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/clock_time.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/kicker.dart';
import '../../../../core/widgets/tone_chip.dart';
import '../../domain/late_pickup.dart';
import '../../domain/order.dart';
import 'order_history_reorder_button.dart';
import 'order_status_chip.dart';

/// One order in the Orders tab.
///
/// Active orders are white cards: number, stall, status chip and the ready
/// time in serif. Finished orders are quieter soft rows with the date and a
/// "Reorder" button.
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
    final qgo = context.qgo;
    final active = order.status.isActive;
    final late = isLatePickup(order, now);
    final readyBy = formatClock(order.readyBy);

    final header = LayoutBuilder(
      builder: (context, constraints) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order.displayNumber, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  stallName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(color: qgo.mute),
                ),
              ],
            ),
          ),
          const SizedBox(width: Gap.sm),
          // At most half the row, so large text wraps inside the chips
          // instead of overflowing.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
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
    );

    final total = Text(
      formatBaht(order.totalCents),
      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    );

    if (active) {
      return Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Gap.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                if (late) ...[
                  const SizedBox(height: Gap.sm),
                  Text(
                    'Waiting ${minutesWaiting(order, now)} min. Please '
                    'collect it soon.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: context.tone(StatusTone.danger).onContainer,
                    ),
                  ),
                ],
                const SizedBox(height: Gap.lg),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const ExcludeSemantics(child: Kicker('Ready at')),
                          const SizedBox(height: Gap.xs),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              readyBy,
                              semanticsLabel: 'Ready at $readyBy',
                              style: theme.textTheme.displaySmall?.copyWith(
                                color: theme.colorScheme.onSurface,
                                height: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Gap.sm),
                    total,
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Material(
      color: qgo.surfaceSoft,
      borderRadius: Radii.card,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Gap.lg,
                Gap.lg,
                Gap.lg,
                Gap.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  const SizedBox(height: Gap.sm),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          formatOrderDate(order.slotTime),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: qgo.mute,
                          ),
                        ),
                      ),
                      const SizedBox(width: Gap.sm),
                      total,
                    ],
                  ),
                ],
              ),
            ),
          ),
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

/// Section label in the Orders tab ("Active", "Past").
class OrderHistorySectionHeader extends StatelessWidget {
  const OrderHistorySectionHeader(this.title, {super.key, this.first = false});

  final String title;

  /// The first section sits right under the page title.
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: first ? 0 : Gap.lg,
        bottom: Gap.sm,
        left: Gap.xs,
      ),
      child: Kicker(title, header: true),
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
