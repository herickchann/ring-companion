import 'package:ring_companion/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Shared type, spacing, surfaces and controls for the Soft layers design.
/// Health colours are semantic; interface accents come from the chosen palette.
class AppTheme {
  AppTheme._();

  /// The interface face.
  static const family = 'Geist';

  /// The face for figures that are read as measurements.
  static const numeralFamily = family;

  /// The page gutter. Every screen's text starts here; charts are free to run
  /// past it to the screen edge.
  static const gutter = 20.0;
  static const cardRadius = 22.0;
  static const controlRadius = 12.0;
  static const sheetRadius = 28.0;

  /// Shared insets for frosted cards, inside the page gutter.
  static const cardPadding = EdgeInsets.all(18);

  /// Padding for tabbed detail views that use a regular ListView.
  static const contentPadding = EdgeInsets.fromLTRB(gutter, 14, gutter, 52);

  /// Re-sets [style] in the numeral face.
  ///
  /// Applied at the call site rather than baked into the display and headline
  /// steps, because those same steps also carry prose — onboarding's headings
  /// sit on them, and a monospaced sentence reads as a mistake. Anything that
  /// is a quantity uses this; anything that is a sentence does not.
  static TextStyle? numeral(TextStyle? style) => style?.copyWith(
    fontFamily: numeralFamily,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static ThemeData get dark => _build(Brightness.dark, AppColors.dark);
  static ThemeData get light => _build(Brightness.light, AppColors.lightTheme);

  static ThemeData forPalette(AppPalette palette, Brightness brightness) =>
      _build(brightness, AppColors.forPalette(palette, brightness));

  static ThemeData _build(Brightness brightness, AppColors colors) {
    final isDark = brightness == Brightness.dark;

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: family,
      scaffoldBackgroundColor: colors.ground,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.accent,
        onPrimary: colors.onAccent,
        secondary: colors.accent,
        onSecondary: colors.onAccent,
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
          colors.accent.withValues(alpha: isDark ? 0.16 : 0.12),
          colors.surface,
        ),
        onSecondaryContainer: colors.accent,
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
          letterSpacing: -1.8,
          height: 1.1,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        displayMedium: text.displayMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -1.4,
          height: 1.1,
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
          fontSize: 20,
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
          fontSize: 12,
          letterSpacing: 0.1,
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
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
            fontSize: 12,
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
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
          ),
          textStyle: const TextStyle(
            fontFamily: family,
            fontWeight: FontWeight.w600,
            fontSize: 15,
            letterSpacing: -0.1,
          ),
        ).copyWith(elevation: const WidgetStatePropertyAll(0)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          foregroundColor: colors.ink,
          side: BorderSide(color: colors.lineStrong),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(controlRadius),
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
              ? (colors.onAccent)
              : colors.inkFaint,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.accent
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
        color: colors.accent,
        linearTrackColor: colors.surfaceRaised,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.accent,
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
            TextStyle(
              fontFamily: family,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.surfaceRaised,
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        selectedColor: colors.accent,
        side: BorderSide.none,
        labelStyle: TextStyle(
          fontFamily: family,
          color: colors.ink,
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: family,
          color: colors.onAccent,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        shape: const StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceRaised,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: colors.accent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: colors.alert),
        ),
        labelStyle: TextStyle(color: colors.inkMuted),
        hintStyle: TextStyle(color: colors.inkFaint),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: colors.accent,
        inactiveTrackColor: colors.surfaceRaised,
        thumbColor: colors.accent,
        overlayColor: colors.accent.withValues(alpha: 0.12),
        trackHeight: 5,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colors.accent,
        unselectedLabelColor: colors.inkMuted,
        dividerColor: colors.line,
        indicatorColor: colors.accent,
        labelStyle: const TextStyle(
          fontFamily: family,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: family,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        iconColor: colors.accent,
        collapsedIconColor: colors.inkMuted,
        expansionAnimationStyle: const AnimationStyle(
          duration: Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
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
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(sheetRadius),
          ),
        ),
      ),
    );
  }
}
