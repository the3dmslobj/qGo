import 'package:material_ui/material_ui.dart';

import '../theme/qgo_colors.dart';
import '../theme/tokens.dart';

class PillNavItem {
  const PillNavItem(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// The floating navigation: a white pill above the bottom edge. The selected
/// tab is a cobalt pill with its icon and label; the others show their icon
/// (their label is read out and shown as a tooltip). Only one label is
/// visible, so it fits four tabs at large text sizes.
class FloatingPillNav extends StatelessWidget {
  const FloatingPillNav({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<PillNavItem> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final qgo = context.qgo;
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Like Flutter's own navigation bar, the label stops growing at 1.3×
    // so four tabs still fit on a small phone; it's also read out in full.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: _bar(context, qgo, scheme, dark),
    );
  }

  Widget _bar(
    BuildContext context,
    QgoColors qgo,
    ColorScheme scheme,
    bool dark,
  ) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: Gap.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.md),
        child: Center(
          heightFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark ? scheme.surfaceContainerHigh : scheme.surface,
              borderRadius: Radii.chip,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? 0.5 : 0.12),
                  blurRadius: 30,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < destinations.length; i++)
                      _Item(
                        item: destinations[i],
                        selected: i == selectedIndex,
                        onTap: () => onSelected(i),
                        colors: qgo,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.colors,
  });

  final PillNavItem item;
  final bool selected;
  final VoidCallback onTap;
  final QgoColors colors;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.onPrimary : colors.mute;
    final content = AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      constraints: const BoxConstraints(minWidth: 52, minHeight: 48),
      padding: EdgeInsets.symmetric(horizontal: selected ? Gap.lg : Gap.sm),
      decoration: BoxDecoration(
        color: selected ? scheme.primary : Colors.transparent,
        borderRadius: Radii.chip,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(selected ? item.selectedIcon : item.icon, size: 22, color: fg),
          if (selected) ...[
            const SizedBox(width: Gap.sm),
            Text(
              item.label,
              maxLines: 1,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: fg),
            ),
          ],
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: Tooltip(
        message: selected ? '' : item.label,
        excludeFromSemantics: true,
        child: InkWell(
          key: Key('nav-${item.label.toLowerCase()}'),
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: content,
        ),
      ),
    );
  }
}
