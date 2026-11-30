import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/state_views.dart';
import '../../orders/domain/order.dart';
import '../domain/board.dart';
import 'staff_providers.dart';
import '../../../core/widgets/reconnecting_banner.dart';
import 'widgets/board_banners.dart';
import 'widgets/board_order_card.dart';

/// From this width the board shows its three columns side by side.
const kBoardWideBreakpoint = 720.0;

/// Bottom list padding that clears the "Scan QR" floating button.
const _fabClearance = TapTarget.staff + Gap.lg * 2;

/// How long a newly arrived order stays highlighted.
const kNewOrderFlash = Duration(seconds: 3);

/// The stall's live order board: New → Preparing → Ready, one tap per step.
class StaffBoardScreen extends ConsumerStatefulWidget {
  const StaffBoardScreen({super.key});

  @override
  ConsumerState<StaffBoardScreen> createState() => _StaffBoardScreenState();
}

class _StaffBoardScreenState extends ConsumerState<StaffBoardScreen> {
  /// Every order id the board has shown, so only real arrivals ring.
  /// Null until the first load.
  Set<String>? _seen;

  /// Orders currently flashing, each with the timer that ends its flash.
  final _flashing = <String, Timer>{};

  @override
  void dispose() {
    for (final timer in _flashing.values) {
      timer.cancel();
    }
    super.dispose();
  }

  void _onOrders(
    AsyncValue<List<Order>>? previous,
    AsyncValue<List<Order>> next,
  ) {
    // Errors keep the previous list; only fresh data can bring new orders.
    if (next is! AsyncData<List<Order>>) return;
    final orders = next.value;
    final arrived = newlyPlaced(_seen, orders);
    _seen = {for (final o in orders) o.id};
    if (arrived.isEmpty) return;

    unawaited(SystemSound.play(SystemSoundType.alert));
    unawaited(HapticFeedback.heavyImpact());
    setState(() {
      for (final id in arrived) {
        _flashing.remove(id)?.cancel();
        _flashing[id] = Timer(kNewOrderFlash, () {
          if (mounted) setState(() => _flashing.remove(id));
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(stallOrdersProvider, _onOrders);
    final ordersValue = ref.watch(stallOrdersProvider);
    // Opened with orders already loaded (e.g. back from another tab): those
    // are not new. `ref.listen` only reports later changes.
    if (_seen == null && ordersValue.hasValue) {
      _seen = {for (final o in ordersValue.requireValue) o.id};
    }

    final stall = ref.watch(myStallProvider).value;
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final reconnecting = ordersValue.hasError && ordersValue.hasValue;

    final Widget body;
    if (ordersValue.hasValue) {
      body = _Board(
        board: groupBoard(ordersValue.requireValue),
        now: now,
        flashing: _flashing.keys.toSet(),
      );
    } else if (ordersValue.hasError && !ordersValue.isLoading) {
      body = ErrorState(
        error: ordersValue.error!,
        onRetry: () => ref.invalidate(stallOrdersProvider),
      );
    } else {
      body = const LoadingView(label: 'Loading orders');
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(stall?.name ?? 'Order board'),
        actions: [
          IconButton(
            key: const Key('scan-action'),
            tooltip: 'Scan to hand over',
            onPressed: () => context.push(Routes.staffScan),
            icon: const Icon(PhosphorIconsRegular.scan),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButtonTheme(
        data: FloatingActionButtonTheme.of(context).copyWith(
          extendedSizeConstraints: const BoxConstraints.tightFor(
            height: TapTarget.staff,
          ),
          extendedTextStyle: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        child: FloatingActionButton.extended(
          key: const Key('scan-fab'),
          heroTag: null,
          onPressed: () => context.push(Routes.staffScan),
          icon: const Icon(PhosphorIconsRegular.scan),
          label: const Text('Scan QR'),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stall?.paused ?? false)
            PausedBanner(
              onOpenSettings: () => context.go(Routes.staffSettings),
            ),
          if (reconnecting) const ReconnectingBanner(),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({
    required this.board,
    required this.now,
    required this.flashing,
  });

  final Map<BoardColumn, List<Order>> board;
  final DateTime now;
  final Set<String> flashing;

  Widget _list(BoardColumn column) => _OrderList(
    key: PageStorageKey('list-${column.name}'),
    column: column,
    orders: board[column]!,
    now: now,
    flashing: flashing,
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= kBoardWideBreakpoint) {
          return Padding(
            padding: const EdgeInsets.all(Gap.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, column) in BoardColumn.values.indexed) ...[
                  if (i > 0) const SizedBox(width: Gap.md),
                  Expanded(
                    child: _ColumnPane(
                      key: ValueKey('column-${column.name}'),
                      column: column,
                      count: board[column]!.length,
                      child: _list(column),
                    ),
                  ),
                ],
              ],
            ),
          );
        }
        final labels = [
          for (final column in BoardColumn.values)
            '${column.label} (${board[column]!.length})',
        ];
        // Equal tabs fade long labels out; with large text they scroll
        // instead, so every count stays readable.
        final fit = _tabsFit(context, labels, constraints.maxWidth);
        return DefaultTabController(
          length: BoardColumn.values.length,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TabBar(
                isScrollable: !fit,
                tabAlignment: fit ? null : TabAlignment.start,
                tabs: [
                  for (final label in labels)
                    Tab(height: TapTarget.staff, text: label),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    for (final column in BoardColumn.values)
                      KeyedSubtree(
                        key: ValueKey('column-${column.name}'),
                        child: _list(column),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Whether [labels] fit as equal-width tabs across [width].
bool _tabsFit(BuildContext context, List<String> labels, double width) {
  final style =
      TabBarTheme.of(context).labelStyle ??
      Theme.of(context).textTheme.titleSmall;
  // The tab's default horizontal label padding, both sides.
  const padding = 2 * 16.0;
  final share = width / labels.length;
  for (final label in labels) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final tooWide = painter.width + padding > share;
    painter.dispose();
    if (tooWide) return false;
  }
  return true;
}

/// One column on the wide layout: "New · 3" above its own scrolling list.
class _ColumnPane extends StatelessWidget {
  const _ColumnPane({
    super.key,
    required this.column,
    required this.count,
    required this.child,
  });

  final BoardColumn column;
  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: Radii.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.md, Gap.lg, 0),
            child: Semantics(
              header: true,
              child: Text(
                '${column.label} · $count',
                style: theme.textTheme.titleLarge,
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  const _OrderList({
    super.key,
    required this.column,
    required this.orders,
    required this.now,
    required this.flashing,
  });

  final BoardColumn column;
  final List<Order> orders;
  final DateTime now;
  final Set<String> flashing;

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      final theme = Theme.of(context);
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(Gap.xl),
          child: Text(
            _emptyMessage(column),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    return ListView.separated(
      // Room at the bottom so the "Scan QR" button never hides a card.
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, _fabClearance),
      itemCount: orders.length,
      separatorBuilder: (context, index) => const SizedBox(height: Gap.md),
      itemBuilder: (context, index) {
        final order = orders[index];
        return BoardOrderCard(
          key: ValueKey('order-${order.id}'),
          order: order,
          now: now,
          highlighted: flashing.contains(order.id),
          onOpen: () => context.push(Routes.staffOrder(order.id)),
        );
      },
    );
  }
}

String _emptyMessage(BoardColumn column) => switch (column) {
  BoardColumn.newOrders => 'No new orders',
  BoardColumn.preparing => 'Nothing being prepared',
  BoardColumn.ready => 'Nothing waiting for pickup',
};
