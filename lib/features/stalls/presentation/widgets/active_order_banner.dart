import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/qgo_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/clock_time.dart';
import '../../../../core/widgets/kicker.dart';
import '../../../orders/domain/order.dart';
import '../../../orders/presentation/order_providers.dart';

/// The student's active orders, if any: the one ready soonest, and how many
/// there are.
({Order soonest, int count})? soonestActiveOrder(Iterable<Order> orders) {
  final active = orders.where((o) => o.status.isActive).toList();
  if (active.isEmpty) return null;
  active.sort((a, b) => a.readyBy.compareTo(b.readyBy));
  return (soonest: active.first, count: active.length);
}

/// White text on the translucent row: dimmed for labels, still AA on cobalt.
const double _labelAlpha = 0.85;

/// The live-order row in the home's cobalt top: "#A042 · Noodle Bar",
/// its status and the ready time. Taps open the order, or the Orders tab
/// when there are several. Shows nothing without an active order.
class ActiveOrderBanner extends ConsumerWidget {
  const ActiveOrderBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(myOrdersProvider).value ?? const <Order>[];
    final active = soonestActiveOrder(orders);
    if (active == null) return const SizedBox.shrink();

    final (:soonest, :count) = active;
    final several = count > 1;
    final qgo = context.qgo;
    final theme = Theme.of(context);
    final stallName = soonest.stallName;
    final kicker = several
        ? '$count active orders'
        : [soonest.displayNumber, ?stallName].join(' · ');
    final status = soonest.status.label;
    final time = formatClock(soonest.readyBy);
    final label = several
        ? '$count active orders. Next: $status, ready at $time. '
              'Open your orders'
        : 'Order $kicker. $status, ready at $time. Open order';

    void open() =>
        context.go(several ? Routes.studentOrders : Routes.order(soonest.id));
    // With large text the big time goes under the labels.
    final stack = MediaQuery.textScalerOf(context).scale(10) / 10 >= 1.6;
    final labels = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Kicker(kicker, color: qgo.onCobalt.withValues(alpha: _labelAlpha)),
        const SizedBox(height: 2),
        Text(
          status,
          style: theme.textTheme.titleSmall?.copyWith(
            color: qgo.onCobalt,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
    final clock = Text(
      time,
      style: theme.textTheme.headlineMedium?.copyWith(
        color: qgo.onCobalt,
        height: 1,
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(top: Gap.lg),
      child: Semantics(
        key: const Key('active-order-banner'),
        button: true,
        label: label,
        onTap: open,
        excludeSemantics: true,
        child: Material(
          color: qgo.onCobalt.withValues(alpha: 0.12),
          borderRadius: const BorderRadius.all(Radius.circular(Radii.md)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: open,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: TapTarget.min),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Gap.lg,
                  vertical: Gap.md,
                ),
                child: stack
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          labels,
                          const SizedBox(height: Gap.xs),
                          clock,
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(child: labels),
                          const SizedBox(width: Gap.md),
                          clock,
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
