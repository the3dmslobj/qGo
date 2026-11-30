import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/qgo_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../orders/domain/order.dart';
import '../../../orders/domain/order_status.dart';
import '../../data/staff_repository.dart';
import '../../domain/board.dart';
import '../../domain/staff_errors.dart';

/// How long the button stays disabled after a successful step while it
/// waits for the live board to show the new status.
const kActionSettleTimeout = Duration(seconds: 4);

/// The big one-tap "Accept" / "Start preparing" / "Mark ready" /
/// "Hand over" button, used on board cards and the order detail screen.
///
/// A 64dp pill: cobalt, or ink for the final "Hand over".
///
/// A successful step gives a light selection click, so staff feel it
/// landed without looking. Renders nothing once the order has no next step.
class OrderActionButton extends ConsumerStatefulWidget {
  const OrderActionButton({super.key, required this.order});

  final Order order;

  @override
  ConsumerState<OrderActionButton> createState() => _OrderActionButtonState();
}

class _OrderActionButtonState extends ConsumerState<OrderActionButton> {
  bool _busy = false;
  Timer? _settle;

  @override
  void didUpdateWidget(OrderActionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.status != widget.order.status) {
      // The board caught up: the next step is ready to tap.
      _settle?.cancel();
      _busy = false;
    }
  }

  @override
  void dispose() {
    _settle?.cancel();
    super.dispose();
  }

  Future<void> _run(BoardAction action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(staffRepositoryProvider)
          .setStatus(widget.order.id, action.to);
      unawaited(HapticFeedback.selectionClick());
      if (!mounted) return;
      // Stay disabled until the live update arrives (didUpdateWidget), so a
      // second tap can't hit an already-moved order. Give up after a while
      // in case the update never comes.
      _settle?.cancel();
      _settle = Timer(kActionSettleTimeout, () {
        if (mounted) setState(() => _busy = false);
      });
    } catch (e) {
      if (mounted) setState(() => _busy = false);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(staffErrorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final action = primaryAction(widget.order.status);
    if (action == null) return const SizedBox.shrink();
    final textStyle = Theme.of(context).textTheme.titleMedium;
    final qgo = context.qgo;
    // "Hand over" is the strong, final commit: ink rather than cobalt.
    final handOver = action.to == OrderStatus.collected;

    return FilledButton(
      key: ValueKey('action-${widget.order.id}'),
      onPressed: _busy ? null : () => _run(action),
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(TapTarget.staff),
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.xl,
          vertical: Gap.md,
        ),
        backgroundColor: handOver ? qgo.ink : null,
        foregroundColor: handOver ? qgo.onInk : null,
        textStyle: textStyle?.copyWith(fontWeight: FontWeight.w800),
      ),
      child: _busy
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                const SizedBox(width: Gap.md),
                Flexible(child: Text(action.label)),
              ],
            )
          : Text(action.label),
    );
  }
}
