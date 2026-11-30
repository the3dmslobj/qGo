import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/qgo_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/cobalt_top.dart';
import '../../../core/widgets/kicker.dart';
import '../../../core/widgets/reconnecting_banner.dart';
import '../../../core/widgets/reconnecting_body.dart';
import '../../../core/widgets/state_views.dart';
import '../../cart/presentation/cart_providers.dart';
import '../../cart/presentation/widgets/cart_bar.dart';
import '../../slots/domain/slot.dart';
import '../../slots/presentation/slot_providers.dart';
import '../domain/stall.dart';
import '../domain/stall_availability.dart';
import 'stall_providers.dart';
import 'widgets/active_order_banner.dart';
import 'widgets/stall_card.dart';

/// "Good morning", "Good afternoon" or "Good evening" for [now].
String greetingFor(DateTime now) => switch (now.hour) {
  < 12 => 'Good morning',
  < 17 => 'Good afternoon',
  _ => 'Good evening',
};

/// Side padding that keeps content at most [kMaxContentWidth] wide.
double contentSide(BuildContext context) => math.max(
  Gap.screen,
  (MediaQuery.sizeOf(context).width - kMaxContentWidth) / 2,
);

/// Student home (a tab root): a cobalt top with a greeting and the live
/// order, then every stall with its busy dot and earliest pickup.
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
    final cartEmpty = ref.watch(liveCartProvider.select((c) => c.isEmpty));
    final reconnecting = stalls.isReconnecting || slotsValue.isReconnecting;
    final side = contentSide(context);
    // The floating nav (and home indicator) sit over the bottom of this tab.
    // The cart bar clears them itself; without it, the list must.
    final bottomInset = cartEmpty ? MediaQuery.paddingOf(context).bottom : 0.0;

    return CobaltTopScaffold(
      showBack: false,
      onRefresh: () => _refresh(ref),
      bottomBar: const CartBar(),
      top: _HomeTop(now: now),
      slivers: [
        if (reconnecting)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, 0, side, Gap.md),
            sliver: const SliverToBoxAdapter(
              child: ClipRRect(
                borderRadius: BorderRadius.all(Radius.circular(Radii.md)),
                child: ReconnectingBanner(),
              ),
            ),
          ),
        ..._body(context, ref, stalls, now, slots, side),
        SliverToBoxAdapter(child: SizedBox(height: Gap.xl + bottomInset)),
      ],
    );
  }

  List<Widget> _body(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Stall>> stalls,
    DateTime now,
    List<Slot>? slots,
    double side,
  ) {
    if (stalls.hasValue) {
      final list = stalls.requireValue;
      if (list.isEmpty) {
        return const [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: PhosphorIconsRegular.storefront,
              title: 'No stalls open right now',
              message: 'Pull down to check again.',
            ),
          ),
        ];
      }
      return [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: side),
          sliver: SliverList.separated(
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: Gap.sm + 2),
            itemBuilder: (context, i) {
              final stall = list[i];
              return StallCard(
                key: ValueKey('stall-${stall.id}'),
                stall: stall,
                availability: availabilityOf(stall, now, slots: slots),
                now: now,
                onTap: () => context.go(Routes.stallMenu(stall.id)),
              );
            },
          ),
        ),
      ];
    }
    if (stalls.hasError) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorState(
            error: stalls.error!,
            onRetry: () => ref.invalidate(stallsProvider),
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: side),
        sliver: SliverToBoxAdapter(
          child: Semantics(
            liveRegion: true,
            label: 'Loading stalls',
            child: ExcludeSemantics(
              child: Column(
                children: [
                  for (var i = 0; i < 4; i++) ...[
                    if (i > 0) const SizedBox(height: Gap.sm + 2),
                    const StallCardSkeleton(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ];
  }
}

class _HomeTop extends StatelessWidget {
  const _HomeTop({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final qgo = context.qgo;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Kicker(greetingFor(now), color: qgo.onCobalt.withValues(alpha: 0.85)),
        const SizedBox(height: Gap.xs),
        Semantics(
          header: true,
          child: Text(
            'What’s for lunch?',
            style: theme.textTheme.displaySmall?.copyWith(
              color: qgo.onCobalt,
              height: 1.05,
            ),
          ),
        ),
        const ActiveOrderBanner(),
      ],
    );
  }
}
