import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/tone_chip.dart';
import '../../../core/widgets/reconnecting_body.dart';
import '../data/order_repository.dart';
import '../domain/late_pickup.dart';
import '../domain/order.dart';
import '../domain/order_errors.dart';
import '../domain/order_status.dart';
import '../domain/tracker.dart';
import 'order_providers.dart';
import 'widgets/order_qr_card.dart';
import 'widgets/tracker_stepper.dart';

/// Turns the "keep the screen on" lock on or off.
typedef WakelockSetter = Future<void> Function(bool on);

Future<void> _wakelockPlus(bool on) =>
    on ? WakelockPlus.enable() : WakelockPlus.disable();

/// The QR code is on screen only while the order can still be picked up.
bool _showsQr(Order? order) => order != null && order.status.isActive;

/// Live order tracker: where the order is (Received → Preparing → Ready),
/// when it will be ready, and the pickup QR code.
///
/// Status and timing come from the live order row; items and stall name are
/// fetched once and merged in. The screen stays awake while the QR code is
/// showing, so it doesn't dim in the queue.
class OrderTrackerScreen extends ConsumerStatefulWidget {
  const OrderTrackerScreen({
    super.key,
    required this.orderId,
    @visibleForTesting this.setWakelock,
  });

  final String orderId;

  /// Replaces [WakelockPlus] in tests. Failures are ignored either way.
  final WakelockSetter? setWakelock;

  @override
  ConsumerState<OrderTrackerScreen> createState() => _OrderTrackerScreenState();
}

class _OrderTrackerScreenState extends ConsumerState<OrderTrackerScreen> {
  bool _awake = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual<AsyncValue<Order?>>(
      liveOrderProvider(widget.orderId),
      (_, next) => _keepAwake(_showsQr(next.value)),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _keepAwake(false);
    super.dispose();
  }

  void _keepAwake(bool on) {
    if (on == _awake) return;
    _awake = on;
    unawaited(_setWakelock(on));
  }

  Future<void> _setWakelock(bool on) async {
    try {
      await (widget.setWakelock ?? _wakelockPlus)(on);
    } on Object {
      // Unsupported platform or no plugin (tests): the screen just dims.
    }
  }

  void _retry() {
    ref
      ..invalidate(liveOrderProvider(widget.orderId))
      ..invalidate(orderProvider(widget.orderId));
  }

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(liveOrderProvider(widget.orderId));

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(PhosphorIconsRegular.x),
          tooltip: 'Close',
          onPressed: () => context.go(Routes.studentHome),
        ),
        title: const Text('Your order'),
      ),
      body: ReconnectingBody(
        reconnecting: live.isReconnecting,
        child: _body(live),
      ),
    );
  }

  Widget _body(AsyncValue<Order?> live) {
    if (live.hasValue) {
      final order = live.requireValue;
      if (order == null) {
        return EmptyState(
          icon: PhosphorIconsRegular.magnifyingGlass,
          title: 'We couldn’t find this order',
          message:
              'It may have been removed, or it belongs to another '
              'account.',
          action: FilledButton(
            onPressed: () => context.go(Routes.studentHome),
            child: const Text('Back to stalls'),
          ),
        );
      }
      return _Tracker(
        order: order,
        details: ref.watch(orderProvider(widget.orderId)),
        now: ref.watch(clockProvider).value ?? DateTime.now(),
        onRetryDetails: () => ref.invalidate(orderProvider(widget.orderId)),
      );
    }
    if (live.hasError) return ErrorState(error: live.error!, onRetry: _retry);
    return const LoadingView(label: 'Loading your order');
  }
}

class _Tracker extends StatelessWidget {
  const _Tracker({
    required this.order,
    required this.details,
    required this.now,
    required this.onRetryDetails,
  });

  /// The live row, without items.
  final Order order;

