import 'package:material_ui/material_ui.dart';

/// qGo's brand colours beyond the Material [ColorScheme]: the cobalt used for
/// top areas, the soft cobalt for icon wells and "New" chips, the ink used
/// for strong commit buttons, and the quiet greys.
@immutable
class QgoColors extends ThemeExtension<QgoColors> {
  const QgoColors({
    required this.cobalt,
    required this.onCobalt,
    required this.cobaltSoft,
    required this.onCobaltSoft,
    required this.ink,
    required this.onInk,
    required this.surfaceSoft,
    required this.line,
    required this.mute,
  });

  /// Brand colour for top areas (same in both themes).
  final Color cobalt;
  final Color onCobalt;

  /// Icon wells, "New" chips, the selected-row tint.
  final Color cobaltSoft;
  final Color onCobaltSoft;

  /// Strong commit buttons where cobalt is already around ("Place order",
  /// "Hand over").
  final Color ink;
  final Color onInk;

  /// Tiles, rows, steppers, the page behind cards.
  final Color surfaceSoft;
  final Color line;

  /// Secondary text.
  final Color mute;

  static const light = QgoColors(
    cobalt: Color(0xFF1F3FBF),
    onCobalt: Color(0xFFFFFFFF),
    cobaltSoft: Color(0xFFE7ECFB),
    onCobaltSoft: Color(0xFF1F3FBF),
    ink: Color(0xFF0B0D12),
    onInk: Color(0xFFFFFFFF),
    surfaceSoft: Color(0xFFF3F4F7),
    line: Color(0xFFECEEF2),
    mute: Color(0xFF5B6270),
  );

  static const dark = QgoColors(
    cobalt: Color(0xFF1F3FBF),
    onCobalt: Color(0xFFFFFFFF),
    cobaltSoft: Color(0xFF1C2547),
    onCobaltSoft: Color(0xFFC9D3FF),
    ink: Color(0xFFF5F6F8),
    onInk: Color(0xFF0B0D12),
    surfaceSoft: Color(0xFF181C24),
    line: Color(0xFF252A35),
    mute: Color(0xFF9AA1AE),
  );

  @override
  QgoColors copyWith({
    Color? cobalt,
    Color? onCobalt,
    Color? cobaltSoft,
    Color? onCobaltSoft,
    Color? ink,
    Color? onInk,
    Color? surfaceSoft,
    Color? line,
    Color? mute,
  }) => QgoColors(
    cobalt: cobalt ?? this.cobalt,
    onCobalt: onCobalt ?? this.onCobalt,
    cobaltSoft: cobaltSoft ?? this.cobaltSoft,
    onCobaltSoft: onCobaltSoft ?? this.onCobaltSoft,
    ink: ink ?? this.ink,
    onInk: onInk ?? this.onInk,
    surfaceSoft: surfaceSoft ?? this.surfaceSoft,
    line: line ?? this.line,
    mute: mute ?? this.mute,
  );

  @override
  QgoColors lerp(QgoColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return QgoColors(
      cobalt: l(cobalt, other.cobalt),
      onCobalt: l(onCobalt, other.onCobalt),
      cobaltSoft: l(cobaltSoft, other.cobaltSoft),
      onCobaltSoft: l(onCobaltSoft, other.onCobaltSoft),
      ink: l(ink, other.ink),
      onInk: l(onInk, other.onInk),
      surfaceSoft: l(surfaceSoft, other.surfaceSoft),
      line: l(line, other.line),
      mute: l(mute, other.mute),
    );
  }
}

extension QgoColorsX on BuildContext {
  QgoColors get qgo =>
      Theme.of(this).extension<QgoColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? QgoColors.dark
          : QgoColors.light);
}
