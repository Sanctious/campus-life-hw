import '../../domain/enums.dart';
import '../../domain/models.dart';
import '../db/app_database.dart';

/// Re-runs [load] now and after every committed write to the database.
///
/// Drift's `tableUpdates()` fires once per write/transaction, so composite
/// read models (rows + children + counts) stay reactive without custom SQL.
Stream<T> watchDatabase<T>(AppDatabase db, Future<T> Function() load) async* {
  yield await load();
  await for (final _ in db.tableUpdates()) {
    yield await load();
  }
}

/// Builds the domain read models from DAO queries. Shared by repositories.
class ReadModelLoader {
  ReadModelLoader(this.db);

  final AppDatabase db;

  Future<Set<int>> archivedSemesterIds() async {
    final all = await db.semestersDao.allSemesters();
    return all.where((s) => s.isArchived).map((s) => s.id).toSet();
  }

  Future<Map<int, Course>> coursesById(Iterable<int> ids) async {
    final list = await db.coursesDao.coursesByIds(ids);
    return {for (final c in list) c.id: c};
  }

  Future<List<AssignmentView>> assignments(List<Course> courses) async {
    if (courses.isEmpty) return const [];
    final byId = {for (final c in courses) c.id: c};
    final archived = await archivedSemesterIds();
    final rows = await db.activitiesDao.assignmentsOfCourses(byId.keys);
    final ids = rows.map((a) => a.id).toList();
    final items = await db.activitiesDao.checklistOf(ids);
    final ext = await db.activitiesDao.extensionsOf(TargetType.assignment.storage, ids);
    return [
      for (final a in rows)
        AssignmentView(
          assignment: a,
          course: byId[a.courseId]!,
          checklist: items.where((c) => c.assignmentId == a.id).toList(),
          extensions: ext.where((x) => x.activityId == a.id).toList(),
          readOnly: archived.contains(byId[a.courseId]!.semesterId),
        ),
    ];
  }

  Future<List<ProjectView>> projects(List<Course> courses) async {
    if (courses.isEmpty) return const [];
    final byId = {for (final c in courses) c.id: c};
    final archived = await archivedSemesterIds();
    final rows = await db.activitiesDao.projectsOfCourses(byId.keys);
    final phases = await db.activitiesDao.phasesOf(rows.map((p) => p.id));
    final phaseIds = phases.map((p) => p.id).toList();
    final tasks = await db.activitiesDao.tasksOf(phaseIds);
    final ext = await db.activitiesDao.extensionsOf(TargetType.phase.storage, phaseIds);
    return [
      for (final p in rows)
        ProjectView(
          project: p,
          course: byId[p.courseId]!,
          readOnly: archived.contains(byId[p.courseId]!.semesterId),
          phases: [
            for (final ph in phases.where((x) => x.projectId == p.id))
              PhaseView(
                phase: ph,
                tasks: tasks.where((t) => t.phaseId == ph.id).toList(),
                extensions: ext.where((x) => x.activityId == ph.id).toList(),
              ),
          ],
        ),
    ];
  }

  Future<List<ExamView>> exams(List<Course> courses) async {
    if (courses.isEmpty) return const [];
    final byId = {for (final c in courses) c.id: c};
    final archived = await archivedSemesterIds();
    final rows = await db.activitiesDao.examsOfCourses(byId.keys);
    return [
      for (final e in rows)
        ExamView(
          exam: e,
          course: byId[e.courseId]!,
          readOnly: archived.contains(byId[e.courseId]!.semesterId),
        ),
    ];
  }

  /// Sessions with overlap detection per day (warn, don't block).
  Future<List<SessionView>> sessions(List<Course> courses) async {
    if (courses.isEmpty) return const [];
    final byId = {for (final c in courses) c.id: c};
    final rows = await db.coursesDao.sessionsOfCourses(byId.keys);
    return withConflicts([
      for (final s in rows) SessionView(session: s, course: byId[s.courseId]!),
    ]);
  }

  static List<SessionView> withConflicts(List<SessionView> views) {
    return [
      for (final v in views)
        SessionView(
          session: v.session,
          course: v.course,
          conflicts: [
            for (final o in views)
              if (o.session.id != v.session.id &&
                  o.session.dayOfWeek == v.session.dayOfWeek &&
                  v.startMinutes < o.endMinutes &&
                  o.startMinutes < v.endMinutes)
                o.session.id,
          ],
        ),
    ];
  }

  Future<List<Course>> activeCourses() async {
    final active = await db.semestersDao.activeSemester();
    if (active == null) return const [];
    return db.coursesDao.coursesOfSemester(active.id);
  }
}
