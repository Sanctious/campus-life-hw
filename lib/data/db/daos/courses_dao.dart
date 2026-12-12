import 'package:drift/drift.dart';

import '../app_database.dart';

part 'courses_dao.g.dart';

@DriftAccessor(tables: [Courses, TimetableSessions])
class CoursesDao extends DatabaseAccessor<AppDatabase> with _$CoursesDaoMixin {
  CoursesDao(super.db);

  // --- courses -------------------------------------------------------------

  Future<List<Course>> coursesOfSemester(int semesterId) => (select(courses)
        ..where((c) => c.semesterId.equals(semesterId))
        ..orderBy([(c) => OrderingTerm.asc(c.id)]))
      .get();

  Future<Course?> courseById(int id) =>
      (select(courses)..where((c) => c.id.equals(id))).getSingleOrNull();

  Future<List<Course>> coursesByIds(Iterable<int> ids) =>
      (select(courses)..where((c) => c.id.isIn(ids.toList()))).get();

  Future<int> insertCourse(CoursesCompanion entry) => into(courses).insert(entry);

  Future<void> updateCourse(int id, CoursesCompanion entry) =>
      (update(courses)..where((c) => c.id.equals(id))).write(entry);

  Future<void> deleteCourse(int id) => (delete(courses)..where((c) => c.id.equals(id))).go();

  // --- timetable sessions --------------------------------------------------

  Future<List<TimetableSession>> sessionsOfCourses(Iterable<int> courseIds) {
    final ids = courseIds.toList();
    if (ids.isEmpty) return Future.value(const <TimetableSession>[]);
    return (select(timetableSessions)
          ..where((s) => s.courseId.isIn(ids))
          ..orderBy([
            (s) => OrderingTerm.asc(s.dayOfWeek),
            (s) => OrderingTerm.asc(s.startTime),
          ]))
        .get();
  }

  Future<TimetableSession?> sessionById(int id) =>
      (select(timetableSessions)..where((s) => s.id.equals(id))).getSingleOrNull();

  Future<int> insertSession(TimetableSessionsCompanion entry) =>
      into(timetableSessions).insert(entry);

  Future<void> updateSession(int id, TimetableSessionsCompanion entry) =>
      (update(timetableSessions)..where((s) => s.id.equals(id))).write(entry);

  Future<void> deleteSession(int id) =>
      (delete(timetableSessions)..where((s) => s.id.equals(id))).go();
}
