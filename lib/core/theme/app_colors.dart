import 'package:flutter/material.dart';

/// Domain colours, borrowed from hypnogram convention so a hue always means
/// the same thing: the colour of REM sleep in a chart is the colour of the
/// sleep score ring and the sleep tab.
///
/// The neutrals are warm rather than blue. A health app is read last thing at
/// night and first thing in the morning, and a cold navy at both ends of the
/// day reads as a dashboard; paper and ink read as something you sit with.
/// The domain hues are held one step back from full saturation for the same
/// reason — they have to survive being the only colour on a page of type.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.ground,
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
    ground: Color(0xFF0D0D0F),
    surface: Color(0xFF16161A),
    surfaceRaised: Color(0xFF1E1E23),
    line: Color(0xFF26262C),
    lineStrong: Color(0xFF33333B),
    ink: Color(0xFFF0EFEC),
    inkMuted: Color(0xFFA09E99),
    inkFaint: Color(0xFF96938E),
    deep: Color(0xFF4FC6A4),
    rem: Color(0xFF8B7FE0),
    light: Color(0xFF5E93D6),
    awake: Color(0xFFE2A063),
    alert: Color(0xFFD9707E),
  );

  static const lightTheme = AppColors(
    ground: Color(0xFFFBFAF7),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFF1EFE9),
    line: Color(0xFFE5E2DA),
    lineStrong: Color(0xFFD3CFC4),
    ink: Color(0xFF171614),
    inkMuted: Color(0xFF55524C),
    inkFaint: Color(0xFF716D65),
    // Darkened for contrast on paper rather than reused from the dark set.
    deep: Color(0xFF0E8F76),
    rem: Color(0xFF5F4FCC),
    light: Color(0xFF2F66BE),
    awake: Color(0xFFB4740F),
    alert: Color(0xFFC4485A),
  );

  @override
  AppColors copyWith({
    Color? ground,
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

extension AppColorsContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.dark;

  /// The colour of the absence of light on this ground. A grey shadow on a
  /// dark page looks like fog; on paper, pure black looks like soot.
  Color get shadowInk => Theme.of(this).brightness == Brightness.dark
      ? Colors.black
      : const Color(0xFF2A2620);
}
