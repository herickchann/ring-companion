import 'dart:math' as math;

import 'package:ring_companion/domain/models/samples.dart';

/// A trained gesture: a short window of accelerometer motion plus the summary
/// statistics used to match against it.
class GestureTemplate {
  const GestureTemplate({
    required this.name,
    required this.samples,
    required this.means,
    required this.ranges,
    this.action = '',
  });

  final String name;
  final List<AccelerometerSample> samples;

  /// Mean of each axis across the recording.
  final List<double> means;

  /// Peak-to-peak spread of each axis, which is what distinguishes a flick
  /// from a slow turn even when the mean orientation matches.
  final List<double> ranges;

  /// What triggering this gesture should do, chosen by the user.
  final String action;

  factory GestureTemplate.fromSamples(
    String name,
    List<AccelerometerSample> samples, {
    String action = '',
  }) {
    final axes = [
      samples.map((s) => s.x).toList(),
      samples.map((s) => s.y).toList(),
      samples.map((s) => s.z).toList(),
    ];
    return GestureTemplate(
      name: name,
      samples: samples,
      means: axes
          .map(
            (values) => values.isEmpty
                ? 0.0
                : values.reduce((a, b) => a + b) / values.length,
          )
          .toList(),
      ranges: axes
          .map(
            (values) => values.isEmpty
                ? 0.0
                : values.reduce(math.max) - values.reduce(math.min),
          )
          .toList(),
      action: action,
    );
  }
}

class GestureMatch {
  const GestureMatch({required this.template, required this.confidence});

  final GestureTemplate template;

  /// 0..1. Anything under the recogniser's threshold is reported but not
  /// treated as a trigger.
  final double confidence;
}

/// Matches a live window of motion against trained gestures.
///
/// Built for a 25–50 Hz stream. An R09 on RT09_3.10.22 sends about one frame a
/// second, too few to catch a gesture, so no screen links here. Matching
/// compares axis means and spreads rather than doing full time-warping —
/// cheap enough to run on every frame and stable against the ring rotating
/// slightly on the finger.
class GestureRecognizer {
  GestureRecognizer({
    this.windowSize = 40,
    this.threshold = 0.72,
    this.smoothing = 3,
    this.cooldown = const Duration(milliseconds: 900),
  });

  /// How many frames make up a comparison window.
  final int windowSize;

  /// Minimum confidence before a gesture counts as recognised.
  final double threshold;

  /// Moving-average width applied before matching, to damp sensor jitter.
  final int smoothing;

  /// Minimum gap between two triggers, so one motion fires once.
  final Duration cooldown;

  final List<AccelerometerSample> _window = [];
  DateTime? _lastTrigger;

  void reset() {
    _window.clear();
    _lastTrigger = null;
  }

  /// Feeds one frame. Returns a match only when confidence clears the
  /// threshold and the cooldown has elapsed.
  GestureMatch? add(
    AccelerometerSample sample,
    List<GestureTemplate> templates,
  ) {
    _window.add(sample);
    if (_window.length > windowSize) _window.removeAt(0);
    if (_window.length < windowSize || templates.isEmpty) return null;

    final now = sample.timestamp;
    final last = _lastTrigger;
    if (last != null && now.difference(last) < cooldown) return null;

    final best = match(_window, templates);
    if (best == null || best.confidence < threshold) return null;

    _lastTrigger = now;
    _window.clear();
    return best;
  }

  /// Scores [window] against every template and returns the closest.
  GestureMatch? match(
    List<AccelerometerSample> window,
    List<GestureTemplate> templates,
  ) {
    if (window.isEmpty || templates.isEmpty) return null;
    final candidate = GestureTemplate.fromSamples('', _smoothed(window));

    GestureMatch? best;
    for (final template in templates) {
      final confidence = _similarity(candidate, template);
      if (best == null || confidence > best.confidence) {
        best = GestureMatch(template: template, confidence: confidence);
      }
    }
    return best;
  }

  List<AccelerometerSample> _smoothed(List<AccelerometerSample> window) {
    if (smoothing <= 1 || window.length <= smoothing) return window;
    final result = <AccelerometerSample>[];
    for (var i = 0; i < window.length; i++) {
      final from = math.max(0, i - smoothing ~/ 2);
      final to = math.min(window.length, i + smoothing ~/ 2 + 1);
      final slice = window.sublist(from, to);
      result.add(
        AccelerometerSample(
          timestamp: window[i].timestamp,
          x: slice.map((s) => s.x).reduce((a, b) => a + b) / slice.length,
          y: slice.map((s) => s.y).reduce((a, b) => a + b) / slice.length,
          z: slice.map((s) => s.z).reduce((a, b) => a + b) / slice.length,
        ),
      );
    }
    return result;
  }

  /// Combines orientation agreement with motion-envelope agreement. Both must
  /// line up for a match, which is what stops a stationary hand held at the
  /// right angle from firing a flick.
  double _similarity(GestureTemplate a, GestureTemplate b) {
    var meanError = 0.0;
    var rangeError = 0.0;
    for (var axis = 0; axis < 3; axis++) {
      meanError += (a.means[axis] - b.means[axis]).abs();
      rangeError += (a.ranges[axis] - b.ranges[axis]).abs();
    }
    // Axis values are in G; a total error of 3 G across three axes is a
    // complete mismatch.
    final meanScore = (1 - (meanError / 3)).clamp(0.0, 1.0);
    final rangeScore = (1 - (rangeError / 4)).clamp(0.0, 1.0);
    return meanScore * 0.55 + rangeScore * 0.45;
  }
}
