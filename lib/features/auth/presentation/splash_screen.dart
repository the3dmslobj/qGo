import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/auth_gate.dart';
import 'auth_controller.dart';
import 'auth_providers.dart';
import 'widgets/qgo_wordmark.dart';

/// Shown while the session/profile loads, or when the profile can't load.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(authGateProvider);

    return Scaffold(
      body: SafeArea(
        child: switch (gate) {
          GateProfileError(:final error) => _ProfileError(error: error),
          _ => const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              QgoWordmark(size: 56),
              SizedBox(height: Gap.xxl),
              LoadingView(label: 'Getting things ready…'),
            ],
          ),
        },
      ),
    );
  }
}

class _ProfileError extends ConsumerWidget {
  const _ProfileError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final missing = error == 'missing_profile';
    return EmptyState(
      icon: missing
          ? PhosphorIconsRegular.userMinus
          : PhosphorIconsRegular.cloudSlash,
      title: missing
          ? 'We couldn’t find your profile'
          : 'Couldn’t load your account',
      message: missing
          ? 'Your account exists but its profile is missing. Try again, or sign out and back in.'
          : friendlyError(error),
      action: Column(
        children: [
          FilledButton.icon(
            onPressed: () => ref.invalidate(currentProfileProvider),
            icon: const Icon(PhosphorIconsRegular.arrowClockwise),
            label: const Text('Try again'),
          ),
          const SizedBox(height: Gap.sm),
          TextButton(
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}
