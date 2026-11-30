import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../errors/app_exception.dart';
import '../theme/qgo_colors.dart';
import '../theme/status_colors.dart';
import '../theme/tokens.dart';

/// Centered spinner with an optional caption, announced to screen readers.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        liveRegion: true,
        label: label ?? 'Loading',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            if (label != null) ...[
              const SizedBox(height: Gap.lg),
              Text(label!, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}

/// Friendly illustration-less empty state: icon, title, message, action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final qgo = context.qgo;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Gap.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: qgo.cobaltSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 32, color: qgo.onCobaltSoft),
                ),
              ),
              const SizedBox(height: Gap.lg),
              Text(
                title,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (message != null) ...[
                const SizedBox(height: Gap.sm),
                Text(
                  message!,
                  style: theme.textTheme.bodyMedium?.copyWith(color: qgo.mute),
                  textAlign: TextAlign.center,
                ),
              ],
              if (action != null) ...[const SizedBox(height: Gap.xl), action!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-area error with a retry button.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: PhosphorIconsRegular.cloudSlash,
      title: 'Couldn’t load this',
      message: friendlyError(error),
      action: onRetry == null
          ? null
          : FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(PhosphorIconsRegular.arrowClockwise),
              label: const Text('Try again'),
            ),
    );
  }
}

/// Inline error banner for forms (e.g. "wrong password").
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone(StatusTone.danger);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.lg,
          vertical: Gap.md,
        ),
        decoration: BoxDecoration(
          color: tone.container,
          borderRadius: const BorderRadius.all(Radius.circular(Radii.md)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(
                PhosphorIconsRegular.warningCircle,
                size: 20,
                color: tone.onContainer,
              ),
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: tone.onContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Renders an [AsyncValue] with consistent loading / error / empty states.
///
/// Keeps showing previous data while refreshing, so lists don't flash.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.data,
    this.isEmpty,
    this.empty,
    this.onRetry,
    this.loadingLabel,
    this.loading,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final bool Function(T data)? isEmpty;
  final Widget? empty;
  final VoidCallback? onRetry;
  final String? loadingLabel;

  /// Replaces the default spinner, e.g. with skeleton cards.
  final Widget? loading;

  @override
  Widget build(BuildContext context) {
    if (value.hasValue) {
      final v = value.requireValue;
      if (empty != null && (isEmpty?.call(v) ?? false)) return empty!;
      return data(v);
    }
    if (value.hasError) {
      return ErrorState(error: value.error!, onRetry: onRetry);
    }
    return loading ?? LoadingView(label: loadingLabel);
  }
}
