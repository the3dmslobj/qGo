import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/tokens.dart';
import '../../domain/order.dart';
import '../reorder_flow.dart';

/// "Reorder" on a past order card. Shows progress while the order and menu
/// are fetched, and ignores taps until the whole flow (dialogs included) is
/// done.
class OrderHistoryReorderButton extends ConsumerStatefulWidget {
  const OrderHistoryReorderButton({super.key, required this.order});

  final Order order;

  @override
  ConsumerState<OrderHistoryReorderButton> createState() =>
      _OrderHistoryReorderButtonState();
}

class _OrderHistoryReorderButtonState
    extends ConsumerState<OrderHistoryReorderButton> {
  /// The flow is running: taps are ignored.
  bool _busy = false;

  /// Waiting on the network: the spinner shows.
  bool _fetching = false;

  Future<void> _reorder() async {
    setState(() => _busy = _fetching = true);
    try {
      await reorder(
        context,
        ref,
        widget.order,
        onFetched: () {
          if (mounted) setState(() => _fetching = false);
        },
      );
    } finally {
      if (mounted) setState(() => _busy = _fetching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonalIcon(
      onPressed: _busy ? null : _reorder,
      style: FilledButton.styleFrom(
        minimumSize: const Size(TapTarget.min, TapTarget.min),
      ),
      icon: _fetching
          ? Semantics(
              label: 'Loading',
              child: const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : const Icon(PhosphorIconsRegular.arrowCounterClockwise),
      label: const Text('Reorder'),
    );
  }
}
