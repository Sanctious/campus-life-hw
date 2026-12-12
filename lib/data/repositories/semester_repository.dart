import 'package:drift/drift.dart';

import '../../domain/models.dart';
import '../../services/reminder_sync.dart';
import '../db/app_database.dart';
import 'read_models.dart';

class SemesterRepository {
  SemesterRepository(this._db, this._sync);

  final AppDatabase _db;
  final ReminderSync _sync;

  Stream<Semester?> watchActive() => watchDatabase(_db, _db.semestersDao.activeSemester);

  Future<Semester?> active() => _db.semestersDao.activeSemester();

  Stream<Semester?> watchById(int id) =>
      watchDatabase(_db, () => _db.semestersDao.semesterById(id));

  /// All semesters (active first, then archived by date) with their stats.
  Stream<List<SemesterStats>> watchAllWithStats() => watchDatabase(_db, () async {
        final all = await _db.semestersDao.allSemesters();
        final stats = <SemesterStats>[];
        for (final s in all) {
          stats.add(SemesterStats(
            semester: s,
            courseCount: await _db.semestersDao.courseCount(s.id),
            credits: s.isArchived && s.totalCredits > 0
                ? s.totalCredits
                : await _db.semestersDao.creditSum(s.id),
          ));
        }
        stats.sort((a, b) {
          if (a.semester.isArchived != b.semester.isArchived) {
            return a.semester.isArchived ? 1 : -1;
          }
          return b.semester.startDate.compareTo(a.semester.startDate);
        });
        return stats;
      });

  /// Creates a semester and makes it the only active one: any active
  /// semester is archived first (its data stays, read-only; nothing carries over).
  Future<int> createSemester({
    required String title,
    required DateTime start,
    required DateTime end,
    double? gpa,
  }) async {
    final id = await _db.transaction(() async {
      await _archiveActiveInTransaction();
      return _db.semestersDao.insertSemester(SemestersCompanion.insert(
        title: title,
        startDate: start.millisecondsSinceEpoch,
        endDate: end.millisecondsSinceEpoch,
        gpa: Value(gpa),
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ));
    });
    await _sync.resyncAll();
    return id;
  }

  Future<void> updateSemester(
    int id, {
    required String title,
    required DateTime start,
    required DateTime end,
    double? gpa,
  }) async {
    await _db.semestersDao.updateSemester(
      id,
      SemestersCompanion(
        title: Value(title),
        startDate: Value(start.millisecondsSinceEpoch),
        endDate: Value(end.millisecondsSinceEpoch),
        gpa: Value(gpa),
      ),
    );
  }

  Future<void> renameActive(String title) async {
    final active = await _db.semestersDao.activeSemester();
    if (active == null || title.trim().isEmpty) return;
    await _db.semestersDao.updateSemester(active.id, SemestersCompanion(title: Value(title.trim())));
  }

  /// "End semester": archive the active one and cancel its reminders.
  Future<void> archiveActive() async {
    await _db.transaction(_archiveActiveInTransaction);
    await _sync.resyncAll();
  }

  Future<void> _archiveActiveInTransaction() async {
    final active = await _db.semestersDao.activeSemester();
    if (active == null) return;
    final credits = await _db.semestersDao.creditSum(active.id);
    await _db.semestersDao.archiveAllActive(totalCreditsForActive: credits);
  }
}
