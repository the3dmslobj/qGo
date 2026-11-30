import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/qgo_colors.dart';
import '../../../core/theme/theme_mode_controller.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/cobalt_top.dart';
import '../../../core/widgets/kicker.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/text_scale.dart';
import '../../auth/domain/profile.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/auth_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You can sign back in any time.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok ?? false) {
      await ref.read(authControllerProvider.notifier).signOut();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    final email = ref.watch(
      authSessionProvider.select((s) => s.value?.user.email),
    );
    final p = profile.value;
    // A tab root: the floating nav sits over the bottom of the page.
    final bottom = MediaQuery.paddingOf(context).bottom + Gap.xl;

    if (p == null || !profile.hasValue) {
      return CobaltTopScaffold(
        showBack: false,
        top: const _TopTitle(),
        slivers: [
          SliverFillRemaining(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottom),
              child: AsyncValueView<Profile?>(
                value: profile,
                onRetry: () => ref.invalidate(currentProfileProvider),
                isEmpty: (p) => p == null,
                empty: const EmptyState(
                  icon: PhosphorIconsRegular.userMinus,
                  title: 'No profile found',
                ),
                data: (_) => const SizedBox.shrink(),
              ),
            ),
          ),
        ],
      );
    }

    final qgo = context.qgo;
    final danger = Theme.of(context).colorScheme.error;
    return CobaltTopScaffold(
      showBack: false,
      top: _Header(profile: p, email: email),
      slivers: [
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(Gap.screen, 0, Gap.screen, bottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _SectionLabel('Appearance'),
                    const _Group(
                      children: [
                        Padding(
                          padding: EdgeInsets.all(Gap.sm),
                          child: _ThemePicker(),
                        ),
                      ],
                    ),
                    const SizedBox(height: Gap.xl),
                    const _SectionLabel('Account'),
                    _Group(
                      children: [
                        if (!p.isStaff)
                          ListTile(
                            minTileHeight: 64,
                            leading: _IconWell(
                              PhosphorIconsRegular.storefront,
                              background: qgo.cobaltSoft,
                              color: qgo.onCobaltSoft,
                            ),
                            title: const Text('Join as stall staff'),
                            subtitle: Text(
                              'Have an invite code from a stall?',
                              style: TextStyle(color: qgo.mute),
                            ),
                            trailing: Icon(
                              PhosphorIconsRegular.caretRight,
                              color: qgo.mute,
                            ),
                            onTap: () => context.push(Routes.joinStaff),
                          ),
                        ListTile(
                          minTileHeight: 64,
                          leading: _IconWell(
                            PhosphorIconsRegular.signOut,
                            background: Theme.of(context)
                                .colorScheme
                                .errorContainer,
                            color: Theme.of(context)
                                .colorScheme
                                .onErrorContainer,
                          ),
                          title: Text(
                            'Sign out',
                            style: TextStyle(
                              color: danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onTap: () => _confirmSignOut(context, ref),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The top while the profile loads or can't be shown.
class _TopTitle extends StatelessWidget {
  const _TopTitle();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        'Profile',
        style: Theme.of(context).textTheme.headlineLarge
            ?.copyWith(color: context.qgo.onCobalt),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.profile, required this.email});

  final Profile profile;
  final String? email;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final qgo = context.qgo;
    final stallId = profile.stallId;
    final stallName = stallId == null
        ? null
        : ref.watch(stallNameProvider(stallId)).value;
    final roleText = profile.isStaff
        ? 'Staff · ${stallName ?? 'your stall'}'
        : UserRole.student.label;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The initials repeat the name read out next to them.
        ExcludeSemantics(
          child: Container(
            width: 76,
            height: 76,
            padding: const EdgeInsets.all(Gap.md),
            decoration: BoxDecoration(
              color: qgo.onCobalt,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: FittedBox(
              child: Text(
                profile.initials,
                style: theme.textTheme.headlineLarge?.copyWith(
                  color: qgo.cobalt,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: Gap.lg),
        Semantics(
          header: true,
          child: Text(
            profile.displayName ?? 'No name yet',
            style: theme.textTheme.headlineLarge?.copyWith(color: qgo.onCobalt),
          ),
        ),
        if (email != null) ...[
          const SizedBox(height: Gap.xs),
          Text(
            email!,
            style: theme.textTheme.bodyMedium?.copyWith(color: qgo.onCobalt),
          ),
        ],
        const SizedBox(height: Gap.md),
        _RoleChip(
          label: roleText,
          icon: profile.isStaff
              ? PhosphorIconsRegular.storefront
              : PhosphorIconsRegular.graduationCap,
        ),
      ],
    );
  }
}

/// A soft white pill on the cobalt top. Not a Chip: its label stays on one
/// line and fades out, and a long stall name has to wrap.
class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final onCobalt = context.qgo.onCobalt;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Gap.md,
        vertical: Gap.xs + 2,
      ),
      decoration: BoxDecoration(
        color: onCobalt.withValues(alpha: 0.16),
        borderRadius: Radii.chip,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: onCobalt),
          const SizedBox(width: Gap.sm),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: onCobalt),
            ),
          ),
        ],
      ),
    );
  }
}

/// A rounded soft block holding rows, with hairlines between them.
class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final qgo = context.qgo;
    return Material(
      color: qgo.surfaceSoft,
      borderRadius: Radii.card,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: Gap.lg,
                endIndent: Gap.lg,
                color: Theme.of(context).colorScheme.surface,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _IconWell extends StatelessWidget {
  const _IconWell(this.icon, {required this.background, required this.color});

  final IconData icon;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.all(Radius.circular(Radii.sm)),
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }
}

/// A small uppercase section label, read out as a heading in its normal
/// case.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.xs, 0, Gap.xs, Gap.sm),
      child: Semantics(
        header: true,
        label: text,
        excludeSemantics: true,
        child: Kicker(text),
      ),
    );
  }
}

/// System / Light / Dark: a pill segmented control, or a list of three
/// rows when large text leaves no room for the labels side by side.
class _ThemePicker extends ConsumerWidget {
  const _ThemePicker();

  static const _options = [
    (ThemeMode.system, PhosphorIconsRegular.circleHalf, 'System'),
    (ThemeMode.light, PhosphorIconsRegular.sun, 'Light'),
    (ThemeMode.dark, PhosphorIconsRegular.moon, 'Dark'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeControllerProvider);
    void select(ThemeMode m) =>
        ref.read(themeModeControllerProvider.notifier).set(m);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (context.isCramped(constraints.maxWidth, 260)) {
          return Column(
            children: [
              for (final (value, icon, label) in _options)
                _ThemeRow(
                  icon: icon,
                  label: label,
                  selected: mode == value,
                  onTap: () => select(value),
                ),
            ],
          );
        }
        return SegmentedButton<ThemeMode>(
          segments: [
            for (final (value, _, label) in _options)
              ButtonSegment(value: value, label: Text(label)),
          ],
          selected: {mode},
          showSelectedIcon: false,
          onSelectionChanged: (s) => select(s.first),
        );
      },
    );
  }
}

/// One choice in the stacked theme picker (large text).
class _ThemeRow extends StatelessWidget {
  const _ThemeRow({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? scheme.onPrimary : scheme.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? scheme.primary : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: TapTarget.min),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Gap.lg,
                vertical: Gap.sm,
              ),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: fg),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.labelLarge?.copyWith(color: fg),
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
