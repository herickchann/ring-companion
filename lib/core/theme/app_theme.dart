import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Two complete themes rather than one inverted.
///
/// The scale is editorial: one large figure per section, a confident
/// sentence-case title above it, and a great deal of air. Borders and fills
/// are spent sparingly — a page holds together through rules and rhythm, not
/// through putting every paragraph in a box.
///
/// Numerals are tabular everywhere — a score that animates from 0 to 84 must
/// not jitter as the digits change width.
class AppTheme {
  AppTheme._();

  /// The interface face.
  static const family = 'Geist';

  /// The face for figures that are read as measurements.
  static const numeralFamily = 'GeistMono';

  /// The page gutter. Every screen's text starts here; charts are free to run
  /// past it to the screen edge.
  static const gutter = 22.0;

  /// Padding for tabbed detail views that use a regular ListView.
  static const contentPadding = EdgeInsets.fromLTRB(gutter, 14, gutter, 52);

  /// Re-sets [style] in the numeral face.
  ///
  /// Applied at the call site rather than baked into the display and headline
  /// steps, because those same steps also carry prose — onboarding's headings
  /// sit on them, and a monospaced sentence reads as a mistake. Anything that
  /// is a quantity uses this; anything that is a sentence does not.
  static TextStyle? numeral(TextStyle? style) =>
      style?.copyWith(fontFamily: numeralFamily);

  static ThemeData get dark => _build(Brightness.dark, AppColors.dark);
  static ThemeData get light => _build(Brightness.light, AppColors.lightTheme);

  static ThemeData _build(Brightness brightness, AppColors colors) {
    final isDark = brightness == Brightness.dark;

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: family,
      scaffoldBackgroundColor: colors.ground,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.deep,
        onPrimary: isDark ? const Color(0xFF05231C) : Colors.white,
        secondary: colors.rem,
        onSecondary: Colors.white,
        error: colors.alert,
        onError: Colors.white,
        surface: colors.surface,
        onSurface: colors.ink,
        surfaceContainerHighest: colors.surfaceRaised,
        outline: colors.line,
        // Tonal buttons take their fill from secondaryContainer, and leaving
        // that at the Material default is why every secondary action in the
        // app rendered violet while the accent everywhere else was teal — the
        // main button on a screen was the one colour that appeared nowhere
        // else in it. Blended rather than translucent so the fill stays
        // constant over whichever surface it lands on.
        secondaryContainer: Color.alphaBlend(
          colors.deep.withValues(alpha: isDark ? 0.16 : 0.12),
          colors.surface,
        ),
        onSecondaryContainer: colors.deep,
      ),
    );

    final text = base.textTheme.apply(
      bodyColor: colors.ink,
      displayColor: colors.ink,
      fontFamily: family,
      fontFamilyFallback: const ['SF Pro Text', 'Roboto'],
    );

    return base.copyWith(
      extensions: [colors],
      textTheme: text.copyWith(
        // The hero figure of a screen. Large type needs proportionally
        // tighter tracking than Material's scale gives it — at these sizes
        // the stock spacing reads as gappy rather than generous.
        displayLarge: text.displayLarge?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -3,
          height: 0.95,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        displayMedium: text.displayMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -2.2,
          height: 0.95,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        displaySmall: text.displaySmall?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -1.6,
          height: 1,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        headlineMedium: text.headlineMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -1,
          height: 1.05,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        headlineSmall: text.headlineSmall?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.7,
          height: 1.1,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        // Section titles. Sentence case at a readable size, rather than the
        // 11pt tracked-out capitals this app used to head every block with —
        // those read as form-field labels, and a section is not a field.
        titleLarge: text.titleLarge?.copyWith(
          fontSize: 21,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.5,
          height: 1.2,
        ),
        titleMedium: text.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        // The eyebrow. Still here, but reserved for the label directly above
        // a figure, where its job is to be read second.
        labelSmall: text.labelSmall?.copyWith(
          fontSize: 10.5,
          letterSpacing: 1.1,
          fontWeight: FontWeight.w600,
          color: colors.inkFaint,
        ),
        bodyLarge: text.bodyLarge?.copyWith(height: 1.45),
        bodyMedium: text.bodyMedium?.copyWith(height: 1.55),
        bodySmall: text.bodySmall?.copyWith(
          color: colors.inkMuted,
          height: 1.5,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.ground,
        surfaceTintColor: Colors.transparent,
        foregroundColor: colors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          color: colors.ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      dividerTheme: DividerThemeData(
        color: colors.line,
        space: 1,
        thickness: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        // The bar sits on the page rather than on a slab of its own colour.
        // A filled tray at the bottom of every screen is a band of furniture
        // the content has to end above; a hairline does the same job.
        backgroundColor: colors.ground,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        elevation: 0,
        height: 62,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
            color: states.contains(WidgetState.selected)
                ? colors.ink
                : colors.inkFaint,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? colors.ink
                : colors.inkFaint,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              minimumSize: const Size(0, 52),
              shadowColor: colors.deep.withValues(alpha: 0.38),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontFamily: family,
                fontWeight: FontWeight.w600,
                fontSize: 15,
                letterSpacing: -0.1,
              ),
            ).copyWith(
              elevation: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) return 0;
                if (states.contains(WidgetState.pressed)) return 1;
                if (states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.focused)) {
                  return 5;
                }
                return 3;
              }),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          foregroundColor: colors.ink,
          side: BorderSide(color: colors.lineStrong),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: family,
            fontWeight: FontWeight.w600,
            fontSize: 15,
            letterSpacing: -0.1,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? (isDark ? const Color(0xFF05231C) : Colors.white)
              : colors.inkFaint,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.deep
              : colors.surfaceRaised,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : colors.line,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colors.inkMuted,
        titleTextStyle: text.bodyLarge?.copyWith(
          fontWeight: FontWeight.w500,
          color: colors.ink,
        ),
        subtitleTextStyle: text.bodySmall,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.surfaceRaised,
        contentTextStyle: TextStyle(color: colors.ink),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.deep,
        linearTrackColor: colors.surfaceRaised,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.deep,
          textStyle: const TextStyle(
            fontFamily: family,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: colors.inkMuted),
      ),
      // Segmented controls carry the range pickers on Trends and Sleep. Left
      // at the default they arrive as a Material pill in the wrong accent
      // with a check mark that shifts the labels as you tap between them.
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.surfaceRaised
                : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.ink
                : colors.inkFaint,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: colors.line)),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.transparent,
        selectedColor: Color.alphaBlend(
          colors.deep.withValues(alpha: isDark ? 0.18 : 0.13),
          colors.ground,
        ),
        side: BorderSide(color: colors.line),
        labelStyle: TextStyle(
          color: colors.ink,
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
        shape: const StadiumBorder(),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: text.titleLarge?.copyWith(
          fontSize: 19,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          color: colors.ink,
        ),
        contentTextStyle: text.bodyMedium?.copyWith(color: colors.inkMuted),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: colors.lineStrong,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
    );
  }
}
