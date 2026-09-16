import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Physical feedback, kept in one place so the vocabulary stays small.
///
/// Four events, and the difference between them is meant to be felt: a tap is
/// not a landing, and a landing is not a warning. Reaching for
/// [HapticFeedback] directly at call sites is how an app ends up buzzing the
/// same way for a tab change and a factory reset.
///
/// Desktop has no haptic engine, so every call is a silent no-op there rather
/// than an error — callers never have to ask which platform they are on.
class Haptics {
  Haptics._();

  static bool get _available =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android;

  /// A control was chosen: tab change, segment, chip, list row.
  static void tap() {
    if (_available) HapticFeedback.selectionClick();
  }

  /// Something arrived: a score ring finished drawing, a live reading landed.
  static void land() {
    if (_available) HapticFeedback.lightImpact();
  }

  /// A whole operation finished: a sync completed, a ring paired.
  static void success() {
    if (_available) HapticFeedback.mediumImpact();
  }

  /// A destructive step, or an action the ring refused.
  static void warn() {
    if (_available) HapticFeedback.heavyImpact();
  }
}
