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
  static const cardPadding = EdgeInsets.all(16);

  /// For a card that ends in a row or a text button. Those carry their own
  /// touch-target height, so a full inset under them reads as dead space.
  static const cardListPadding = EdgeInsets.fromLTRB(16, 16, 16, 4);

  /// For a card that is nothing but rows, which bring their own height.
  static const cardRowsPadding = EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 4,
  );

  /// Above and below the content of a row in a list.
  static const rowPadding = EdgeInsets.symmetric(vertical: 12);

  /// Padding for tabbed detail views that use a regular ListView.
  static const contentPadding = EdgeInsets.fromLTRB(gutter, 16, gutter, 48);

  /// Inside a bottom sheet, under its drag handle.
  static const sheetPadding = EdgeInsets.fromLTRB(gutter, 4, gutter, 24);

  /// Axis and tick labels, the one text allowed under the type scale.
  static const chartLabelSize = 11.0;

  /// A text button set in a column of text. Its label starts where the text
  /// above it does, and it keeps a full touch target.
  static final inlineAction = TextButton.styleFrom(
    padding: EdgeInsets.zero,
    minimumSize: const Size(0, 48),
  );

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

    // Sizes are explicit because the component themes below reuse these
    // styles, and Material only fills in missing sizes for the text theme
    // itself. Tracking is explicit because Material's is set for Roboto and
    // leaves Geist looking loose at reading sizes.
    final type = text.copyWith(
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
      // The title of a main tab.
      headlineLarge: text.headlineLarge?.copyWith(
        fontSize: 30,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.9,
        height: 1.2,
      ),
      headlineMedium: text.headlineMedium?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        letterSpacing: -1,
        height: 1.05,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineSmall: text.headlineSmall?.copyWith(
        fontSize: 24,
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
      // The title of a card.
      titleMedium: text.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        height: 1.35,
      ),
      // A heading inside a card, and the eyebrow over a figure.
      titleSmall: text.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        height: 1.4,
      ),
      // Row titles and lead sentences. Under the card title in size, so a
      // row never outranks the card it sits in.
      bodyLarge: text.bodyLarge?.copyWith(
        fontSize: 15,
        letterSpacing: -0.1,
        height: 1.45,
      ),
      bodyMedium: text.bodyMedium?.copyWith(
        fontSize: 14,
        letterSpacing: 0,
        height: 1.5,
      ),
      // Supporting text.
      bodySmall: text.bodySmall?.copyWith(
        fontSize: 13,
        letterSpacing: 0,
        color: colors.inkMuted,
        height: 1.4,
      ),
      labelLarge: text.labelLarge?.copyWith(fontSize: 14, letterSpacing: -0.1),
      // The eyebrow. Still here, but reserved for the label directly above
      // a figure, where its job is to be read second.
      labelSmall: text.labelSmall?.copyWith(
        fontSize: 12,
        letterSpacing: 0,
        fontWeight: FontWeight.w600,
        color: colors.inkFaint,
      ),
    );

    return base.copyWith(
      extensions: [colors],
      textTheme: type,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.ground,
        surfaceTintColor: Colors.transparent,
        foregroundColor: colors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: type.titleLarge?.copyWith(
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
        titleTextStyle: type.bodyLarge?.copyWith(
          fontWeight: FontWeight.w500,
          color: colors.ink,
        ),
        subtitleTextStyle: type.bodySmall,
        horizontalTitleGap: 12,
        minLeadingWidth: 20,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.surfaceRaised,
        contentTextStyle: type.bodyMedium,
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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
        // The track runs the width of the text around it.
        padding: const EdgeInsets.symmetric(vertical: 16),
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
        titleTextStyle: type.titleLarge?.copyWith(color: colors.ink),
        contentTextStyle: type.bodyMedium?.copyWith(color: colors.inkMuted),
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
