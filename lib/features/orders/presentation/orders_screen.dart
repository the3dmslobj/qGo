import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/reconnecting_body.dart';
import '../../../core/widgets/state_views.dart';
import '../../stalls/domain/stall.dart';
import '../../stalls/presentation/stall_providers.dart';
import '../domain/order.dart';
import 'order_providers.dart';
import 'widgets/order_history_card.dart';

/// Student Orders tab: a serif "Orders" title, active orders first as cards
/// with the ready time, then past ones as rows with "Reorder".
///
/// A tab root, so the floating nav sits over the bottom of the page; the
/// list's bottom padding (MediaQuery's, which includes the nav) clears it.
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
      body: SafeArea(
        bottom: false,
        child: ReconnectingBody(
          reconnecting: orders.isReconnecting,
          child: RefreshIndicator(
            onRefresh: () => _refresh(ref),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final side = math.max(
                  Gap.screen,
                  (constraints.maxWidth - kMaxContentWidth) / 2,
                );
                final bottom = MediaQuery.paddingOf(context).bottom + Gap.xl;
                return CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        side + Gap.xs,
                        Gap.xl,
                        side,
                        Gap.lg,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Orders',
                            style: Theme.of(context).textTheme.displaySmall
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                ),
                          ),
                        ),
                      ),
                    ),
                    ..._content(
                      context,
                      ref,
                      orders,
                      stallNames,
                      now,
                      side: side,
                      bottom: bottom,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Order>> orders,
    Map<String, String> stallNames,
    DateTime now, {
    required double side,
    required double bottom,
  }) {
    Widget fill(Widget child) => SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: child,
      ),
    );

    if (orders.hasValue) {
      final list = orders.requireValue;
      if (list.isEmpty) {
        return [
          fill(
            EmptyState(
              icon: PhosphorIconsRegular.receipt,
              title: 'No orders yet',
              message: 'Your orders will show up here.',
              action: FilledButton(
                onPressed: () => context.go(Routes.studentHome),
                child: const Text('Browse stalls'),
              ),
            ),
          ),
        ];
      }
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(side, 0, side, bottom),
          sliver: _OrderList(orders: list, stallNames: stallNames, now: now),
        ),
      ];
    }
    if (orders.hasError) {
      return [
        fill(
          ErrorState(
            error: orders.error!,
            onRetry: () => ref.invalidate(myOrdersProvider),
          ),
        ),
      ];
    }
    return [fill(const LoadingView())];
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

    return SliverList.builder(
      itemCount: entries.length,
      itemBuilder: (context, i) => switch (entries[i]) {
        final Order order => Padding(
          key: ValueKey('order-${order.id}'),
          padding: EdgeInsets.only(
            bottom: order.status.isActive ? Gap.md : Gap.sm,
          ),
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
          first: i == 0,
        ),
      },
    );
  }
}
