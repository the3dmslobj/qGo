import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/qgo_colors.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/action_tile.dart';
import '../../../core/widgets/cobalt_top.dart';
import '../../../core/widgets/kicker.dart';
import '../../../core/widgets/reconnecting_banner.dart';
import '../../../core/widgets/reconnecting_body.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/tone_chip.dart';
import '../data/order_repository.dart';
import '../domain/late_pickup.dart';
import '../domain/order.dart';
import '../domain/order_errors.dart';
import '../domain/order_status.dart';
import '../domain/tracker.dart';
import 'order_providers.dart';
import 'reorder_flow.dart';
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
/// A cobalt top carries the status, the big ready time and a three-part
/// progress bar; the white sheet below holds the actions, the pickup QR code
/// and the items.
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

  /// Marks the QR card so "Show QR" can scroll to it.
  final _qrKey = GlobalKey(debugLabel: 'tracker-qr');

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
    final close = IconButton(
      icon: const Icon(PhosphorIconsRegular.x),
      tooltip: 'Close',
      color: context.qgo.onCobalt,
      onPressed: () => context.go(Routes.studentHome),
    );

    final order = live.value;
    if (order != null) {
      final details = ref.watch(orderProvider(widget.orderId));
      final fetched = details.value;
      final merged = fetched == null
          ? order
          : order.copyWith(items: fetched.items, stallName: fetched.stallName);
      final now = ref.watch(clockProvider).value ?? DateTime.now();
      return CobaltTopScaffold(
        showBack: false,
        actions: [close],
        top: _Centered(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (live.isReconnecting) ...[
                const ClipRRect(
                  borderRadius: Radii.chip,
                  child: ReconnectingBanner(),
                ),
                const SizedBox(height: Gap.lg),
              ],
              _TrackerTop(order: merged, now: now),
            ],
          ),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: _Centered(
              child: _TrackerSheet(
                order: merged,
                details: details,
                now: now,
                qrKey: _qrKey,
                onRetryDetails: () =>
                    ref.invalidate(orderProvider(widget.orderId)),
              ),
            ),
          ),
        ],
      );
    }

    final Widget body;
    if (live.hasValue) {
      body = EmptyState(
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
    } else if (live.hasError) {
      body = ErrorState(error: live.error!, onRetry: _retry);
    } else {
      body = const LoadingView(label: 'Loading your order');
    }
    return CobaltTopScaffold(
      showBack: false,
      actions: [close],
      top: Semantics(
        header: true,
        child: Text(
          'Your order',
          style: Theme.of(context).textTheme.headlineLarge
              ?.copyWith(color: context.qgo.onCobalt),
        ),
      ),
      slivers: [SliverFillRemaining(hasScrollBody: false, child: body)],
    );
  }
}

/// Keeps content to a readable width on tablets.
class _Centered extends StatelessWidget {
  const _Centered({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
      child: child,
    ),
  );
}

/// The cobalt top: stall and order number, then the big answer to "when is
/// my food ready?" (or what happened to it), then the progress bar.
class _TrackerTop extends StatelessWidget {
  const _TrackerTop({required this.order, required this.now});

  final Order order;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onCobalt = context.qgo.onCobalt;
    final soft = onCobalt.withValues(alpha: 0.82);
    final stallName = order.stallName ?? '';
    final readyBy = formatClock(order.readyBy);
    final late = isLatePickup(order, now);
    final progress = trackerProgress(order.status);
    final sub = theme.textTheme.bodyLarge?.copyWith(color: soft);
    final heading = theme.textTheme.displaySmall?.copyWith(color: onCobalt);

