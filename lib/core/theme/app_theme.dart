import 'package:material_ui/material_ui.dart';

import 'status_colors.dart';
import 'tokens.dart';

/// qGo's typeface, bundled in `assets/fonts` (SIL Open Font License).
const String kFontFamily = 'PlusJakartaSans';

/// Monochrome palette: black, white and a few neutral greys. No hue anywhere,
/// so status is told apart by weight, labels and icons (see [StatusColors]).
abstract final class Mono {
  static const black = Color(0xFF0A0A0A);
  static const white = Color(0xFFFFFFFF);
  static const offWhite = Color(0xFFFAFAFA);

  static const grey50 = Color(0xFFFAFAFA);
  static const grey100 = Color(0xFFF5F5F5);
  static const grey150 = Color(0xFFEFEFEF);
  static const grey200 = Color(0xFFE8E8E8);
  static const grey250 = Color(0xFFE5E5E5);
  static const grey400 = Color(0xFFA3A3A3);
  static const grey500 = Color(0xFF8C8C8C);
  static const grey600 = Color(0xFF595959);
  static const grey700 = Color(0xFF404040);
  static const grey750 = Color(0xFF737373);
  static const grey800 = Color(0xFF262626);
  static const grey850 = Color(0xFF1F1F1F);
  static const grey875 = Color(0xFF171717);
  static const grey900 = Color(0xFF121212);
  static const grey825 = Color(0xFF292929);
  static const grey780 = Color(0xFF2E2E2E);
}

