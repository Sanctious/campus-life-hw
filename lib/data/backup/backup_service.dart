import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../db/app_database.dart';
import '../db/seed.dart';
import 'backup_codec.dart';

/// Export / import / reset of the whole local database.
class BackupService {
  BackupService(this._db);

  final AppDatabase _db;

  Future<BackupSnapshot> snapshot() async {
    return BackupSnapshot(
      profile: await _db.profileDao.profile(),
      semesters: await _db.select(_db.semesters).get(),
      courses: await _db.select(_db.courses).get(),
      sessions: await _db.select(_db.timetableSessions).get(),
      assignments: await _db.select(_db.assignments).get(),
      checklist: await _db.select(_db.checklistItems).get(),
      projects: await _db.select(_db.projects).get(),
      phases: await _db.select(_db.projectPhases).get(),
      tasks: await _db.select(_db.projectTasks).get(),
      exams: await _db.select(_db.exams).get(),
      events: await _db.select(_db.events).get(),
      extensions: await _db.select(_db.deadlineExtensions).get(),
      reminders: await _db.select(_db.reminders).get(),
    );
  }

  /// Writes a pretty-printed JSON backup to a temp file and returns its path.
  Future<File> writeExportFile() async {
    final now = DateTime.now();
    final json = BackupCodec.encode(await snapshot(), exportedAt: now);
    final dir = await getTemporaryDirectory();
    final stamp = '${now.year}${_two(now.month)}${_two(now.day)}-${_two(now.hour)}${_two(now.minute)}';
    final file = File(p.join(dir.path, 'campuslife-backup-$stamp.json'));
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(json), flush: true);
    return file;
  }

  /// Parses a backup without touching the database (for the confirm dialog).
  BackupSnapshot parse(String content) => BackupCodec.decode(_decodeJson(content));

  static Object? _decodeJson(String content) {
    try {
      return jsonDecode(content);
    } on FormatException catch (e) {
      throw BackupFormatException('invalid JSON: ${e.message}');
    }
  }

  /// Replaces all data with [s] in one transaction (all-or-nothing).
  Future<void> restore(BackupSnapshot s) async {
    await _db.transaction(() async {
      for (final table in _db.orderedTables.reversed) {
        await _db.delete(table).go();
      }
      await _db.batch((b) {
        b.insertAll(_db.semesters, s.semesters);
        b.insertAll(_db.courses, s.courses);
        b.insertAll(_db.timetableSessions, s.sessions);
        b.insertAll(_db.assignments, s.assignments);
        b.insertAll(_db.checklistItems, s.checklist);
        b.insertAll(_db.projects, s.projects);
        b.insertAll(_db.projectPhases, s.phases);
        b.insertAll(_db.projectTasks, s.tasks);
        b.insertAll(_db.exams, s.exams);
        b.insertAll(_db.events, s.events);
        b.insertAll(_db.deadlineExtensions, s.extensions);
        b.insertAll(_db.reminders, s.reminders);
        if (s.profile != null) b.insertAll(_db.profileTable, [s.profile!]);
      });
    });
  }

  /// Deletes everything (the next launch does NOT re-seed).
  Future<void> wipe() => _db.wipeAll();

  /// Deletes everything and re-creates the demo data.
  Future<void> resetToDemo() async {
    await _db.wipeAll();
    await DemoSeeder(_db).seed(DateTime.now());
  }

  /// Size of the SQLite file (drift_flutter stores it in the documents dir).
  Future<int?> databaseFileSize() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, '${AppDatabase.fileName}.sqlite'));
      if (await file.exists()) return await file.length();
    } on Exception {
      return null;
    }
    return null;
  }

  static String _two(int v) => v.toString().padLeft(2, '0');
}
