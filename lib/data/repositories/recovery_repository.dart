import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/recovery_check_in.dart';
import 'dart:convert';

class RecoveryRepository {
  const RecoveryRepository(this.database);
  final AppDatabase database;
  Future<List<RecoveryCheckIn>> entries() async {
    final result = <RecoveryCheckIn>[];
    for (final row in await database.documentsWithPrefix(
      'recovery-check-in:',
    )) {
      if (row.key.contains(':revision:')) continue;
      try {
        result.add(
          RecoveryCheckIn.fromJson(
            (jsonDecode(row.payload) as Map).cast<String, dynamic>(),
          ),
        );
      } on Object {
        // Preserve unknown or damaged versions for export; never invent labels.
      }
    }
    return result..sort((a, b) => a.day.compareTo(b.day));
  }

  Future<void> save(RecoveryCheckIn entry) async {
    if (entry.fatigue < 0 ||
        entry.fatigue > 3 ||
        entry.stress < 0 ||
        entry.stress > 2 ||
        entry.note.length > 500) {
      throw ArgumentError(
        'Choose valid ratings and keep notes within 500 characters.',
      );
    }
    await database.transaction(() async {
      final previous = await database.document(entry.key);
      final value = entry.toJson();
      if (previous != null) {
        // Preserve what was known before the original response, even after sync.
        value['assessment'] = previous['assessment'];
        value['recordedAt'] = previous['recordedAt'];
        value['utcOffsetMinutes'] = previous['utcOffsetMinutes'];
        value['viewedScore'] = previous['viewedScore'];
        value['correctedAt'] = DateTime.now().toUtc().toIso8601String();
        await database.putDocument(
          '${entry.key}:revision:${DateTime.now().microsecondsSinceEpoch}',
          previous,
        );
      }
      await database.putDocument(entry.key, value);
    });
  }
}