  /// The one-off fetch with items and stall name.
  final AsyncValue<Order> details;
  final DateTime now;
  final VoidCallback onRetryDetails;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final fetched = details.value;
    final merged = fetched == null
        ? order
        : order.copyWith(items: fetched.items, stallName: fetched.stallName);
    final note = merged.note?.trim() ?? '';
    final stallName = merged.stallName ?? '';
    final progress = trackerProgress(merged.status);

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
            if (progress != null) ...[
              TrackerStepper(status: merged.status),
              const SizedBox(height: Gap.xl),
            ],
            _StatusHero(order: merged, now: now),
            if (_showsQr(merged)) ...[
              const SizedBox(height: Gap.xl),
              OrderQrCard(order: merged),
            ],
            if (merged.status.studentCanCancel) ...[
              const SizedBox(height: Gap.sm),
              _CancelOrderButton(
                key: const Key('tracker-cancel'),
                order: merged,
              ),
            ],
            const SizedBox(height: Gap.lg),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              children: [
                ToneChip(
                  label: merged.paymentMethod.label,
                  tone: StatusTone.info,
                  icon: PhosphorIconsRegular.money,
                ),
              ],
            ),
            const SizedBox(height: Gap.xl),
            Semantics(
              header: true,
              child: Text('Your items', style: theme.textTheme.titleMedium),
            ),
            if (stallName.isNotEmpty)
              Text(
                stallName,
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
            const SizedBox(height: Gap.sm),
            ..._items(context, merged),
            if (note.isNotEmpty) ...[
              const SizedBox(height: Gap.sm),
              Text(
                'Note: $note',
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
            ],
            const Divider(height: Gap.xl),
            Row(
              children: [
                Expanded(
                  child: Text('Total', style: theme.textTheme.titleMedium),
                ),
                Text(
                  formatBaht(merged.totalCents),
                  style: theme.textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: Gap.xl),
            FilledButton(
              onPressed: () => context.go(Routes.studentHome),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              child: const Text('Back to stalls'),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _items(BuildContext context, Order merged) {
    final theme = Theme.of(context);
    if (!details.hasValue) {
      if (details.hasError) {
        return [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Couldn’t load your items',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              TextButton(
                onPressed: onRetryDetails,
                child: const Text('Try again'),
              ),
            ],
          ),
        ];
      }
      return [
        Semantics(
          label: 'Loading your items',
          child: ExcludeSemantics(
            child: Row(
              children: [
                const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Text(
                    'Loading your items',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
      ];
    }
    return [
      for (final item in merged.items)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: Gap.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '${item.quantity} × ${item.name}',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              const SizedBox(width: Gap.md),
              Text(
                formatBaht(item.totalCents),
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ),
        ),
    ];
  }
}

/// The big answer to "when is my food ready?", or what happened to it.
class _StatusHero extends StatelessWidget {
  const _StatusHero({required this.order, required this.now});

  final Order order;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final readyBy = formatClock(order.readyBy);
    final heading = theme.textTheme.headlineLarge?.copyWith(
      fontWeight: FontWeight.w800,
    );
    final sub = theme.textTheme.titleMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final orderLine = Text(
      'Order ${order.displayNumber}',
      textAlign: TextAlign.center,
      style: sub,
    );

    switch (order.status) {
      case OrderStatus.placed || OrderStatus.accepted || OrderStatus.preparing:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Ready at $readyBy',
                textAlign: TextAlign.center,
                style: heading?.copyWith(color: scheme.onSurface),
              ),
            ),
            const SizedBox(height: Gap.xs),
            Text(
              studentCountdown(order, now),
              textAlign: TextAlign.center,
              style: sub,
            ),
            if (order.delayMinutes > 0) ...[
              const SizedBox(height: Gap.md),
              _ToneNote(
                key: const Key('tracker-delay'),
                tone: StatusTone.warning,
                icon: PhosphorIconsRegular.clock,
                title:
                    'Delayed by ${order.delayMinutes} min. '
                    'New time $readyBy.',
              ),
            ],
          ],
        );
      case OrderStatus.ready:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Ready for pickup',
                key: const Key('tracker-ready-heading'),
                textAlign: TextAlign.center,
                style: heading?.copyWith(
                  color: context.tone(StatusTone.success).base,
                ),
              ),
            ),
            const SizedBox(height: Gap.xs),
            Text(
              'Head to the counter and show your QR code.',
              textAlign: TextAlign.center,
              style: sub,
            ),
            if (isLatePickup(order, now)) ...[
              const SizedBox(height: Gap.md),
              _ToneNote(
                key: const Key('tracker-late'),
                tone: StatusTone.danger,
                icon: PhosphorIconsRegular.alarm,
                title:
                    'Your order has been waiting '
                    '${minutesWaiting(order, now)} min. Please collect it '
                    'soon — the stall may mark it as not collected.',
              ),
            ],
          ],
        );
      case OrderStatus.collected:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _ToneNote(
              tone: StatusTone.success,
              icon: PhosphorIconsRegular.checks,
              title: 'Collected. Enjoy your meal!',
            ),
            const SizedBox(height: Gap.md),
            orderLine,
          ],
        );
      case OrderStatus.cancelled:
        final reason = order.cancelReason?.trim() ?? '';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ToneNote(
              tone: StatusTone.danger,
              icon: PhosphorIconsRegular.xCircle,
              title: 'This order was cancelled',
              message: reason.isEmpty ? null : reason,
            ),
            const SizedBox(height: Gap.md),
            orderLine,
          ],
        );
      case OrderStatus.noShow:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ToneNote(
              tone: StatusTone.danger,
              icon: PhosphorIconsRegular.userMinus,
              title: 'This order wasn’t collected',
              message: 'It was ready at $readyBy.',
            ),
            const SizedBox(height: Gap.md),
            orderLine,
          ],
        );
    }
  }
}

