import 'package:drift/drift.dart';

import '../app_database.dart';

part 'semesters_dao.g.dart';

@DriftAccessor(tables: [Semesters, Courses])
class SemestersDao extends DatabaseAccessor<AppDatabase> with _$SemestersDaoMixin {
  SemestersDao(super.db);

  Future<List<Semester>> allSemesters() =>
      (select(semesters)..orderBy([(s) => OrderingTerm.desc(s.startDate)])).get();

  Future<Semester?> activeSemester() => (select(semesters)
        ..where((s) => s.isArchived.equals(false))
        ..orderBy([(s) => OrderingTerm.desc(s.startDate)])
        ..limit(1))
      .getSingleOrNull();

  Future<Semester?> semesterById(int id) =>
      (select(semesters)..where((s) => s.id.equals(id))).getSingleOrNull();

  Future<int> insertSemester(SemestersCompanion entry) => into(semesters).insert(entry);

  Future<void> updateSemester(int id, SemestersCompanion entry) =>
      (update(semesters)..where((s) => s.id.equals(id))).write(entry);

  Future<void> deleteSemester(int id) =>
      (delete(semesters)..where((s) => s.id.equals(id))).go();

  /// Archives every non-archived semester (only one may be active).
  Future<void> archiveAllActive({required int totalCreditsForActive}) =>
      (update(semesters)..where((s) => s.isArchived.equals(false))).write(
        SemestersCompanion(
          isArchived: const Value(true),
          totalCredits: Value(totalCreditsForActive),
        ),
      );

  Future<int> courseCount(int semesterId) async {
    final count = courses.id.count();
    final query = selectOnly(courses)
      ..addColumns([count])
      ..where(courses.semesterId.equals(semesterId));
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  Future<int> creditSum(int semesterId) async {
    final sum = courses.credits.sum();
    final query = selectOnly(courses)
      ..addColumns([sum])
      ..where(courses.semesterId.equals(semesterId));
    final row = await query.getSingle();
    return row.read(sum) ?? 0;
  }
}
