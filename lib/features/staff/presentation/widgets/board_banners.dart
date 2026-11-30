import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/qgo_colors.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/text_scale.dart';

/// The flat cobalt top of the staff screens (board, order detail), for
/// layouts that don't fit `CobaltTopScaffold`'s single scroll view: the
/// board keeps its tabs and columns, the detail its own list.
///
/// White text and icons; a back button when the route can pop, [actions]
/// on the right of that row; [bottom] (the board's tab pills) under
/// [child]; and the rounded edge of the [sheetColor] page underneath.
class StaffCobaltTop extends StatelessWidget {
  const StaffCobaltTop({
    super.key,
    required this.child,
    required this.sheetColor,
    this.actions = const [],
    this.showBack,
    this.bottom,
  });

  final Widget child;
  final Color sheetColor;
  final List<Widget> actions;

  /// Forces the back button on or off; defaults to "can the route pop".
  final bool? showBack;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final qgo = context.qgo;
    final canPop = showBack ?? GoRouter.maybeOf(context)?.canPop() ?? false;
    final hasRow = canPop || actions.isNotEmpty;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      // A Material, so ink splashes (tab pills, buttons) show on the cobalt.
      child: Material(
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
                      Gap.screen,
                      hasRow ? Gap.xs : Gap.lg,
                      Gap.screen,
                      bottom == null ? Gap.xl : Gap.sm,
                    ),
                    child: child,
                  ),
                  ?bottom,
                  Container(
                    height: Gap.xl,
                    decoration: BoxDecoration(
                      color: sheetColor,
                      borderRadius: Radii.sheet,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown at the top of the board while the stall has paused orders: a soft
/// amber row with a way to the settings.
class PausedBanner extends StatelessWidget {
  const PausedBanner({super.key, required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone(StatusTone.warning);
    final message = Text(
      'Orders are paused. Students can’t order right now.',
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: tone.onContainer, fontWeight: FontWeight.w600),
    );
    final button = TextButton(
      onPressed: onOpenSettings,
      style: TextButton.styleFrom(foregroundColor: tone.onContainer),
      child: const Text('Open settings'),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.sm),
      child: Material(
        color: tone.container,
        borderRadius: const BorderRadius.all(Radius.circular(Radii.md)),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.xs, Gap.xs, Gap.xs),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // With large text the button goes under the message, so the
              // message keeps a readable width.
              final stacked = context.isCramped(constraints.maxWidth, 320);
              return Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      PhosphorIconsRegular.pauseCircle,
                      color: tone.onContainer,
                    ),
                  ),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: stacked
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: Gap.sm),
                              message,
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: button,
                              ),
                            ],
                          )
                        : Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: Gap.sm,
                            ),
                            child: message,
                          ),
                  ),
                  if (!stacked) ...[const SizedBox(width: Gap.sm), button],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
