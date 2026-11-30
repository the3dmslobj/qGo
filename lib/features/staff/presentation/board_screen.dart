import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/qgo_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/cobalt_top.dart';
import '../../../core/widgets/reconnecting_banner.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/text_scale.dart';
import '../../orders/domain/order.dart';
import '../domain/board.dart';
import 'staff_providers.dart';
import 'widgets/board_banners.dart';
import 'widgets/board_order_card.dart';

/// From this width the board shows its three columns side by side.
const kBoardWideBreakpoint = 720.0;

/// Bottom list padding that clears the "Scan QR" floating button.
const _fabClearance = TapTarget.staff + Gap.lg * 2;

/// How long a newly arrived order stays highlighted.
const kNewOrderFlash = Duration(seconds: 3);

/// The stall's live order board: New → Preparing → Ready, one tap per step.
///
/// A cobalt top with the serif stall name and "Scan QR", white order cards
/// on a soft page, and the big "Scan QR" button in thumb reach.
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
    final page = context.qgo.surfaceSoft;
    final media = MediaQuery.of(context);
    // On the tab root the floating nav sits over the bottom: MediaQuery's
    // padding includes it, but the Scaffold places its button above the
    // system inset only.
    final navHeight = math.max(
      0.0,
      media.padding.bottom - media.viewPadding.bottom,
    );

    void openScan() => context.push(Routes.staffScan);

    Widget top({Widget? tabs}) => StaffCobaltTop(
      sheetColor: page,
      showBack: false,
      bottom: tabs,
      child: _BoardTitle(name: stall?.name ?? 'Order board', onScan: openScan),
    );
    final banners = [
      if (stall?.paused ?? false)
        PausedBanner(onOpenSettings: () => context.go(Routes.staffSettings)),
      if (reconnecting) const ReconnectingBanner(),
    ];

    return Scaffold(
      backgroundColor: page,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: navHeight),
        child: FloatingActionButtonTheme(
          data: FloatingActionButtonTheme.of(context).copyWith(
            extendedSizeConstraints: const BoxConstraints.tightFor(
              height: TapTarget.staff,
            ),
            extendedPadding: const EdgeInsets.symmetric(horizontal: Gap.xl),
            extendedTextStyle: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          child: FloatingActionButton.extended(
            key: const Key('scan-fab'),
            heroTag: null,
            onPressed: openScan,
            icon: const Icon(PhosphorIconsRegular.scan),
            label: const Text('Scan QR'),
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final Widget body;
          if (ordersValue.hasValue) {
            final board = groupBoard(ordersValue.requireValue);
            final flashing = _flashing.keys.toSet();
            if (constraints.maxWidth < kBoardWideBreakpoint) {
              return _NarrowBoard(
                board: board,
                now: now,
                flashing: flashing,
                width: constraints.maxWidth,
                top: top,
                banners: banners,
              );
            }
            body = _WideBoard(board: board, now: now, flashing: flashing);
          } else if (ordersValue.hasError && !ordersValue.isLoading) {
            body = ErrorState(
              error: ordersValue.error!,
              onRetry: () => ref.invalidate(stallOrdersProvider),
            );
          } else {
            body = const LoadingView(label: 'Loading orders');
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              top(),
              ...banners,
              Expanded(child: body),
            ],
          );
        },
      ),
    );
  }
}

/// The serif stall name and the white "Scan QR" pill. With large text on
/// a narrow screen the pill becomes a round scan button so the name keeps
/// its width.
class _BoardTitle extends StatelessWidget {
  const _BoardTitle({required this.name, required this.onScan});

  final String name;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final qgo = context.qgo;
    return LayoutBuilder(
      builder: (context, constraints) {
        final cramped = context.isCramped(constraints.maxWidth, 280);
        final scan = cramped
            ? IconButton.filled(
                key: const Key('scan-action'),
                tooltip: 'Scan to hand over',
                onPressed: onScan,
                style: IconButton.styleFrom(
                  backgroundColor: qgo.onCobalt,
                  foregroundColor: qgo.cobalt,
                ),
                icon: const Icon(PhosphorIconsRegular.scan),
              )
            : Tooltip(
                message: 'Scan to hand over',
                child: CobaltTopButton(
                  key: const Key('scan-action'),
                  label: 'Scan QR',
                  icon: PhosphorIconsRegular.scan,
                  onPressed: onScan,
                ),
              );
        return Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                // The serif is already big: it grows a little with the text
                // size, and a very long name stops at two lines.
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.5,
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: qgo.onCobalt,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: Gap.sm),
            scan,
          ],
        );
      },
    );
  }
}

/// Phones: the columns as tab pills in the cobalt top, one list at a time.
class _NarrowBoard extends StatelessWidget {
  const _NarrowBoard({
    required this.board,
    required this.now,
    required this.flashing,
    required this.width,
    required this.top,
    required this.banners,
  });

