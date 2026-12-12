import 'package:drift/drift.dart';

import '../../core/utils/date_utils.dart';
import '../../domain/models.dart';
import '../../services/reminder_sync.dart';
import '../db/app_database.dart';
import 'read_models.dart';

class CourseInput {
  const CourseInput({
    required this.title,
    required this.code,
    required this.instructor,
    required this.credits,
    required this.colorHex,
    this.defaultRoom,
  });

  final String title;
  final String code;
  final String instructor;
  final int credits;
  final String colorHex;
  final String? defaultRoom;
}

class SessionInput {
  const SessionInput({
    required this.courseId,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.classroom,
    this.repeatWeekly = true,
    this.topic,
  });

  final int courseId;
  final int dayOfWeek;
  final String startTime;
  final String endTime;
  final String classroom;
  final bool repeatWeekly;
  final String? topic;
}

class CourseRepository {
  CourseRepository(this._db, this._sync) : _loader = ReadModelLoader(_db);

  final AppDatabase _db;
  final ReminderSync _sync;
  final ReadModelLoader _loader;

  /// Courses of [semesterId] with their activity summary.
  Stream<List<CourseSummary>> watchSummaries(int semesterId) => watchDatabase(_db, () async {
        final courses = await _db.coursesDao.coursesOfSemester(semesterId);
        final sessions = await _db.coursesDao.sessionsOfCourses(courses.map((c) => c.id));
        final assignments = await _loader.assignments(courses);
        final projects = await _loader.projects(courses);
        final exams = await _loader.exams(courses);
        final now = DateTime.now();
        return [
          for (final c in courses)
            CourseSummary(
              course: c,
              sessions: sessions.where((s) => s.courseId == c.id).toList(),
              activeAssignments: assignments
                  .where((a) => a.course.id == c.id && !a.assignment.isCompleted)
                  .length,
              totalAssignments: assignments.where((a) => a.course.id == c.id).length,
              projectCount: projects.where((p) => p.course.id == c.id).length,
              upcomingExams:
                  exams.where((e) => e.course.id == c.id && e.date.isAfter(now)).length,
              currentPhaseLabel: projects
                  .where((p) => p.course.id == c.id && p.currentPhase != null)
                  .map((p) => p.currentPhase!.phase.phaseNumber)
                  .fold<int?>(null, (acc, n) => acc == null || n < acc ? n : acc),
            ),
        ];
      });

  Stream<CourseDetail?> watchDetail(int courseId) => watchDatabase(_db, () async {
        final course = await _db.coursesDao.courseById(courseId);
        if (course == null) return null;
        final semester = await _db.semestersDao.semesterById(course.semesterId);
        if (semester == null) return null;
        final sessions = await _db.coursesDao.sessionsOfCourses([courseId]);
        return CourseDetail(course: course, semester: semester, sessions: sessions);
      });

  Future<List<Course>> coursesOf(int semesterId) => _db.coursesDao.coursesOfSemester(semesterId);

  /// Weekly timetable of the active semester, with overlap detection.
  Stream<List<SessionView>> watchTimetable() => watchDatabase(_db, () async {
        final courses = await _loader.activeCourses();
        return _loader.sessions(courses);
      });

  Stream<TimetableSession?> watchSession(int id) =>
      watchDatabase(_db, () => _db.coursesDao.sessionById(id));

  Future<int> createCourse(int semesterId, CourseInput input) =>
      _db.coursesDao.insertCourse(CoursesCompanion.insert(
        semesterId: semesterId,
        title: input.title,
        code: input.code,
        instructor: input.instructor,
        credits: Value(input.credits),
        colorHex: input.colorHex,
        defaultRoom: Value(input.defaultRoom),
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ));

  Future<void> updateCourse(int id, CourseInput input) => _db.coursesDao.updateCourse(
        id,
        CoursesCompanion(
          title: Value(input.title),
          code: Value(input.code),
          instructor: Value(input.instructor),
          credits: Value(input.credits),
          colorHex: Value(input.colorHex),
          defaultRoom: Value(input.defaultRoom),
        ),
      );

  /// Deletes the course; FK cascades remove its sessions and activities, then
  /// their reminders and extension history are purged.
  Future<void> deleteCourse(int id) async {
    await _db.coursesDao.deleteCourse(id);
    await _sync.purgeOrphans();
  }

  /// Sessions of the active semester on [dayOfWeek] that overlap the range.
  Future<List<SessionView>> findConflicts({
    required int dayOfWeek,
    required String startTime,
    required String endTime,
    int? excludeSessionId,
  }) async {
    final courses = await _loader.activeCourses();
    final all = await _loader.sessions(courses);
    final start = DateUtilsX.parseHm(startTime);
    final end = DateUtilsX.parseHm(endTime);
    return all
        .where((s) =>
            s.session.id != excludeSessionId &&
            s.session.dayOfWeek == dayOfWeek &&
            DateUtilsX.rangesOverlap(start, end, s.startMinutes, s.endMinutes))
        .toList();
  }

  Future<int> createSession(SessionInput input) =>
      _db.coursesDao.insertSession(TimetableSessionsCompanion.insert(
        courseId: input.courseId,
        dayOfWeek: input.dayOfWeek,
        startTime: input.startTime,
        endTime: input.endTime,
        classroom: input.classroom,
        repeatWeekly: Value(input.repeatWeekly),
        topic: Value(input.topic),
      ));

  Future<void> updateSession(int id, SessionInput input) => _db.coursesDao.updateSession(
        id,
        TimetableSessionsCompanion(
          courseId: Value(input.courseId),
          dayOfWeek: Value(input.dayOfWeek),
          startTime: Value(input.startTime),
          endTime: Value(input.endTime),
          classroom: Value(input.classroom),
          repeatWeekly: Value(input.repeatWeekly),
          topic: Value(input.topic),
        ),
      );

  Future<void> deleteSession(int id) => _db.coursesDao.deleteSession(id);
}