    final String kicker;
    final Widget main;
    String? line;
    switch (order.status) {
      case OrderStatus.placed || OrderStatus.accepted || OrderStatus.preparing:
        kicker = '${order.status.label} · ready at';
        main = Semantics(
          header: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              readyBy,
              key: const Key('tracker-ready-time'),
              semanticsLabel: 'Ready at $readyBy',
              style: theme.textTheme.displayLarge?.copyWith(
                color: onCobalt,
                fontSize: 64,
                height: 1,
              ),
            ),
          ),
        );
        line = studentCountdown(order, now);
      case OrderStatus.ready:
        kicker = 'Pick up now';
        main = _Heading(
          'Ready for pickup',
          key: const Key('tracker-ready-heading'),
          style: heading,
        );
        line = 'Head to the counter and show your QR code.';
      case OrderStatus.collected:
        kicker = 'Pickup · $readyBy';
        main = _Heading('Collected. Enjoy your meal!', style: heading);
      case OrderStatus.cancelled:
        final reason = order.cancelReason?.trim() ?? '';
        kicker = 'Pickup · ${formatClock(order.slotTime)}';
        main = _Heading('This order was cancelled', style: heading);
        line = reason.isEmpty ? null : reason;
      case OrderStatus.noShow:
        kicker = 'Pickup · $readyBy';
        main = _Heading('This order wasn’t collected', style: heading);
        line = 'It was ready at $readyBy.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: Kicker(stallName, color: soft)),
            const SizedBox(width: Gap.md),
            Text(
              order.displayNumber,
              semanticsLabel: 'Order ${order.orderNo}',
              style: theme.textTheme.headlineSmall?.copyWith(color: onCobalt),
            ),
          ],
        ),
        const SizedBox(height: Gap.xl),
        Wrap(
          spacing: Gap.sm,
          runSpacing: Gap.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // The heading below says the same thing to screen readers.
            ExcludeSemantics(child: Kicker(kicker, color: soft)),
            if (late)
              const ToneChip(
                key: Key('tracker-late-chip'),
                label: 'Late',
                tone: StatusTone.danger,
                icon: PhosphorIconsRegular.alarm,
              ),
          ],
        ),
        const SizedBox(height: Gap.sm),
        main,
        if (line != null) ...[
          const SizedBox(height: Gap.sm),
          Text(line, style: sub),
        ],
        if (progress != null) ...[
          const SizedBox(height: Gap.lg),
          TrackerStepper(status: order.status),
        ],
      ],
    );
  }
}

/// A big serif status line in the top, announced when it changes.
class _Heading extends StatelessWidget {
  const _Heading(this.text, {super.key, required this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    liveRegion: true,
    child: Text(text, style: style),
  );
}

/// The white sheet: notes, action tiles, QR code, items and total.
class _TrackerSheet extends StatelessWidget {
  const _TrackerSheet({
    required this.order,
    required this.details,
    required this.now,
    required this.qrKey,
    required this.onRetryDetails,
  });

  /// The live row with items and stall name merged in once they arrive.
  final Order order;

  /// The one-off fetch with items and stall name.
  final AsyncValue<Order> details;
  final DateTime now;
  final GlobalKey qrKey;
  final VoidCallback onRetryDetails;

