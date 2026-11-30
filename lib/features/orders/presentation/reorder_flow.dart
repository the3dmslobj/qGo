import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../stalls/presentation/stall_providers.dart';
import '../domain/order.dart';
import '../domain/reorder.dart';
import 'order_providers.dart';

const kNothingToReorderMessage =
    'None of these dishes are available right now.';

/// "Reorder" on a past order: puts the dishes that are still on the menu
/// into the cart at today's prices and opens the cart.
///
/// Asks first when some dishes are missing or when it would replace a
/// non-empty cart. Failures are shown in a SnackBar. [onFetched] runs once
/// the order and menu are in, before any question is asked, so a caller can
/// stop its spinner while a dialog is up.
Future<void> reorder(
  BuildContext context,
  WidgetRef ref,
  Order order, {
  VoidCallback? onFetched,
}) async {
  final ReorderPlan plan;
  final String stallName;
  try {
    final full = await _readOnce(ref, orderProvider(order.id).future);
    if (!context.mounted) return;
    final menu = await _readOnce(ref, stallMenuProvider(order.stallId).future);
    if (!context.mounted) return;
    plan = planReorder(full, menu);
    stallName = _stallName(ref, order.stallId) ?? full.stallName ?? 'Stall';
  } on Object catch (e) {
    if (context.mounted) _showMessage(context, friendlyError(e));
    return;
  }
  onFetched?.call();

  if (plan.isEmpty) {
    _showMessage(context, kNothingToReorderMessage);
    return;
  }

  if (plan.isPartial) {
    final ok = await _confirmPartial(context, plan.unavailable);
    if (!ok || !context.mounted) return;
  }

  final cart = ref.read(cartControllerProvider);
  if (!cart.isEmpty) {
    final ok = await _confirmReplace(
      context,
      sameStall: cart.stallId == order.stallId,
      currentStallName: cart.stallName,
    );
    if (!ok || !context.mounted) return;
  }

  ref
      .read(cartControllerProvider.notifier)
      .replaceWith(plan.lines, stallId: order.stallId, stallName: stallName);
  context.go(Routes.cart);
}

/// Reads [future] once while keeping its provider alive until it resolves.
///
/// A plain `ref.read(p.future)` on an auto-dispose provider nobody else
/// listens to disposes it mid-load (`ProviderDisposedException`).
Future<T> _readOnce<T>(WidgetRef ref, ProviderListenable<Future<T>> future) {
  final sub = ref.listenManual(future, (_, _) {});
  return sub.read().whenComplete(sub.close);
}

String? _stallName(WidgetRef ref, String stallId) {
  final stalls = ref.read(stallsProvider).value;
  if (stalls == null) return null;
  for (final s in stalls) {
    if (s.id == stallId) return s.name;
  }
  return null;
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> _confirmPartial(
  BuildContext context,
  List<String> unavailable,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Some dishes aren’t available'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              unavailable.length == 1
                  ? 'This dish is sold out or no longer on the menu:'
                  : 'These dishes are sold out or no longer on the menu:',
            ),
            const SizedBox(height: Gap.sm),
            for (final name in unavailable)
              Padding(
                padding: const EdgeInsets.only(top: Gap.xs),
                child: Text('• $name'),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Add the rest'),
        ),
      ],
    ),
  );
  return ok ?? false;
}

Future<bool> _confirmReplace(
  BuildContext context, {
  required bool sameStall,
  required String? currentStallName,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(sameStall ? 'Replace your cart?' : 'Start a new cart?'),
      content: Text(
        sameStall
            ? 'The items in your cart will be swapped for this order.'
            : 'Your ${currentStallName ?? 'other'} cart will be cleared.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Keep cart'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(sameStall ? 'Replace cart' : 'Start new cart'),
        ),
      ],
    ),
  );
  return ok ?? false;
}