  final Map<BoardColumn, List<Order>> board;
  final DateTime now;
  final Set<String> flashing;
  final double width;
  final Widget Function({Widget? tabs}) top;
  final List<Widget> banners;

  @override
  Widget build(BuildContext context) {
    final labels = [
      for (final column in BoardColumn.values)
        '${column.label} (${board[column]!.length})',
    ];
    final style = Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontWeight: FontWeight.w700);
    // Equal pills while every label fits; with large text they scroll
    // instead, so every count stays readable.
    final fit = _tabsFit(context, labels, width, style);
    return DefaultTabController(
      length: BoardColumn.values.length,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          top(
            tabs: _TabPills(labels: labels, fit: fit, style: style),
          ),
          ...banners,
          Expanded(
            child: TabBarView(
              children: [
                for (final column in BoardColumn.values)
                  KeyedSubtree(
                    key: ValueKey('column-${column.name}'),
                    child: _OrderList(
                      key: PageStorageKey('list-${column.name}'),
                      column: column,
                      orders: board[column]!,
                      now: now,
                      flashing: flashing,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Space between the pills, on each side of every pill.
const _pillGap = 3.0;

/// Text padding inside a pill, each side.
const _pillPadding = Gap.lg;

/// White-on-cobalt tab pills; the selected one is a white pill with ink
/// text. Each tab keeps a 64dp tap height.
class _TabPills extends StatelessWidget {
  const _TabPills({
    required this.labels,
    required this.fit,
    required this.style,
  });

  final List<String> labels;
  final bool fit;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final qgo = context.qgo;
    const pillHeight = TapTarget.min;
    const inset = (TapTarget.staff - pillHeight) / 2;
    const indicatorWeight = 2.0;
    return TabBar(
      isScrollable: !fit,
      tabAlignment: fit ? TabAlignment.fill : TabAlignment.start,
      padding: const EdgeInsets.symmetric(horizontal: Gap.screen - _pillGap),
      labelPadding: const EdgeInsets.symmetric(horizontal: _pillGap),
      indicatorWeight: indicatorWeight,
      indicatorSize: TabBarIndicatorSize.label,
      // The tab is 64dp plus the indicator weight below it; the white pill
      // lines up with each tab's 48dp pill.
      indicatorPadding: const EdgeInsets.fromLTRB(
        0,
        inset,
        0,
        inset + indicatorWeight,
      ),
      indicator: ShapeDecoration(
        color: qgo.onCobalt,
        shape: const StadiumBorder(),
      ),
      dividerHeight: 0,
      labelColor: QgoColors.light.ink,
      unselectedLabelColor: qgo.onCobalt,
      labelStyle: style,
      unselectedLabelStyle: style,
      overlayColor: WidgetStatePropertyAll(
        qgo.onCobalt.withValues(alpha: 0.12),
      ),
      splashBorderRadius: Radii.chip,
      tabs: [
        for (final label in labels)
          Tab(
            height: TapTarget.staff,
            child: Container(
              height: pillHeight,
              width: fit ? double.infinity : null,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: _pillPadding),
              decoration: ShapeDecoration(
                color: qgo.onCobalt.withValues(alpha: 0.14),
                shape: const StadiumBorder(),
              ),
              child: Text(label, maxLines: 1, softWrap: false),
            ),
          ),
      ],
    );
  }
}

/// Whether [labels] fit as equal-width pills across [width].
bool _tabsFit(
  BuildContext context,
  List<String> labels,
  double width,
  TextStyle? style,
) {
  // The bar's side padding, then each pill's gap and text padding.
  final share = (width - 2 * (Gap.screen - _pillGap)) / labels.length;
  const padding = 2 * (_pillGap + _pillPadding);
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

/// Tablets: the three columns side by side, each scrolling on its own.
class _WideBoard extends StatelessWidget {
  const _WideBoard({
    required this.board,
    required this.now,
    required this.flashing,
  });

  final Map<BoardColumn, List<Order>> board;
  final DateTime now;
  final Set<String> flashing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.md),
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
                child: _OrderList(
                  key: PageStorageKey('list-${column.name}'),
                  column: column,
                  orders: board[column]!,
                  now: now,
                  flashing: flashing,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.sm, 0, Gap.sm, Gap.xs),
          child: Semantics(
            header: true,
            child: Text(
              '${column.label} · $count',
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ),
        Expanded(child: child),
      ],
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
    // Room at the bottom so the "Scan QR" button (and the floating nav,
    // on the tab root) never hides a card.
    final bottom = _fabClearance + MediaQuery.paddingOf(context).bottom;
    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.fromLTRB(Gap.xl, Gap.xl, Gap.xl, bottom),
          child: Text(
            _emptyMessage(column),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: context.qgo.mute),
          ),
        ),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(Gap.md, Gap.xs, Gap.md, bottom),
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
