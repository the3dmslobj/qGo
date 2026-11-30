import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/state_views.dart';
import '../../stalls/domain/stall.dart';
import '../../stalls/presentation/stall_providers.dart';
import '../../../core/widgets/reconnecting_body.dart';
import '../domain/order.dart';
import 'order_providers.dart';
import 'widgets/order_history_card.dart';

/// Student Orders tab: active orders first, then past ones with "Reorder".
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    try {
      ref.invalidate(myOrdersProvider);
      await ref.read(myOrdersProvider.future);
    } on Object {
      // The error state below already shows what went wrong.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(myOrdersProvider);
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final stalls = ref.watch(stallsProvider).value;
    final stallNames = {
      for (final s in stalls ?? const <Stall>[]) s.id: s.name,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('My orders')),
      body: ReconnectingBody(
        reconnecting: orders.isReconnecting,
        child: RefreshIndicator(
          onRefresh: () => _refresh(ref),
          child: AsyncValueView<List<Order>>(
            value: orders,
            onRetry: () => ref.invalidate(myOrdersProvider),
            isEmpty: (list) => list.isEmpty,
            empty: const _ScrollableEmpty(),
            data: (list) =>
                _OrderList(orders: list, stallNames: stallNames, now: now),
          ),
        ),
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  const _OrderList({
    required this.orders,
    required this.stallNames,
    required this.now,
  });

  final List<Order> orders;
  final Map<String, String> stallNames;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final active = orders.where((o) => o.status.isActive).toList();
    final past = orders.where((o) => !o.status.isActive).toList();

    // Headers are strings, cards are orders.
    final entries = <Object>[
      if (active.isNotEmpty) ...['Active', ...active],
      if (past.isNotEmpty) ...['Past', ...past],
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.max(
          Gap.screen,
          (constraints.maxWidth - kMaxContentWidth) / 2,
        );
        return ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(side, Gap.sm, side, Gap.xl),
          itemCount: entries.length,
          itemBuilder: (context, i) => switch (entries[i]) {
            final Order order => Padding(
              key: ValueKey('order-${order.id}'),
              padding: const EdgeInsets.only(bottom: Gap.md),
              child: OrderHistoryCard(
                order: order,
                stallName: stallNames[order.stallId] ?? 'Stall',
                now: now,
                onTap: () => context.push(Routes.order(order.id)),
              ),
            ),
            final Object title => OrderHistorySectionHeader(
              '$title',
              key: ValueKey('header-$title'),
            ),
          },
        );
      },
    );
  }
}

/// Empty state that can still be pulled to refresh.
class _ScrollableEmpty extends StatelessWidget {
  const _ScrollableEmpty();

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: PhosphorIconsRegular.receipt,
            title: 'No orders yet',
            message: 'Your orders will show up here.',
            action: FilledButton(
              onPressed: () => context.go(Routes.studentHome),
              child: const Text('Browse stalls'),
            ),
          ),
        ),
      ],
    );
  }
}
