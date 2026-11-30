import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/qgo_colors.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/cobalt_top.dart';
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
import 'widgets/board_banners.dart';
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
///
/// A cobalt top (serif number, status, customer, pickup time) over a white
/// sheet with the items, payment, the actions and the delay pills.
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

    final reconnecting = ordersValue.hasError && ordersValue.hasValue;
    final page = Theme.of(context).colorScheme.surface;

    if (order != null) {
      return Scaffold(
        backgroundColor: page,
        body: _Details(
          order: order,
          now: now,
          working: _working,
          reconnecting: reconnecting,
          onDelay: (minutes) => _delay(order, minutes),
          onCancel: () => _cancel(order),
        ),
      );
    }

    final Widget body;
    if (!ordersValue.hasValue) {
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
      backgroundColor: page,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StaffCobaltTop(
            sheetColor: page,
            child: Semantics(
              header: true,
              child: Text(
                'Order',
                style: Theme.of(context).textTheme.displaySmall
                    ?.copyWith(color: context.qgo.onCobalt),
              ),
            ),
          ),
          if (reconnecting) const ReconnectingBanner(),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// The cobalt top: serif number and status, then who and when.
class _DetailTop extends StatelessWidget {
  const _DetailTop({required this.order, required this.now});

  final Order order;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final qgo = context.qgo;
    final customer = order.customerName?.trim() ?? '';
    final cancelReason = order.cancelReason?.trim() ?? '';
    final isLate = isLatePickup(order, now);
    final soft = qgo.onCobalt.withValues(alpha: 0.85);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
                fontSize: 44,
                color: qgo.onCobalt,
              ),
            ),
            OrderStatusChip(status: order.status),
          ],
        ),
        if (customer.isNotEmpty) ...[
          const SizedBox(height: Gap.xs),
          Text(
            customer,
            style: theme.textTheme.titleLarge?.copyWith(color: qgo.onCobalt),
          ),
        ],
        const SizedBox(height: Gap.md),
        Wrap(
          spacing: Gap.sm,
          runSpacing: Gap.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Pickup ${formatClock(order.readyBy)}',
              style: theme.textTheme.titleMedium?.copyWith(color: qgo.onCobalt),
            ),
            if (isLate)
              LatePickupChip(order: order, now: now)
            else if (order.status.isActive)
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
            style: theme.textTheme.bodyLarge?.copyWith(color: soft),
          ),
        ],
      ],
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({
    required this.order,
    required this.now,
    required this.working,
    required this.reconnecting,
    required this.onDelay,
    required this.onCancel,
  });

  final Order order;
  final DateTime now;
  final bool working;
  final bool reconnecting;
  final ValueChanged<int> onDelay;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final qgo = context.qgo;
    final muted = qgo.mute;
    final danger = context.tone(StatusTone.danger);
    final note = order.note?.trim() ?? '';
    final active = order.status.isActive;
    final canDelay = _delayable.contains(order.status) && !working;
    final canCancel = order.status.canTransitionTo(OrderStatus.cancelled);
    final canNoShow = canMarkNoShow(order, now);
    final staffText = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );

    final sheet = <Widget>[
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
      const SizedBox(height: Gap.lg),
      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.lg,
          vertical: Gap.md,
        ),
        decoration: BoxDecoration(
          color: qgo.surfaceSoft,
          borderRadius: const BorderRadius.all(Radius.circular(Radii.md)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _LabelledValue(
              label: Text(
                'Payment',
                style: theme.textTheme.bodyLarge?.copyWith(color: muted),
              ),
              value: Text(
                order.paymentMethod.label,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: Gap.xs),
            _LabelledValue(
              label: Text(
                'Total',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: scheme.onSurface,
                ),
              ),
              value: Text(
                formatBaht(order.totalCents),
                style: theme.textTheme.titleLarge?.copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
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
                child: FilledButton(
                  key: ValueKey('delay-$minutes'),
                  onPressed: canDelay ? () => onDelay(minutes) : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: qgo.surfaceSoft,
                    foregroundColor: scheme.onSurface,
                    minimumSize: const Size.fromHeight(TapTarget.staff),
                    padding: const EdgeInsets.symmetric(horizontal: Gap.sm),
                    textStyle: staffText,
                  ),
                  child: Text('+$minutes min', textAlign: TextAlign.center),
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
        const SizedBox(height: Gap.xl),
        FilledButton.icon(
          key: const Key('cancel-order'),
          onPressed: working ? null : onCancel,
          style: FilledButton.styleFrom(
            backgroundColor: danger.container,
            foregroundColor: danger.onContainer,
            minimumSize: const Size.fromHeight(TapTarget.staff),
            textStyle: staffText,
          ),
          icon: const Icon(PhosphorIconsRegular.xCircle),
          label: const Text('Cancel order'),
        ),
      ],
    ];

    final header = StaffCobaltTop(
      sheetColor: scheme.surface,
      child: _DetailTop(order: order, now: now),
    );
    final pinned = pinCobaltTop(context);
    // The cobalt top stays put and the sheet scrolls under it; with large
    // text it scrolls away too, so it never squeezes the actions.
    final list = ListView(
      padding: EdgeInsets.only(
        bottom: Gap.xl + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        if (!pinned) header,
        if (reconnecting) const ReconnectingBanner(),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.screen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: sheet,
              ),
            ),
          ),
        ),
      ],
    );
    if (!pinned) return list;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        Expanded(child: list),
      ],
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
