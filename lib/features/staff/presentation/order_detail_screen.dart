import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/tone_chip.dart';
import '../../orders/domain/late_pickup.dart';
import '../../orders/domain/order.dart';
import '../../orders/domain/order_status.dart';
import '../../orders/presentation/widgets/order_status_chip.dart';
import '../data/staff_repository.dart';
import '../domain/staff_errors.dart';
import 'staff_providers.dart';
import '../../../core/widgets/reconnecting_banner.dart';
import 'widgets/cancel_order_dialog.dart';
import 'widgets/no_show_button.dart';
import 'widgets/order_action_button.dart';
import 'widgets/order_parts.dart';

/// The delays staff can add, in minutes.
const kDelayChoices = [5, 10, 15];

/// Statuses that can still be delayed: the food isn't ready yet.
const _delayable = {
  OrderStatus.placed,
  OrderStatus.accepted,
  OrderStatus.preparing,
};

/// Why "Mark as no-show" isn't offered yet for a ready order, e.g.
/// "You can mark a no-show 15 minutes after it was ready (in 4 min)."
String _noShowHint(Order order, DateTime now) {
  final base =
      'You can mark a no-show ${kLatePickupAfter.inMinutes} minutes '
      'after it was ready';
  final readyAt = order.readyAt;
  if (readyAt == null) return '$base.';
  final left = readyAt.add(kLatePickupAfter).difference(now);
  final minutes = (left.inSeconds / 60).ceil().clamp(1, 1 << 20);
  return '$base (in $minutes min).';
}

/// One order in full, with delay and cancel on top of the board's one-tap
/// next step. Reads from the live board, so it updates in place.
class StaffOrderDetailScreen extends ConsumerStatefulWidget {
  const StaffOrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<StaffOrderDetailScreen> createState() =>
      _StaffOrderDetailScreenState();
}

