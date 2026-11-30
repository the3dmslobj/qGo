import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/state_views.dart';
import '../../cart/presentation/widgets/cart_bar.dart';
import '../../slots/domain/slot.dart';
import '../../slots/presentation/slot_providers.dart';
import '../domain/stall.dart';
import '../domain/stall_availability.dart';
import 'stall_providers.dart';
import '../../../core/widgets/reconnecting_body.dart';
import 'widgets/stall_card.dart';

/// Student home: every stall with its load badge and earliest pickup.
class StallsScreen extends ConsumerWidget {
  const StallsScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    try {
      ref.invalidate(stallsProvider);
      await ref.read(stallsProvider.future);
    } on Object {
      // The error state below already shows what went wrong.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stalls = ref.watch(stallsProvider);
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final slotsValue = ref.watch(todaySlotsProvider);
    final slots = slotsValue.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Stalls')),
      bottomNavigationBar: const CartBar(),
      body: ReconnectingBody(
        reconnecting: stalls.isReconnecting || slotsValue.isReconnecting,
        child: RefreshIndicator(
          onRefresh: () => _refresh(ref),
          child: AsyncValueView<List<Stall>>(
            value: stalls,
            onRetry: () => ref.invalidate(stallsProvider),
            loading: const _Skeleton(),
            isEmpty: (list) => list.isEmpty,
            empty: const _ScrollableEmpty(),
            data: (list) => _StallList(stalls: list, now: now, slots: slots),
          ),
        ),
      ),
    );
  }
}

class _StallList extends StatelessWidget {
  const _StallList({required this.stalls, required this.now, this.slots});

  final List<Stall> stalls;
  final DateTime now;
  final List<Slot>? slots;

  @override
  Widget build(BuildContext context) {
    return _CenteredList(
      itemCount: stalls.length,
      itemBuilder: (context, i) {
        final stall = stalls[i];
        return StallCard(
          stall: stall,
          availability: availabilityOf(stall, now, slots: slots),
          now: now,
          onTap: () => context.go(Routes.stallMenu(stall.id)),
        );
      },
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: 'Loading stalls',
      child: ExcludeSemantics(
        child: _CenteredList(
          itemCount: 4,
          itemBuilder: (_, _) => const StallCardSkeleton(),
        ),
      ),
    );
  }
}

/// Empty state that can still be pulled to refresh.
class _ScrollableEmpty extends StatelessWidget {
  const _ScrollableEmpty();

  @override
  Widget build(BuildContext context) {
    return const CustomScrollView(
      physics: AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: PhosphorIconsRegular.storefront,
            title: 'No stalls open right now',
            message: 'Pull down to check again.',
          ),
        ),
      ],
    );
  }
}

/// Always-scrollable list, capped at [kMaxContentWidth] on tablets.
class _CenteredList extends StatelessWidget {
  const _CenteredList({required this.itemCount, required this.itemBuilder});

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.max(
          Gap.screen,
          (constraints.maxWidth - kMaxContentWidth) / 2,
        );
        return ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(side, Gap.sm, side, Gap.xl),
          itemCount: itemCount,
          separatorBuilder: (_, _) => const SizedBox(height: Gap.md),
          itemBuilder: itemBuilder,
        );
      },
    );
  }
}
