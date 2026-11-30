import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/qgo_colors.dart';
import '../theme/tokens.dart';

/// Height of the rounded sheet edge that sits on the bottom of a cobalt top.
const double kSheetLip = 28;

/// Whether a cobalt top should stay put while the sheet scrolls under it.
///
/// It does, except with large text or on a short (landscape) screen: there a
/// pinned top would eat the room the content needs, so the top scrolls away
/// with the sheet instead.
bool pinCobaltTop(BuildContext context) {
  final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
  return textScale < 1.6 && MediaQuery.sizeOf(context).height >= 560;
}

/// The "Midnight" page: a flat cobalt top holding [top], then a white sheet
/// with rounded top corners carrying [slivers]. The top stays put and only
/// the sheet scrolls (see [pinCobaltTop] for when the top scrolls too).
///
/// The top's text and icons are white. A back button appears automatically
/// when the route can pop; [actions] go on the right of that row.
class CobaltTopScaffold extends StatelessWidget {
  const CobaltTopScaffold({
    super.key,
    required this.top,
    required this.slivers,
    this.actions = const [],
    this.showBack,
    this.background,
    this.bottomBar,
    this.floatingActionButton,
    this.onRefresh,
    this.controller,
  });

  /// Content inside the cobalt area, below the back/actions row.
  final Widget top;

  /// The sheet's content.
  final List<Widget> slivers;

  /// Buttons on the right of the top row (white on cobalt).
  final List<Widget> actions;

  /// Forces the back button on or off; defaults to "can the route pop".
  final bool? showBack;

  /// The sheet and page colour; defaults to the theme surface.
  final Color? background;
  final Widget? bottomBar;
  final Widget? floatingActionButton;
  final Future<void> Function()? onRefresh;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final qgo = context.qgo;
    final sheet = background ?? Theme.of(context).colorScheme.surface;
    final canPop = showBack ?? GoRouter.maybeOf(context)?.canPop() ?? false;
    final hasRow = canPop || actions.isNotEmpty;

    final header = ColoredBox(
      color: qgo.cobalt,
      child: SafeArea(
        bottom: false,
        child: IconTheme.merge(
          data: IconThemeData(color: qgo.onCobalt),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: qgo.onCobalt),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasRow)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Gap.xs,
                      Gap.xs,
                      Gap.xs,
                      0,
                    ),
                    child: Row(
                      children: [
                        if (canPop)
                          IconButton(
                            tooltip: 'Back',
                            color: qgo.onCobalt,
                            onPressed: () => Navigator.maybePop(context),
                            icon: const Icon(PhosphorIconsRegular.arrowLeft),
                          ),
                        const Spacer(),
                        ...actions,
                      ],
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    Gap.screen + Gap.xs,
                    hasRow ? Gap.xs : Gap.xl,
                    Gap.screen + Gap.xs,
                    Gap.xl,
                  ),
                  child: top,
                ),
                Container(
                  height: kSheetLip,
                  decoration: BoxDecoration(
                    color: sheet,
                    borderRadius: Radii.sheet,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final pinned = pinCobaltTop(context);

    Widget scroll = CustomScrollView(
      controller: controller,
      // Pull-to-refresh must work even when the content is short.
      physics: onRefresh != null ? const AlwaysScrollableScrollPhysics() : null,
      slivers: [
        if (!pinned) SliverToBoxAdapter(child: header),
        ...slivers,
      ],
    );
    if (onRefresh != null) {
      scroll = RefreshIndicator(onRefresh: onRefresh!, child: scroll);
    }
    // Pinned: the sheet's rounded edge stays under the top and the content
    // slides up beneath it.
    final body = pinned
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              Expanded(child: scroll),
            ],
          )
        : scroll;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: sheet,
        body: body,
        bottomNavigationBar: bottomBar,
        floatingActionButton: floatingActionButton,
      ),
    );
  }
}

/// A white pill button for the cobalt top ("Scan QR"): 48dp, cobalt label.
class CobaltTopButton extends StatelessWidget {
  const CobaltTopButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final qgo = context.qgo;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.sm),
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: qgo.onCobalt,
          foregroundColor: qgo.cobalt,
          padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
        ),
        icon: icon == null ? null : Icon(icon, size: 18),
        label: Text(label),
      ),
    );
  }
}