class _StaffOrderDetailScreenState
    extends ConsumerState<StaffOrderDetailScreen> {
  /// A delay or cancel request is running.
  bool _working = false;

  void _show(ScaffoldMessengerState messenger, String message) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _delay(Order order, int minutes) async {
    setState(() => _working = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(staffRepositoryProvider).delay(order.id, minutes);
      _show(
        messenger,
        'Delayed by $minutes min. The student will see the new time.',
      );
    } catch (e) {
      _show(messenger, staffErrorMessage(e));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _cancel(Order order) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) =>
          CancelOrderDialog(displayNumber: order.displayNumber),
    );
    if (reason == null || !mounted) return;
    setState(() => _working = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(staffRepositoryProvider)
          .setStatus(order.id, OrderStatus.cancelled, reason: reason);
      _show(messenger, '${order.displayNumber} cancelled.');
    } catch (e) {
      _show(messenger, staffErrorMessage(e));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _backToBoard() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.staffBoard);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordersValue = ref.watch(stallOrdersProvider);
    final order = ref.watch(stallOrderProvider(widget.orderId));
    final now = ref.watch(clockProvider).value ?? DateTime.now();

    final Widget body;
    if (order != null) {
      body = _Details(
        order: order,
        now: now,
        working: _working,
        onDelay: (minutes) => _delay(order, minutes),
        onCancel: () => _cancel(order),
      );
    } else if (!ordersValue.hasValue) {
      body = ordersValue.hasError
          ? ErrorState(
              error: ordersValue.error!,
              onRetry: () => ref.invalidate(stallOrdersProvider),
            )
          : const LoadingView(label: 'Loading order');
    } else {
      body = EmptyState(
        icon: PhosphorIconsRegular.receipt,
        title: 'This order isn’t on your board any more',
        action: FilledButton(
          onPressed: _backToBoard,
          child: const Text('Back to board'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(order?.displayNumber ?? 'Order')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ordersValue.hasError && ordersValue.hasValue)
            const ReconnectingBanner(),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({
    required this.order,
    required this.now,
    required this.working,
    required this.onDelay,
    required this.onCancel,
  });

  final Order order;
  final DateTime now;
  final bool working;
  final ValueChanged<int> onDelay;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final danger = context.tone(StatusTone.danger);
    final customer = order.customerName?.trim() ?? '';
    final note = order.note?.trim() ?? '';
    final cancelReason = order.cancelReason?.trim() ?? '';
    final active = order.status.isActive;
    final canDelay = _delayable.contains(order.status) && !working;
    final canCancel = order.status.canTransitionTo(OrderStatus.cancelled);
    final isLate = isLatePickup(order, now);
    final canNoShow = canMarkNoShow(order, now);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Gap.screen,
            Gap.lg,
            Gap.screen,
            Gap.xl,
          ),
          children: [
            // With large text the status moves under the number rather than
            // squeezing it onto two lines.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Gap.sm,
              runSpacing: Gap.xs,
              children: [
                Text(
                  order.displayNumber,
                  semanticsLabel: 'Order ${order.orderNo}',
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                OrderStatusChip(status: order.status),
              ],
            ),
            if (customer.isNotEmpty)
              Text(customer, style: theme.textTheme.titleLarge),
            const SizedBox(height: Gap.md),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Pickup ${formatClock(order.readyBy)}',
                  style: theme.textTheme.titleMedium,
                ),
                if (isLate)
                  LatePickupChip(order: order, now: now)
                else if (active)
                  CountdownChip(readyBy: order.readyBy, now: now),
                if (order.delayMinutes > 0)
                  ToneChip(
                    label: 'Delayed by ${order.delayMinutes} min',
                    tone: StatusTone.warning,
                    icon: PhosphorIconsRegular.clockClockwise,
                  ),
              ],
            ),
            if (cancelReason.isNotEmpty) ...[
              const SizedBox(height: Gap.sm),
              Text(
                'Reason: $cancelReason',
                style: theme.textTheme.bodyLarge?.copyWith(color: muted),
              ),
            ],
            const SizedBox(height: Gap.xl),
            Semantics(
              header: true,
              child: Text('Items', style: theme.textTheme.titleMedium),
            ),
            const SizedBox(height: Gap.sm),
            OrderItemLines(orderId: order.id, showPrices: true),
            if (note.isNotEmpty) ...[
              const SizedBox(height: Gap.md),
              OrderNote(note: note),
            ],
            const Divider(height: Gap.xl),
            _LabelledValue(
              label: Text('Total', style: theme.textTheme.titleMedium),
              value: Text(
                formatBaht(order.totalCents),
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: Gap.xs),
            _LabelledValue(
              label: Text(
                'Payment',
                style: theme.textTheme.bodyLarge?.copyWith(color: muted),
              ),
              value: Text(
                order.paymentMethod.label,
                style: theme.textTheme.bodyLarge,
              ),
            ),
            const SizedBox(height: Gap.xl),
            OrderActionButton(order: order),
            if (canNoShow) ...[
              const SizedBox(height: Gap.sm),
              NoShowButton(order: order, label: 'Mark as no-show'),
            ] else if (order.status == OrderStatus.ready) ...[
              const SizedBox(height: Gap.sm),
              Text(
                _noShowHint(order, now),
                key: const Key('no-show-hint'),
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
            ],
            if (active) ...[
              const SizedBox(height: Gap.xl),
              Semantics(
                header: true,
                child: Text('Delay order', style: theme.textTheme.titleMedium),
              ),
              const SizedBox(height: Gap.sm),
              Row(
                children: [
                  for (final (i, minutes) in kDelayChoices.indexed) ...[
                    if (i > 0) const SizedBox(width: Gap.sm),
                    Expanded(
                      child: OutlinedButton(
                        key: ValueKey('delay-$minutes'),
                        onPressed: canDelay ? () => onDelay(minutes) : null,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(TapTarget.staff),
                          padding: const EdgeInsets.symmetric(
                            horizontal: Gap.sm,
                          ),
                          textStyle: theme.textTheme.titleMedium,
                        ),
                        child: Text('+$minutes min'),
                      ),
                    ),
                  ],
                ],
              ),
              if (!_delayable.contains(order.status)) ...[
                const SizedBox(height: Gap.xs),
                Text(
                  'Only orders still being made can be delayed.',
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
            ],
            if (canCancel) ...[
              const SizedBox(height: Gap.lg),
              TextButton.icon(
                key: const Key('cancel-order'),
                onPressed: working ? null : onCancel,
                style: TextButton.styleFrom(
                  foregroundColor: danger.base,
                  minimumSize: const Size.fromHeight(TapTarget.staff),
                ),
                icon: const Icon(PhosphorIconsRegular.xCircle),
                label: const Text('Cancel order'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Total ........ ฿90.00": label at the start, value at the end. With large
/// text the value drops to its own line instead of overflowing; a price is
/// never squeezed or cut.
class _LabelledValue extends StatelessWidget {
  const _LabelledValue({required this.label, required this.value});

  final Widget label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Gap.md,
      children: [label, value],
    );
  }
}
