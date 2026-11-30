import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../orders/domain/order.dart';
import '../../../orders/domain/order_status.dart';
import '../../data/staff_repository.dart';
import '../../domain/staff_errors.dart';
import 'order_action_button.dart';

/// Asks before a late pickup is marked as not collected. Pops with `true`
/// when staff confirm.
class NoShowDialog extends StatelessWidget {
  const NoShowDialog({super.key, required this.displayNumber});

  /// "#A042".
  final String displayNumber;

  @override
  Widget build(BuildContext context) {
    final danger = context.tone(StatusTone.danger);
    return AlertDialog(
      title: Text('Mark $displayNumber as not collected?'),
      content: const Text(
        'The student didn’t pick it up. This can’t be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Keep waiting'),
        ),
        FilledButton(
          key: const Key('confirm-no-show'),
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: danger.container,
            foregroundColor: danger.onContainer,
          ),
          child: const Text('Mark no-show'),
        ),
      ],
    );
  }
}

/// The 64dp danger-outlined "No-show" button for a late pickup. Confirms,
/// then sets the order to no-show; failures show in a SnackBar.
///
/// Like [OrderActionButton], it stays disabled after a success until the
/// live board shows the new status (or [kActionSettleTimeout] passes).
class NoShowButton extends ConsumerStatefulWidget {
  const NoShowButton({super.key, required this.order, this.label = 'No-show'});

  final Order order;
  final String label;

  @override
  ConsumerState<NoShowButton> createState() => _NoShowButtonState();
}

class _NoShowButtonState extends ConsumerState<NoShowButton> {
  bool _busy = false;
  Timer? _settle;

  @override
  void didUpdateWidget(NoShowButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.status != widget.order.status) {
      _settle?.cancel();
      _busy = false;
    }
  }

  @override
  void dispose() {
    _settle?.cancel();
    super.dispose();
  }

  Future<void> _run() async {
    if (_busy) return;
    final order = widget.order;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => NoShowDialog(displayNumber: order.displayNumber),
    );
    if (confirmed != true || !mounted || _busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(staffRepositoryProvider)
          .setStatus(order.id, OrderStatus.noShow);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('${order.displayNumber} marked as not collected.'),
          ),
        );
      if (!mounted) return;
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
    final danger = context.tone(StatusTone.danger);
    final textStyle = Theme.of(context).textTheme.titleMedium;
    return OutlinedButton.icon(
      key: ValueKey('no-show-${widget.order.id}'),
      onPressed: _busy ? null : _run,
      style: OutlinedButton.styleFrom(
        foregroundColor: danger.base,
        side: BorderSide(
          color: _busy ? danger.base.withAlpha(97) : danger.base,
        ),
        minimumSize: const Size.fromHeight(TapTarget.staff),
        textStyle: textStyle?.copyWith(fontWeight: FontWeight.w700),
      ),
      icon: const Icon(PhosphorIconsRegular.userMinus),
      label: Text(widget.label),
    );
  }
}
