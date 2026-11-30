import 'package:material_ui/material_ui.dart';

/// The semantic tones used everywhere status is shown, so a "Ready" chip
/// looks identical on the student tracker and the staff board.
///
/// qGo is monochrome, so tones differ by weight rather than hue, and every
/// status also carries a label (and usually an icon):
///
/// * danger: solid black (white in dark mode). Full, cancelled, errors,
///   late pickup, destructive buttons.
/// * success: mid grey. Ready, collected, "Quiet".
/// * warning: light grey. Preparing, busy, delayed.
/// * info / neutral: the faintest greys, from the colour scheme.
enum StatusTone { neutral, info, success, warning, danger }

/// Colour pair for one tone: a strong foreground (icons, borders, text on the
/// surface) and a container with a matching on-container text colour.
@immutable
class ToneColors {
  const ToneColors({
    required this.base,
    required this.container,
    required this.onContainer,
  });

  final Color base;
  final Color container;
  final Color onContainer;

  ToneColors lerp(ToneColors other, double t) => ToneColors(
    base: Color.lerp(base, other.base, t)!,
    container: Color.lerp(container, other.container, t)!,
    onContainer: Color.lerp(onContainer, other.onContainer, t)!,
  );
}

/// Theme extension holding the status palette for light and dark mode.
///
/// All on-container / container pairs meet WCAG AA (4.5:1) for body text.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.success,
    required this.warning,
    required this.danger,
  });

  final ToneColors success;
  final ToneColors warning;
  final ToneColors danger;

  static const light = StatusColors(
    success: ToneColors(
      base: Color(0xFF0A0A0A),
      container: Color(0xFFD4D4D4),
      onContainer: Color(0xFF0A0A0A),
    ),
    warning: ToneColors(
      base: Color(0xFF0A0A0A),
      container: Color(0xFFEBEBEB),
      onContainer: Color(0xFF0A0A0A),
    ),
    danger: ToneColors(
      base: Color(0xFF0A0A0A),
      container: Color(0xFF0A0A0A),
      onContainer: Color(0xFFFFFFFF),
    ),
  );

  static const dark = StatusColors(
    success: ToneColors(
      base: Color(0xFFFAFAFA),
      container: Color(0xFF404040),
      onContainer: Color(0xFFFAFAFA),
    ),
    warning: ToneColors(
      base: Color(0xFFFAFAFA),
      container: Color(0xFF262626),
      onContainer: Color(0xFFFAFAFA),
    ),
    danger: ToneColors(
      base: Color(0xFFFAFAFA),
      container: Color(0xFFFAFAFA),
      onContainer: Color(0xFF0A0A0A),
    ),
  );

  /// Resolves a tone, falling back to the colour scheme for neutral/info.
  ToneColors of(StatusTone tone, ColorScheme scheme) => switch (tone) {
    StatusTone.success => success,
    StatusTone.warning => warning,
    StatusTone.danger => danger,
    StatusTone.info => ToneColors(
      base: scheme.primary,
      container: scheme.primaryContainer,
      onContainer: scheme.onPrimaryContainer,
    ),
    StatusTone.neutral => ToneColors(
      base: scheme.onSurfaceVariant,
      container: scheme.surfaceContainerHighest,
      onContainer: scheme.onSurface,
    ),
  };

  @override
  StatusColors copyWith({
    ToneColors? success,
    ToneColors? warning,
    ToneColors? danger,
  }) => StatusColors(
    success: success ?? this.success,
    warning: warning ?? this.warning,
    danger: danger ?? this.danger,
  );

  @override
  StatusColors lerp(StatusColors? other, double t) {
    if (other == null) return this;
    return StatusColors(
      success: success.lerp(other.success, t),
      warning: warning.lerp(other.warning, t),
      danger: danger.lerp(other.danger, t),
    );
  }
}

extension StatusColorsX on BuildContext {
  StatusColors get statusColors =>
      Theme.of(this).extension<StatusColors>() ?? StatusColors.light;

  ToneColors tone(StatusTone tone) =>
      statusColors.of(tone, Theme.of(this).colorScheme);
}
