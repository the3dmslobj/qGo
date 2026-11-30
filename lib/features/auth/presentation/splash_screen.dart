import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/qgo_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/auth_gate.dart';
import 'auth_controller.dart';
import 'auth_providers.dart';
import 'widgets/qgo_wordmark.dart';

/// Shown while the session/profile loads, or when the profile can't load.
/// Cobalt with the white wordmark in both themes, like the native splash.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(authGateProvider);
    final qgo = context.qgo;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        data: _onCobalt(Theme.of(context)),
        child: Scaffold(
          backgroundColor: qgo.cobalt,
          body: SafeArea(
            child: switch (gate) {
              GateProfileError(:final error) => _ProfileError(error: error),
              _ => const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  QgoWordmark(size: 56, onDark: true),
                  SizedBox(height: Gap.xxl),
                  LoadingView(label: 'Getting things ready…'),
                ],
              ),
            },
          ),
        ),
      ),
    );
  }

  /// The app theme turned inside out for the cobalt page: white text,
  /// spinner and buttons (cobalt labels on the white filled button).
  static ThemeData _onCobalt(ThemeData theme) {
    final qgo = theme.extension<QgoColors>() ?? QgoColors.light;
    final white = qgo.onCobalt;
    final soft = white.withValues(alpha: 0.16);
    return theme.copyWith(
      colorScheme: theme.colorScheme.copyWith(
        primary: white,
        onPrimary: qgo.cobalt,
        onSurface: white,
        onSurfaceVariant: white,
        outline: white,
      ),
      textTheme: theme.textTheme.apply(bodyColor: white, displayColor: white),
      iconTheme: theme.iconTheme.copyWith(color: white),
      progressIndicatorTheme: theme.progressIndicatorTheme.copyWith(
        color: white,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: white,
          backgroundColor: soft,
          minimumSize: const Size(TapTarget.min, TapTarget.min),
          padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
          shape: const StadiumBorder(),
        ),
      ),
      extensions: [
        ...theme.extensions.values.where((e) => e is! QgoColors),
        qgo.copyWith(cobaltSoft: soft, onCobaltSoft: white, mute: white),
      ],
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
