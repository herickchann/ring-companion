import 'dart:convert';
import 'package:ring_companion/data/local/app_database.dart';
import 'package:ring_companion/domain/models/journal_entry.dart';

class JournalRepository {
  const JournalRepository(this.database);
  final AppDatabase database;
  Future<List<JournalEntry>> entries() async {
    final rows = await database.documentsWithPrefix('journal:');
    final entries = <JournalEntry>[];
    for (final row in rows) {
      try {
        entries.add(
          JournalEntry.fromJson(
            (jsonDecode(row.payload) as Map).cast<String, dynamic>(),
          ),
        );
      } on Object {
        /* Preserve an unreadable row; do not invent its contents. */
      }
    }
    entries.sort((a, b) => b.at.compareTo(a.at));
    return entries;
  }

  Future<void> save(JournalEntry entry) async {
    if (entry.amount != null &&
        (!entry.amount!.isFinite || entry.amount! < 0)) {
      throw ArgumentError('Enter a finite positive amount.');
    }
    if (entry.kind == JournalKind.caffeine &&
        (entry.amount == null || entry.amount! > 1000)) {
      throw ArgumentError('Enter caffeine between 0 and 1000 mg.');
    }
    if ([JournalKind.energy, JournalKind.rested].contains(entry.kind) &&
        (entry.amount == null || entry.amount! < 1 || entry.amount! > 5)) {
      throw ArgumentError('Choose a rating from 1 to 5.');
    }
    if (entry.note.length > 500) {
      throw ArgumentError('Keep notes within 500 characters.');
    }
    await database.putDocument('journal:${entry.id}', entry.toJson());
  }

  Future<void> delete(String id) => database.removeDocument('journal:$id');
}
