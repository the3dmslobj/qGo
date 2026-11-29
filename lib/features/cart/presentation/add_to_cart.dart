import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../stalls/domain/menu_item.dart';
import 'cart_providers.dart';

/// Adds one [item] to the cart. If the cart holds another stall's items,
/// asks before clearing it (one stall per cart).
Future<void> addToCart(
  BuildContext context,
  WidgetRef ref,
  MenuItem item, {
  required String stallName,
}) async {
  final controller = ref.read(cartControllerProvider.notifier);
  final cart = ref.read(cartControllerProvider);
  if (!cart.needsNewCartFor(item.stallId)) {
    controller.add(item, stallName: stallName);
    return;
  }

  final other = cart.stallName ?? 'other';
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Start a new cart?'),
      content: Text('Your $other cart will be cleared.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Keep cart'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Start new cart'),
        ),
      ],
    ),
  );
  if (ok ?? false) controller.startNewWith(item, stallName: stallName);
}