/// "Cancel order", shown only while the stall hasn't accepted the order yet.
///
/// Asks first, then calls `cancel_order()`, which gives the slot place back.
/// The live stream then shows the cancelled state and this button goes away.
/// If the stall accepted in the meantime, the server refuses and its reason
/// is shown instead.
class _CancelOrderButton extends ConsumerStatefulWidget {
  const _CancelOrderButton({super.key, required this.order});

  final Order order;

  @override
  ConsumerState<_CancelOrderButton> createState() => _CancelOrderButtonState();
}

class _CancelOrderButtonState extends ConsumerState<_CancelOrderButton> {
  bool _cancelling = false;

  Future<void> _cancel() async {
    final order = widget.order;
    // Captured up front: if the status changes while the dialog is open, this
    // button is removed, but the answer still goes through and is reported.
    final repo = ref.read(orderRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _ConfirmCancelDialog(order: order),
    );
    if (confirmed != true) return;

    if (mounted) setState(() => _cancelling = true);
    String message;
    try {
      await repo.cancel(order.id);
      // Stays disabled until the live row turns cancelled and hides it.
      message = 'Order ${order.displayNumber} cancelled.';
    } on Object catch (e) {
      message = cancelOrderErrorMessage(e);
      if (mounted) setState(() => _cancelling = false);
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final danger = context.tone(StatusTone.danger).base;
    return Center(
      child: TextButton.icon(
        onPressed: _cancelling ? null : _cancel,
        style: TextButton.styleFrom(
          foregroundColor: danger,
          minimumSize: const Size(TapTarget.min, TapTarget.min),
        ),
        icon: const Icon(PhosphorIconsRegular.x),
        label: const Text('Cancel order'),
      ),
    );
  }
}

class _ConfirmCancelDialog extends StatelessWidget {
  const _ConfirmCancelDialog({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Cancel order ${order.displayNumber}?'),
      content: const Text('Your pickup time will be released.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Keep order'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(
            foregroundColor: context.tone(StatusTone.danger).base,
          ),
          child: const Text('Cancel order'),
        ),
      ],
    );
  }
}

/// A tinted note in one of the shared tones, announced when it appears.
class _ToneNote extends StatelessWidget {
  const _ToneNote({
    super.key,
    required this.tone,
    required this.icon,
    required this.title,
    this.message,
  });

  final StatusTone tone;
  final IconData icon;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final colors = context.tone(tone);
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(Gap.md),
        decoration: BoxDecoration(
          color: colors.container,
          borderRadius: const BorderRadius.all(Radius.circular(Radii.md)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(child: Icon(icon, color: colors.onContainer)),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.onContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: Gap.xs),
                    Text(
                      message!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onContainer,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