abstract final class AppTheme {
  static ThemeData get light => _build(_lightScheme);
  static ThemeData get dark => _build(_darkScheme);

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Mono.black,
    onPrimary: Mono.white,
    primaryContainer: Mono.grey200,
    onPrimaryContainer: Mono.black,
    secondary: Mono.grey600,
    onSecondary: Mono.white,
    secondaryContainer: Mono.grey150,
    onSecondaryContainer: Mono.black,
    tertiary: Mono.grey600,
    onTertiary: Mono.white,
    tertiaryContainer: Mono.grey150,
    onTertiaryContainer: Mono.black,
    error: Mono.black,
    onError: Mono.white,
    errorContainer: Mono.grey150,
    onErrorContainer: Mono.black,
    surface: Mono.white,
    onSurface: Mono.black,
    onSurfaceVariant: Mono.grey600,
    surfaceDim: Mono.grey150,
    surfaceBright: Mono.white,
    surfaceContainerLowest: Mono.white,
    surfaceContainerLow: Mono.grey50,
    surfaceContainer: Mono.grey100,
    surfaceContainerHigh: Mono.grey150,
    surfaceContainerHighest: Mono.grey200,
    // Input and control outlines keep 3:1 against white (WCAG 1.4.11);
    // hairlines between content use the lighter variant.
    outline: Mono.grey500,
    outlineVariant: Mono.grey250,
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Mono.black,
    onInverseSurface: Mono.offWhite,
    inversePrimary: Mono.white,
    surfaceTint: Color(0x00000000),
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Mono.offWhite,
    onPrimary: Mono.black,
    primaryContainer: Mono.grey800,
    onPrimaryContainer: Mono.offWhite,
    secondary: Mono.grey400,
    onSecondary: Mono.black,
    secondaryContainer: Mono.grey780,
    onSecondaryContainer: Mono.offWhite,
    tertiary: Mono.grey400,
    onTertiary: Mono.black,
    tertiaryContainer: Mono.grey780,
    onTertiaryContainer: Mono.offWhite,
    error: Mono.offWhite,
    onError: Mono.black,
    errorContainer: Mono.grey780,
    onErrorContainer: Mono.offWhite,
    surface: Mono.black,
    onSurface: Mono.offWhite,
    onSurfaceVariant: Mono.grey400,
    surfaceDim: Mono.black,
    surfaceBright: Mono.grey825,
    surfaceContainerLowest: Color(0xFF000000),
    surfaceContainerLow: Mono.grey900,
    surfaceContainer: Mono.grey875,
    surfaceContainerHigh: Mono.grey850,
    surfaceContainerHighest: Mono.grey825,
    outline: Mono.grey750,
    outlineVariant: Mono.grey800,
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Mono.offWhite,
    onInverseSurface: Mono.black,
    inversePrimary: Mono.black,
    surfaceTint: Color(0x00000000),
  );

  static ThemeData _build(ColorScheme scheme) {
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

    const buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(Radii.md)),
    );
    const buttonMinSize = Size(TapTarget.min, TapTarget.min);
    const buttonPadding = EdgeInsets.symmetric(horizontal: Gap.xl);
    final hairline = BorderSide(color: scheme.outlineVariant);
    const inputRadius = BorderRadius.all(Radius.circular(Radii.md));

    return base.copyWith(
      extensions: [
        brightness == Brightness.light ? StatusColors.light : StatusColors.dark,
      ],
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text,
      iconTheme: IconThemeData(color: scheme.onSurface, size: 22),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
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
          shape: buttonShape,
          elevation: 0,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonMinSize,
          padding: buttonPadding,
          shape: buttonShape,
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: buttonMinSize,
          shape: buttonShape,
          foregroundColor: scheme.onSurface,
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
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        // A ring in the page colour keeps it apart from same-coloured
        // buttons scrolling underneath (monochrome has no accent to do it).
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(Radii.lg)),
          side: BorderSide(color: scheme.surface, width: 3),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        // Let errors and hints wrap instead of ending in "…" with large text.
        errorMaxLines: 6,
        helperMaxLines: 2,
        filled: false,
        border: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: scheme.onSurface, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: scheme.onSurface, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: scheme.onSurface, width: 2),
        ),
        errorStyle: text.bodySmall?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: TextStyle(color: scheme.onSurface),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Gap.lg,
          vertical: Gap.lg,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: buttonMinSize,
          side: BorderSide(color: scheme.outline),
          selectedBackgroundColor: scheme.onSurface,
          selectedForegroundColor: scheme.surface,
          textStyle: text.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surface,
        selectedColor: scheme.secondaryContainer,
        labelStyle: text.labelLarge?.copyWith(color: scheme.onSurface),
        shape: const RoundedRectangleBorder(borderRadius: Radii.chip),
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: Gap.md,
        contentPadding: const EdgeInsets.symmetric(horizontal: Gap.lg),
        iconColor: scheme.onSurface,
        titleTextStyle: text.bodyLarge?.copyWith(color: scheme.onSurface),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.secondaryContainer,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected)
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(Radii.xl)),
          side: hairline,
        ),
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: scheme.outlineVariant,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        actionTextColor: scheme.onInverseSurface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(Radii.md)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.onSurface,
        linearTrackColor: scheme.surfaceContainerHighest,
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
        indicatorColor: scheme.onSurface,
        dividerColor: scheme.outlineVariant,
        labelStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: text.titleSmall,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    );
  }

  /// Plus Jakarta Sans throughout: tight, heavy headings and calm body text.
  static TextTheme _textTheme(TextTheme t) {
    TextStyle? heading(TextStyle? s, FontWeight w, double spacing) =>
        s?.copyWith(fontWeight: w, letterSpacing: spacing, height: 1.15);
    return t.copyWith(
      displayLarge: heading(t.displayLarge, FontWeight.w800, -1.5),
      displayMedium: heading(t.displayMedium, FontWeight.w800, -1.2),
      displaySmall: heading(t.displaySmall, FontWeight.w800, -1),
      headlineLarge: heading(t.headlineLarge, FontWeight.w800, -0.8),
      headlineMedium: heading(t.headlineMedium, FontWeight.w800, -0.6),
      headlineSmall: heading(t.headlineSmall, FontWeight.w700, -0.4),
      titleLarge: heading(t.titleLarge, FontWeight.w700, -0.3),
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
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    );
  }
}
