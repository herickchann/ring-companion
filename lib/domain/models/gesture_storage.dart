import 'dart:convert';

import 'package:colmi_portal/domain/services/gesture_recognizer.dart';

/// Serialises trained gestures to JSON for local persistence.
class StoredGestureTemplate {
  const StoredGestureTemplate({
    required this.name,
    required this.means,
    required this.ranges,
    this.action = '',
  });

  final String name;
  final List<double> means;
  final List<double> ranges;
  final String action;

  GestureTemplate toTemplate() => GestureTemplate(
        name: name,
        samples: const [],
        means: means,
        ranges: ranges,
        action: action,
      );

  factory StoredGestureTemplate.fromTemplate(GestureTemplate template) {
    return StoredGestureTemplate(
      name: template.name,
      means: template.means,
      ranges: template.ranges,
      action: template.action,
    );
  }

  factory StoredGestureTemplate.fromJson(Map<String, dynamic> json) {
    return StoredGestureTemplate(
      name: json['name'] as String? ?? '',
      means: (json['means'] as List<dynamic>? ?? const [])
          .map((v) => (v as num).toDouble())
          .toList(),
      ranges: (json['ranges'] as List<dynamic>? ?? const [])
          .map((v) => (v as num).toDouble())
          .toList(),
      action: json['action'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'means': means,
        'ranges': ranges,
        'action': action,
      };
}

List<GestureTemplate> decodeGestureTemplates(String json) {
  if (json.trim().isEmpty) return const [];
  try {
    final decoded = jsonDecode(json);
    if (decoded is! List<dynamic>) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(StoredGestureTemplate.fromJson)
        .where((g) => g.name.isNotEmpty && g.means.length == 3)
        .map((g) => g.toTemplate())
        .toList();
  } on Object {
    return const [];
  }
}

String encodeGestureTemplates(List<GestureTemplate> templates) {
  return jsonEncode(
    templates.map(StoredGestureTemplate.fromTemplate).map((g) => g.toJson()),
  );
}
