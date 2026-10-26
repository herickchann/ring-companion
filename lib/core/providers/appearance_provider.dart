import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ring_companion/core/providers/app_providers.dart';
import 'package:ring_companion/core/theme/app_colors.dart';

/// Non-health preference: survives health-data deletion and needs no migration.
final appPaletteProvider = StreamProvider<AppPalette>((ref) {
  return ref
      .watch(appDatabaseProvider)
      .watchDocuments()
      .map((documents) {
        return documents
            .where((document) => document.key == 'appearance')
            .firstOrNull
            ?.payload;
      })
      .distinct()
      .map((payload) {
        if (payload == null) return AppPalette.navy;
        try {
          final value = jsonDecode(payload);
          return AppPalette.fromName(value is Map ? value['palette'] : null);
        } on FormatException {
          return AppPalette.navy;
        }
      });
});
