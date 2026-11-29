import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/tone_chip.dart';
import '../domain/order.dart';
import 'order_providers.dart';
import 'widgets/order_status_chip.dart';

/// Shown right after checkout: the order number to quote at the counter,
/// when to pick up, and what was ordered.
class OrderConfirmationScreen extends ConsumerWidget {
  const OrderConfirmationScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Close',
          onPressed: () => context.go(Routes.studentHome),
        ),
        title: const Text('Order placed'),
      ),
      body: AsyncValueView<Order>(
        value: ref.watch(orderProvider(orderId)),
        onRetry: () => ref.invalidate(orderProvider(orderId)),
        loadingLabel: 'Loading your order',
        data: (order) => _Confirmation(order: order),
      ),
    );
  }
}

class _Confirmation extends StatelessWidget {
  const _Confirmation({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final success = context.tone(StatusTone.success);
    final note = order.note?.trim() ?? '';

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
            ExcludeSemantics(
              child: Icon(
                Icons.check_circle_rounded,
                size: 64,
                color: success.base,
              ),
            ),
            const SizedBox(height: Gap.sm),
            Semantics(
              header: true,
              child: Text(
                'Your order is in',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
            ),
            const SizedBox(height: Gap.lg),
            _NumberCard(order: order),
            const SizedBox(height: Gap.lg),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              children: [
                ToneChip(
                  label: order.paymentMethod.label,
                  tone: StatusTone.info,
                  icon: Icons.payments_outlined,
                ),
                OrderStatusChip(status: order.status),
              ],
            ),
            const SizedBox(height: Gap.xl),
            Semantics(
              header: true,
              child: Text('Your items', style: theme.textTheme.titleMedium),
            ),
            const SizedBox(height: Gap.sm),
            for (final item in order.items)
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
                  formatBaht(order.totalCents),
                  style: theme.textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: Gap.xl),
            Text(
              'Show your order number at the counter. Live tracking and your '
              'QR code arrive in phase 5.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
            const SizedBox(height: Gap.lg),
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
}

/// The big "#A042" the student reads out at the counter.
class _NumberCard extends StatelessWidget {
  const _NumberCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final onCard = scheme.onPrimaryContainer;
    final stallName = order.stallName;

    return Card(
      color: scheme.primaryContainer,
      shape: const RoundedRectangleBorder(borderRadius: Radii.card),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.lg,
          vertical: Gap.xl,
        ),
        child: Column(
          children: [
            ExcludeSemantics(
              child: Text(
                'Order number',
                style: theme.textTheme.labelLarge?.copyWith(color: onCard),
              ),
            ),
            const SizedBox(height: Gap.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                order.displayNumber,
                semanticsLabel: 'Order number ${order.orderNo}',
                style: theme.textTheme.displayMedium?.copyWith(
                  color: onCard,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: Gap.md),
            Text(
              'Pickup at ${formatClock(order.readyBy)}',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(color: onCard),
            ),
            if (stallName != null && stallName.isNotEmpty) ...[
              const SizedBox(height: Gap.xs),
              Text(
                stallName,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: onCard),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
