import 'package:material_ui/material_ui.dart';

import 'qgo_colors.dart';
import 'status_colors.dart';
import 'tokens.dart';

/// qGo's text face, bundled in `assets/fonts` (SIL Open Font License).
const String kFontFamily = 'PlusJakartaSans';

/// The display face for big moments (ready time, order numbers, titles),
/// bundled in `assets/fonts` (SIL Open Font License). Never below 24px.
const String kSerifFamily = 'InstrumentSerif';

/// Cobalt "Midnight": a flat cobalt brand colour on clean white (or ink)
/// surfaces, a serif for the big moments, pill buttons, flat cards. Status
/// colours stay small (see [StatusColors]).
abstract final class AppTheme {
  static ThemeData get light => _build(_lightScheme, QgoColors.light);
  static ThemeData get dark => _build(_darkScheme, QgoColors.dark);

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF1F3FBF),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE7ECFB),
    onPrimaryContainer: Color(0xFF1F3FBF),
    secondary: Color(0xFF5B6270),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE7ECFB),
    onSecondaryContainer: Color(0xFF1F3FBF),
    tertiary: Color(0xFF5B6270),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFE7ECFB),
    onTertiaryContainer: Color(0xFF1F3FBF),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFDE8E5),
    onErrorContainer: Color(0xFFB3261E),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF0B0D12),
    onSurfaceVariant: Color(0xFF5B6270),
    surfaceDim: Color(0xFFECEEF2),
    surfaceBright: Color(0xFFFFFFFF),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF8F9FB),
    surfaceContainer: Color(0xFFF3F4F7),
    surfaceContainerHigh: Color(0xFFECEEF2),
    surfaceContainerHighest: Color(0xFFE6E8ED),
    // Control outlines keep 3:1 against white (WCAG 1.4.11).
    outline: Color(0xFF868D9A),
    outlineVariant: Color(0xFFECEEF2),
    shadow: Color(0xFF0B0D12),
    scrim: Color(0xFF0B0D12),
    inverseSurface: Color(0xFF0B0D12),
    onInverseSurface: Color(0xFFF5F6F8),
    inversePrimary: Color(0xFF9DB0FF),
    surfaceTint: Color(0x00000000),
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    // Cobalt itself is too dark for buttons on a dark page; a lighter cobalt
    // with ink text keeps AA.
    primary: Color(0xFF6F8BFF),
    onPrimary: Color(0xFF0B0D12),
    primaryContainer: Color(0xFF1C2547),
    onPrimaryContainer: Color(0xFFC9D3FF),
    secondary: Color(0xFF9AA1AE),
    onSecondary: Color(0xFF0B0D12),
    secondaryContainer: Color(0xFF1C2547),
    onSecondaryContainer: Color(0xFFC9D3FF),
    tertiary: Color(0xFF9AA1AE),
    onTertiary: Color(0xFF0B0D12),
    tertiaryContainer: Color(0xFF1C2547),
    onTertiaryContainer: Color(0xFFC9D3FF),
    error: Color(0xFFFFA597),
    onError: Color(0xFF3A1512),
    errorContainer: Color(0xFF3A1512),
    onErrorContainer: Color(0xFFFFA597),
    surface: Color(0xFF0F1218),
    onSurface: Color(0xFFF5F6F8),
    onSurfaceVariant: Color(0xFF9AA1AE),
    surfaceDim: Color(0xFF0B0D12),
    surfaceBright: Color(0xFF252A35),
    surfaceContainerLowest: Color(0xFF0B0D12),
    surfaceContainerLow: Color(0xFF13161D),
    surfaceContainer: Color(0xFF181C24),
    surfaceContainerHigh: Color(0xFF1E232D),
    surfaceContainerHighest: Color(0xFF252A35),
    outline: Color(0xFF6B7280),
    outlineVariant: Color(0xFF252A35),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFF5F6F8),
    onInverseSurface: Color(0xFF0B0D12),
    inversePrimary: Color(0xFF1F3FBF),
    surfaceTint: Color(0x00000000),
  );

  static ThemeData _build(ColorScheme scheme, QgoColors qgo) {
    final brightness = scheme.brightness;
    final base = ThemeData(
      colorScheme: scheme,
      brightness: brightness,
      fontFamily: kFontFamily,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkSparkle.splashFactory,
    );
    final text = _textTheme(base.textTheme);

    const pill = StadiumBorder();
    const buttonMinSize = Size(TapTarget.min, TapTarget.min);
    const buttonPadding = EdgeInsets.symmetric(horizontal: Gap.xl);
    final hairline = BorderSide(color: qgo.line);
    const fieldRadius = BorderRadius.all(Radius.circular(Radii.md));
    final fieldBorder = brightness == Brightness.light
        ? const Color(0xFFDADDE3)
        : const Color(0xFF2E3440);

    return base.copyWith(
      extensions: [
        brightness == Brightness.light ? StatusColors.light : StatusColors.dark,
        qgo,
      ],
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text,
      iconTheme: IconThemeData(color: scheme.onSurface, size: 22),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: Radii.card, side: hairline),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonMinSize,
          padding: buttonPadding,
          shape: pill,
          elevation: 0,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonMinSize,
          padding: buttonPadding,
          shape: pill,
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: buttonMinSize,
          shape: pill,
          foregroundColor: scheme.primary,
          textStyle: text.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: buttonMinSize,
          foregroundColor: scheme.onSurface,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 3,
        focusElevation: 3,
        hoverElevation: 4,
        highlightElevation: 4,
        // A ring in the page colour keeps it apart from cobalt buttons
        // scrolling underneath.
        shape: StadiumBorder(side: BorderSide(color: scheme.surface, width: 3)),
        extendedTextStyle: text.labelLarge,
      ),
      inputDecorationTheme: InputDecorationTheme(
        // Let errors and hints wrap instead of ending in "…" with large text.
        errorMaxLines: 6,
        helperMaxLines: 2,
        filled: true,
        fillColor: qgo.surfaceSoft,
        border: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: fieldBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: fieldBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
        errorStyle: text.bodySmall?.copyWith(
          color: scheme.error,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: TextStyle(color: scheme.primary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Gap.lg,
          vertical: Gap.lg,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: buttonMinSize,
          shape: pill,
          side: BorderSide(color: fieldBorder),
          selectedBackgroundColor: scheme.primary,
          selectedForegroundColor: scheme.onPrimary,
          textStyle: text.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        side: BorderSide(color: qgo.line),
        backgroundColor: scheme.surface,
        selectedColor: scheme.primaryContainer,
        labelStyle: text.labelLarge?.copyWith(color: scheme.onSurface),
        shape: pill,
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: Gap.md,
        contentPadding: const EdgeInsets.symmetric(horizontal: Gap.lg),
        iconColor: scheme.onSurface,
        titleTextStyle: text.bodyLarge?.copyWith(color: scheme.onSurface),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(Radii.xl)),
        ),
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: scheme.outlineVariant,
        shape: const RoundedRectangleBorder(borderRadius: Radii.sheet),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        actionTextColor: scheme.inversePrimary,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(Radii.md)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: qgo.line,
        circularTrackColor: Colors.transparent,
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : scheme.outline,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: scheme.onSurface,
        unselectedLabelColor: scheme.onSurfaceVariant,
        indicatorColor: scheme.primary,
        dividerColor: qgo.line,
        labelStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: text.titleSmall,
      ),
      dividerTheme: DividerThemeData(color: qgo.line, space: 1),
    );
  }

  /// Plus Jakarta Sans for everything; Instrument Serif for display and
  /// headline sizes (24px and up), the "big moments".
  static TextTheme _textTheme(TextTheme t) {
    TextStyle? serif(TextStyle? s, double spacing) => s?.copyWith(
      fontFamily: kSerifFamily,
      fontFamilyFallback: const [kFontFamily],
      fontWeight: FontWeight.w400,
      letterSpacing: spacing,
      height: 1.1,
    );
    return t.copyWith(
      displayLarge: serif(t.displayLarge, -1.5),
      displayMedium: serif(t.displayMedium, -1.2),
      displaySmall: serif(t.displaySmall, -1),
      headlineLarge: serif(t.headlineLarge, -0.8),
      headlineMedium: serif(t.headlineMedium, -0.6),
      headlineSmall: serif(t.headlineSmall, -0.4),
      titleLarge: t.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      titleMedium: t.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.1,
      ),
      titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      bodyLarge: t.bodyLarge?.copyWith(letterSpacing: 0, height: 1.45),
      bodyMedium: t.bodyMedium?.copyWith(letterSpacing: 0, height: 1.45),
      bodySmall: t.bodySmall?.copyWith(letterSpacing: 0.1, height: 1.4),
      labelLarge: t.labelLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
      labelMedium: t.labelMedium?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelSmall: t.labelSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
      ),
    );
  }
}
