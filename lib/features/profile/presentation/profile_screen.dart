import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/status_colors.dart';
import '../../../core/theme/theme_mode_controller.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/tone_chip.dart';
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

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: AsyncValueView<Profile?>(
        value: profile,
        onRetry: () => ref.invalidate(currentProfileProvider),
        isEmpty: (p) => p == null,
        empty: const EmptyState(
          icon: PhosphorIconsRegular.userMinus,
          title: 'No profile found',
        ),
        data: (p) => ListView(
          padding: const EdgeInsets.symmetric(vertical: Gap.lg),
          children: [
            _Header(profile: p!, email: email),
            const SizedBox(height: Gap.xl),
            const _SectionLabel('Appearance'),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: Gap.screen),
              child: _ThemePicker(),
            ),
            const SizedBox(height: Gap.xl),
            const _SectionLabel('Account'),
            if (!p.isStaff)
              ListTile(
                leading: const Icon(PhosphorIconsRegular.storefront),
                title: const Text('Join as stall staff'),
                subtitle: const Text('Have an invite code from a stall?'),
                trailing: const Icon(PhosphorIconsRegular.caretRight),
                onTap: () => context.push(Routes.joinStaff),
              ),
            ListTile(
              leading: const Icon(PhosphorIconsRegular.signOut),
              title: const Text('Sign out'),
              onTap: () => _confirmSignOut(context, ref),
            ),
          ],
        ),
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
    final stallId = profile.stallId;
    final stallName = stallId == null
        ? null
        : ref.watch(stallNameProvider(stallId)).value;
    final roleText = profile.isStaff
        ? 'Staff · ${stallName ?? 'your stall'}'
        : UserRole.student.label;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.screen),
      child: Row(
        children: [
          // The initials repeat the name read out next to them.
          ExcludeSemantics(
            child: CircleAvatar(
              radius: 32,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Text(
                profile.initials,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ),
          const SizedBox(width: Gap.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.displayName ?? 'No name yet',
                  style: theme.textTheme.titleLarge,
                ),
                if (email != null)
                  Text(
                    email!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: Gap.sm),
                // Not a Chip: its label stays on one line and fades out, and
                // a long stall name has to wrap.
                ToneChip(
                  label: roleText,
                  tone: StatusTone.neutral,
                  icon: profile.isStaff
                      ? PhosphorIconsRegular.storefront
                      : PhosphorIconsRegular.graduationCap,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.screen, 0, Gap.screen, Gap.sm),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

class _ThemePicker extends ConsumerWidget {
  const _ThemePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeControllerProvider);
    return SegmentedButton<ThemeMode>(
      segments: const [
        ButtonSegment(
          value: ThemeMode.system,
          icon: Icon(PhosphorIconsRegular.circleHalf),
          label: Text('System'),
        ),
        ButtonSegment(
          value: ThemeMode.light,
          icon: Icon(PhosphorIconsRegular.sun),
          label: Text('Light'),
        ),
        ButtonSegment(
          value: ThemeMode.dark,
          icon: Icon(PhosphorIconsRegular.moon),
          label: Text('Dark'),
        ),
      ],
      selected: {mode},
      showSelectedIcon: false,
      onSelectionChanged: (s) =>
          ref.read(themeModeControllerProvider.notifier).set(s.first),
    );
  }
}
