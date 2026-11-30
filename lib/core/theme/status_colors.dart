import 'package:material_ui/material_ui.dart';

/// The semantic tones used everywhere status is shown, so a "Ready" chip
/// looks identical on the student tracker and the staff board.
///
/// Cobalt is qGo's one brand colour; status colours stay small (dots, chips,
/// the "Late" signal), always next to a label:
///
/// * success (green): ready, collected, "Quiet".
/// * warning (amber): preparing, busy, delayed.
/// * danger (red): late, cancelled, not collected, very busy, full, errors.
/// * info (cobalt): received, new.
/// * neutral (grey): everything else.
///
/// [ToneColors.base] is the dot / icon colour (3:1 against the page);
/// [ToneColors.container] with [ToneColors.onContainer] is a chip (4.5:1).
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
      base: Color(0xFF12A150),
      container: Color(0xFFE3F5EA),
      onContainer: Color(0xFF0E7A3D),
    ),
    warning: ToneColors(
      base: Color(0xFFB8790C),
      container: Color(0xFFFBF0DC),
      onContainer: Color(0xFF8A5A00),
    ),
    danger: ToneColors(
      base: Color(0xFFD23C2A),
      container: Color(0xFFFDE8E5),
      onContainer: Color(0xFFB3261E),
    ),
  );

  static const dark = StatusColors(
    success: ToneColors(
      base: Color(0xFF3CCB7F),
      container: Color(0xFF12301F),
      onContainer: Color(0xFF7FE3AA),
    ),
    warning: ToneColors(
      base: Color(0xFFF0B341),
      container: Color(0xFF33260B),
      onContainer: Color(0xFFF6CF80),
    ),
    danger: ToneColors(
      base: Color(0xFFFF6B5A),
      container: Color(0xFF3A1512),
      onContainer: Color(0xFFFFA597),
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