  void _showQr(BuildContext context) {
    final target = qrKey.currentContext;
    if (target == null) return;
    final instant = MediaQuery.disableAnimationsOf(context);
    unawaited(
      Scrollable.ensureVisible(
        target,
        alignment: 0.1,
        duration: instant ? Duration.zero : const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final qgo = context.qgo;
    final status = order.status;
    final note = order.note?.trim() ?? '';
    final readyBy = formatClock(order.readyBy);
    final showsQr = _showsQr(order);
    final qrCard = KeyedSubtree(
      key: qrKey,
      child: OrderQrCard(order: order),
    );

    final tiles = <Widget>[
      if (showsQr)
        ActionTile(
          key: const Key('tracker-show-qr'),
          icon: PhosphorIconsRegular.qrCode,
          label: 'Show QR',
          onPressed: () => _showQr(context),
        ),
      if (status.studentCanCancel)
        _CancelOrderTile(key: const Key('tracker-cancel'), order: order),
      if (!status.isActive)
        _ReorderTile(key: const Key('tracker-reorder'), order: order),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Gap.screen,
        0,
        Gap.screen,
        Gap.xl + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (status.isActive &&
              status != OrderStatus.ready &&
              order.delayMinutes > 0) ...[
            _ToneNote(
              key: const Key('tracker-delay'),
              tone: StatusTone.warning,
              icon: PhosphorIconsRegular.clock,
              title:
                  'Delayed by ${order.delayMinutes} min. '
                  'New time $readyBy.',
            ),
            const SizedBox(height: Gap.md),
          ],
          if (isLatePickup(order, now)) ...[
            _ToneNote(
              key: const Key('tracker-late'),
              tone: StatusTone.danger,
              icon: PhosphorIconsRegular.alarm,
              title:
                  'Your order has been waiting '
                  '${minutesWaiting(order, now)} min. Please collect it '
                  'soon — the stall may mark it as not collected.',
            ),
            const SizedBox(height: Gap.md),
          ],
          if (tiles.isNotEmpty) ...[
            _TileRow(tiles: tiles),
            const SizedBox(height: Gap.xl),
          ],
          // Ready: the code is what matters now, so it comes first.
          if (showsQr && status == OrderStatus.ready) ...[
            qrCard,
            const SizedBox(height: Gap.xl),
          ],
          Semantics(
            header: true,
            child: Text('Your order', style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: Gap.xs),
          ..._items(context),
          if (note.isNotEmpty) ...[
            const SizedBox(height: Gap.sm),
            Text(
              'Note: $note',
              style: theme.textTheme.bodyMedium?.copyWith(color: qgo.mute),
            ),
          ],
          const SizedBox(height: Gap.sm),
          Divider(height: Gap.lg, color: qgo.line),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total', style: theme.textTheme.titleMedium),
                    Text(
                      order.paymentMethod.label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: qgo.mute,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Gap.md),
              Text(
                formatBaht(order.totalCents),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          // Not ready yet: the code waits below the order, one tap away.
          if (showsQr && status != OrderStatus.ready) ...[
            const SizedBox(height: Gap.xl),
            qrCard,
          ],
          const SizedBox(height: Gap.xl),
          OutlinedButton(
            onPressed: () => context.go(Routes.studentHome),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: const Text('Back to stalls'),
          ),
        ],
      ),
    );
  }

  List<Widget> _items(BuildContext context) {
    final theme = Theme.of(context);
    final qgo = context.qgo;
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
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Gap.sm),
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
        ),
      ];
    }
    final items = order.items;
    return [
      for (var i = 0; i < items.length; i++)
        DecoratedBox(
          decoration: BoxDecoration(
            border: i == items.length - 1
                ? null
                : Border(bottom: BorderSide(color: qgo.line)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Gap.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    '${items[i].quantity} × ${items[i].name}',
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
                const SizedBox(width: Gap.md),
                Text(
                  formatBaht(items[i].totalCents),
                  textAlign: TextAlign.end,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
  }
}

/// Up to three action tiles in a row of equal thirds, all the same height.
class _TileRow extends StatelessWidget {
  const _TileRow({required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    const columns = 3;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < columns; i++) ...[
            if (i > 0) const SizedBox(width: Gap.sm),
            Expanded(child: i < tiles.length ? tiles[i] : const SizedBox()),
          ],
        ],
      ),
    );
  }
}

/// "Reorder" on a finished order: the same flow as the Orders tab. Taps are
/// ignored until the flow (dialogs included) is done.
class _ReorderTile extends ConsumerStatefulWidget {
  const _ReorderTile({super.key, required this.order});

  final Order order;

  @override
  ConsumerState<_ReorderTile> createState() => _ReorderTileState();
}

class _ReorderTileState extends ConsumerState<_ReorderTile> {
  bool _busy = false;

  Future<void> _reorder() async {
    setState(() => _busy = true);
    try {
      await reorder(context, ref, widget.order);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ActionTile(
    icon: PhosphorIconsRegular.arrowCounterClockwise,
    label: 'Reorder',
    onPressed: _busy ? null : _reorder,
  );
}

/// "Cancel", shown only while the stall hasn't accepted the order yet.
///
/// Asks first, then calls `cancel_order()`, which gives the slot place back.
/// The live stream then shows the cancelled state and this tile goes away.
/// If the stall accepted in the meantime, the server refuses and its reason
/// is shown instead.
class _CancelOrderTile extends ConsumerStatefulWidget {
  const _CancelOrderTile({super.key, required this.order});

  final Order order;

  @override
  ConsumerState<_CancelOrderTile> createState() => _CancelOrderTileState();
}

class _CancelOrderTileState extends ConsumerState<_CancelOrderTile> {
  bool _cancelling = false;

  Future<void> _cancel() async {
    final order = widget.order;
    // Captured up front: if the status changes while the dialog is open, this
    // tile is removed, but the answer still goes through and is reported.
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
  Widget build(BuildContext context) => ActionTile(
    icon: PhosphorIconsRegular.x,
    label: 'Cancel',
    danger: true,
    onPressed: _cancelling ? null : _cancel,
  );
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
  });

  final StatusTone tone;
  final IconData icon;
  final String title;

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
            ExcludeSemantics(
              child: Icon(icon, size: 20, color: colors.onContainer),
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Text(
                title,
                style: textTheme.titleSmall?.copyWith(
                  color: colors.onContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
