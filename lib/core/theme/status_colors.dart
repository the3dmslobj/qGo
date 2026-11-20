import 'package:material_ui/material_ui.dart';

/// The three semantic tones used everywhere status is shown, so a "Ready"
/// chip looks identical on the student tracker and the staff board.
///
/// * success (green): ready, collected, "Quiet"
/// * warning (amber): preparing, busy, delayed
/// * danger (red): full, cancelled, error, late pickup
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
      base: Color(0xFF1B7F3B),
      container: Color(0xFFD3F5DC),
      onContainer: Color(0xFF0B3D1C),
    ),
    warning: ToneColors(
      base: Color(0xFF8A5A00),
      container: Color(0xFFFFE7B0),
      onContainer: Color(0xFF3D2800),
    ),
    danger: ToneColors(
      base: Color(0xFFB3261E),
      container: Color(0xFFF9DEDC),
      onContainer: Color(0xFF410E0B),
    ),
  );

  static const dark = StatusColors(
    success: ToneColors(
      base: Color(0xFF6FDB8F),
      container: Color(0xFF0F4D26),
      onContainer: Color(0xFFC6F5D3),
    ),
    warning: ToneColors(
      base: Color(0xFFF5C04A),
      container: Color(0xFF5A3D00),
      onContainer: Color(0xFFFFE7B0),
    ),
    danger: ToneColors(
      base: Color(0xFFF2B8B5),
      container: Color(0xFF8C1D18),
      onContainer: Color(0xFFF9DEDC),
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
