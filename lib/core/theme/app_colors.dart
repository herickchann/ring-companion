import 'package:flutter/material.dart';

enum AppPalette {
  navy('Navy'),
  forest('Forest'),
  plum('Plum'),
  graphite('Graphite'),
  classic('Classic'),
  ocean('Ocean'),
  sand('Sand'),
  rose('Rose');

  const AppPalette(this.label);
  final String label;

  static AppPalette fromName(Object? name) =>
      values.where((palette) => palette.name == name).firstOrNull ??
      AppPalette.navy;
}

/// Domain colours, borrowed from hypnogram convention so a hue always means
/// the same thing: the colour of REM sleep in a chart is the colour of the
/// sleep score ring and the sleep tab.
///
/// Navy is the default interface palette. Alternative palettes keep the same
/// health colours, so a reading never changes meaning with appearance.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.ground,
    required this.accent,
    required this.onAccent,
    required this.surface,
    required this.surfaceRaised,
    required this.line,
    required this.lineStrong,
    required this.ink,
    required this.inkMuted,
    required this.inkFaint,
    required this.deep,
    required this.rem,
    required this.light,
    required this.awake,
    required this.alert,
  });

  /// Interface identity, independent of health and sleep-stage colours.
  final Color accent;
  final Color onAccent;
  final Color ground;
  final Color surface;
  final Color surfaceRaised;

  /// Hairlines: the rule under a section title, dividers inside a list.
  final Color line;

  /// The rule that separates one section of a page from the next, and so has
  /// to be visible rather than merely present.
  final Color lineStrong;

  final Color ink;
  final Color inkMuted;
  final Color inkFaint;

  /// Deep sleep, and by extension readiness.
  final Color deep;

  /// REM sleep, and by extension the sleep score.
  final Color rem;

  /// Light sleep, and by extension vitals.
  final Color light;

  /// Awake, and by extension activity.
  final Color awake;

  final Color alert;

  Color get readiness => deep;
  Color get sleep => rem;
  Color get activity => awake;
  Color get vitals => light;

  static const dark = AppColors(
    ground: Color(0xFF0C1424),
    accent: Color(0xFF9DBDFF),
    onAccent: Color(0xFF10213F),
    surface: Color(0xFF162238),
    surfaceRaised: Color(0xFF20304B),
    line: Color(0xFF263650),
    lineStrong: Color(0xFF3B4E6B),
    ink: Color(0xFFF0F4FC),
    inkMuted: Color(0xFFB0BED3),
    inkFaint: Color(0xFFA2B1CA),
    deep: Color(0xFF4FC6A4),
    rem: Color(0xFF8B7FE0),
    light: Color(0xFF5E93D6),
    awake: Color(0xFFE2A063),
    alert: Color(0xFFD9707E),
  );

  static const lightTheme = AppColors(
    ground: Color(0xFFF2F5FA),
    accent: Color(0xFF31568F),
    onAccent: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFE7EDF6),
    line: Color(0xFFDEE5F0),
    lineStrong: Color(0xFFBECBE0),
    ink: Color(0xFF16243B),
    inkMuted: Color(0xFF52627A),
    inkFaint: Color(0xFF576780),
    // Darkened for contrast on paper rather than reused from the dark set.
    deep: Color(0xFF0E8F76),
    rem: Color(0xFF5F4FCC),
    light: Color(0xFF2F66BE),
    awake: Color(0xFFB4740F),
    alert: Color(0xFFC4485A),
  );

  /// Each palette changes the interface only. Metric colours keep their meaning.
  static AppColors forPalette(AppPalette palette, Brightness brightness) {
    final darkMode = brightness == Brightness.dark;
    final base = darkMode ? dark : lightTheme;
    if (palette == AppPalette.navy) return base;
    final additional = _additionalTones(palette, darkMode);
    if (additional != null) {
      return base.copyWith(
        ground: additional.ground,
        surface: additional.surface,
        surfaceRaised: additional.raised,
        ink: additional.ink,
        inkMuted: additional.muted,
        inkFaint: additional.muted,
        accent: additional.accent,
        onAccent: darkMode ? additional.ground : Colors.white,
        line: Color.lerp(additional.surface, additional.ink, 0.10),
        lineStrong: Color.lerp(additional.surface, additional.ink, 0.24),
      );
    }
    final hue = switch (palette) {
      AppPalette.forest => 155.0,
      AppPalette.plum => 276.0,
      AppPalette.graphite => 220.0,
      _ => 218.0,
    };
    final saturation = palette == AppPalette.graphite ? 0.04 : 0.20;
    Color neutral(double lightness) =>
        HSLColor.fromAHSL(1, hue, saturation, lightness).toColor();
    final accent = switch (palette) {
      AppPalette.navy => base.accent,
      AppPalette.forest =>
        darkMode ? const Color(0xFF88DDB5) : const Color(0xFF236448),
      AppPalette.plum =>
        darkMode ? const Color(0xFFD3B1F4) : const Color(0xFF714497),
      AppPalette.graphite =>
        darkMode ? const Color(0xFFCBD4E4) : const Color(0xFF475569),
      _ => base.accent,
    };
    return base.copyWith(
      ground: neutral(darkMode ? 0.075 : 0.96),
      surface: darkMode ? neutral(0.12) : const Color(0xFFFFFFFF),
      surfaceRaised: neutral(darkMode ? 0.18 : 0.92),
      line: neutral(darkMode ? 0.21 : 0.87),
      lineStrong: neutral(darkMode ? 0.30 : 0.76),
      ink: neutral(darkMode ? 0.95 : 0.13),
      inkMuted: neutral(darkMode ? 0.73 : 0.36),
      inkFaint: neutral(darkMode ? 0.67 : 0.36),
      accent: accent,
      onAccent: darkMode ? neutral(0.10) : const Color(0xFFFFFFFF),
    );
  }

  @override
  AppColors copyWith({
    Color? ground,
    Color? accent,
    Color? onAccent,
    Color? surface,
    Color? surfaceRaised,
    Color? line,
    Color? lineStrong,
    Color? ink,
    Color? inkMuted,
    Color? inkFaint,
    Color? deep,
    Color? rem,
    Color? light,
    Color? awake,
    Color? alert,
  }) {
    return AppColors(
      ground: ground ?? this.ground,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      line: line ?? this.line,
      lineStrong: lineStrong ?? this.lineStrong,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      inkFaint: inkFaint ?? this.inkFaint,
      deep: deep ?? this.deep,
      rem: rem ?? this.rem,
      light: light ?? this.light,
      awake: awake ?? this.awake,
      alert: alert ?? this.alert,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      ground: Color.lerp(ground, other.ground, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      line: Color.lerp(line, other.line, t)!,
      lineStrong: Color.lerp(lineStrong, other.lineStrong, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      inkFaint: Color.lerp(inkFaint, other.inkFaint, t)!,
      deep: Color.lerp(deep, other.deep, t)!,
      rem: Color.lerp(rem, other.rem, t)!,
      light: Color.lerp(light, other.light, t)!,
      awake: Color.lerp(awake, other.awake, t)!,
      alert: Color.lerp(alert, other.alert, t)!,
    );
  }
}

/// Ground, card, raised control, primary text, secondary text and accent.
class _PaletteTones {
  const _PaletteTones(
    this.ground,
    this.surface,
    this.raised,
    this.ink,
    this.muted,
    this.accent,
  );
  final Color ground;
  final Color surface;
  final Color raised;
  final Color ink;
  final Color muted;
  final Color accent;
}

_PaletteTones? _additionalTones(AppPalette palette, bool dark) =>
    switch ((palette, dark)) {
      (AppPalette.classic, false) => const _PaletteTones(
        Color(0xFFF5F5F5),
        Color(0xFFFFFFFF),
        Color(0xFFE7E7E7),
        Color(0xFF181818),
        Color(0xFF595959),
        Color(0xFF343434),
      ),
      (AppPalette.classic, true) => const _PaletteTones(
        Color(0xFF101010),
        Color(0xFF1C1C1C),
        Color(0xFF292929),
        Color(0xFFF4F4F4),
        Color(0xFFB5B5B5),
        Color(0xFFE0E0E0),
      ),
      (AppPalette.ocean, false) => const _PaletteTones(
        Color(0xFFF0F7F8),
        Color(0xFFFFFFFF),
        Color(0xFFDCECEF),
        Color(0xFF142C33),
        Color(0xFF49636B),
        Color(0xFF216878),
      ),
      (AppPalette.ocean, true) => const _PaletteTones(
        Color(0xFF0B1B20),
        Color(0xFF142C33),
        Color(0xFF213E47),
        Color(0xFFEAF4F6),
        Color(0xFFA7C2C9),
        Color(0xFF8FD1DE),
      ),
      (AppPalette.sand, false) => const _PaletteTones(
        Color(0xFFF7F3EC),
        Color(0xFFFFFCF6),
        Color(0xFFEBE2D5),
        Color(0xFF332A20),
        Color(0xFF6B5C4D),
        Color(0xFF785A33),
      ),
      (AppPalette.sand, true) => const _PaletteTones(
        Color(0xFF1B1713),
        Color(0xFF2A241D),
        Color(0xFF3C3328),
        Color(0xFFF4EEE5),
        Color(0xFFC5B7A5),
        Color(0xFFDCC398),
      ),
      (AppPalette.rose, false) => const _PaletteTones(
        Color(0xFFFAF2F4),
        Color(0xFFFFFBFC),
        Color(0xFFEEDFE5),
        Color(0xFF35232C),
        Color(0xFF715563),
        Color(0xFF8B4968),
      ),
      (AppPalette.rose, true) => const _PaletteTones(
        Color(0xFF1E141A),
        Color(0xFF2D2029),
        Color(0xFF402D38),
        Color(0xFFF6EDF2),
        Color(0xFFCAB0BF),
        Color(0xFFE3ADC7),
      ),
      _ => null,
    };

extension AppColorsContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.dark;

  /// The colour of the absence of light on this ground. A grey shadow on a
  /// dark page looks like fog; on paper, pure black looks like soot.
  Color get shadowInk => Theme.of(this).brightness == Brightness.dark
      ? Colors.black
      : const Color(0xFF2A2620);
}
