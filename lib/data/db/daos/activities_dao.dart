import 'package:drift/drift.dart';

import '../app_database.dart';

part 'activities_dao.g.dart';

/// Assignments (+ checklist), projects (+ phases, tasks), exams and the
/// deadline-extension history.
@DriftAccessor(
  tables: [
    Assignments,
    ChecklistItems,
    Projects,
    ProjectPhases,
    ProjectTasks,
    Exams,
    DeadlineExtensions,
  ],
)
class ActivitiesDao extends DatabaseAccessor<AppDatabase> with _$ActivitiesDaoMixin {
  ActivitiesDao(super.db);

  // --- assignments ---------------------------------------------------------

  Future<List<Assignment>> assignmentsOfCourses(Iterable<int> courseIds) {
    final ids = courseIds.toList();
    if (ids.isEmpty) return Future.value(const <Assignment>[]);
    return (select(assignments)
          ..where((a) => a.courseId.isIn(ids))
          ..orderBy([(a) => OrderingTerm.asc(a.originalDeadline)]))
        .get();
  }

  Future<Assignment?> assignmentById(int id) =>
      (select(assignments)..where((a) => a.id.equals(id))).getSingleOrNull();

  Future<int> insertAssignment(AssignmentsCompanion entry) => into(assignments).insert(entry);

  Future<void> updateAssignment(int id, AssignmentsCompanion entry) =>
      (update(assignments)..where((a) => a.id.equals(id))).write(entry);

  Future<void> deleteAssignment(int id) =>
      (delete(assignments)..where((a) => a.id.equals(id))).go();

  // --- checklist -----------------------------------------------------------

  Future<List<ChecklistItem>> checklistOf(Iterable<int> assignmentIds) {
    final ids = assignmentIds.toList();
    if (ids.isEmpty) return Future.value(const <ChecklistItem>[]);
    return (select(checklistItems)
          ..where((c) => c.assignmentId.isIn(ids))
          ..orderBy([(c) => OrderingTerm.asc(c.sortOrder), (c) => OrderingTerm.asc(c.id)]))
        .get();
  }

  Future<int> insertChecklistItem(ChecklistItemsCompanion entry) =>
      into(checklistItems).insert(entry);

  Future<void> updateChecklistItem(int id, ChecklistItemsCompanion entry) =>
      (update(checklistItems)..where((c) => c.id.equals(id))).write(entry);

  Future<void> deleteChecklistItem(int id) =>
      (delete(checklistItems)..where((c) => c.id.equals(id))).go();

  // --- projects ------------------------------------------------------------

  Future<List<Project>> projectsOfCourses(Iterable<int> courseIds) {
    final ids = courseIds.toList();
    if (ids.isEmpty) return Future.value(const <Project>[]);
    return (select(projects)
          ..where((p) => p.courseId.isIn(ids))
          ..orderBy([(p) => OrderingTerm.asc(p.id)]))
        .get();
  }

  Future<Project?> projectById(int id) =>
      (select(projects)..where((p) => p.id.equals(id))).getSingleOrNull();

  Future<int> insertProject(ProjectsCompanion entry) => into(projects).insert(entry);

  Future<void> updateProject(int id, ProjectsCompanion entry) =>
      (update(projects)..where((p) => p.id.equals(id))).write(entry);

  Future<void> deleteProject(int id) => (delete(projects)..where((p) => p.id.equals(id))).go();

  // --- phases --------------------------------------------------------------

  Future<List<ProjectPhase>> phasesOf(Iterable<int> projectIds) {
    final ids = projectIds.toList();
    if (ids.isEmpty) return Future.value(const <ProjectPhase>[]);
    return (select(projectPhases)
          ..where((p) => p.projectId.isIn(ids))
          ..orderBy([(p) => OrderingTerm.asc(p.phaseNumber), (p) => OrderingTerm.asc(p.id)]))
        .get();
  }

  Future<ProjectPhase?> phaseById(int id) =>
      (select(projectPhases)..where((p) => p.id.equals(id))).getSingleOrNull();

  Future<int> insertPhase(ProjectPhasesCompanion entry) => into(projectPhases).insert(entry);

  Future<void> updatePhase(int id, ProjectPhasesCompanion entry) =>
      (update(projectPhases)..where((p) => p.id.equals(id))).write(entry);

  Future<void> deletePhase(int id) =>
      (delete(projectPhases)..where((p) => p.id.equals(id))).go();

  // --- tasks ---------------------------------------------------------------

  Future<List<ProjectTask>> tasksOf(Iterable<int> phaseIds) {
    final ids = phaseIds.toList();
    if (ids.isEmpty) return Future.value(const <ProjectTask>[]);
    return (select(projectTasks)
          ..where((t) => t.phaseId.isIn(ids))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  Future<int> insertTask(ProjectTasksCompanion entry) => into(projectTasks).insert(entry);

  Future<void> updateTask(int id, ProjectTasksCompanion entry) =>
      (update(projectTasks)..where((t) => t.id.equals(id))).write(entry);

  Future<void> deleteTask(int id) => (delete(projectTasks)..where((t) => t.id.equals(id))).go();

  // --- exams ---------------------------------------------------------------

  Future<List<Exam>> examsOfCourses(Iterable<int> courseIds) {
    final ids = courseIds.toList();
    if (ids.isEmpty) return Future.value(const <Exam>[]);
    return (select(exams)
          ..where((e) => e.courseId.isIn(ids))
          ..orderBy([(e) => OrderingTerm.asc(e.examDate)]))
        .get();
  }

  Future<Exam?> examById(int id) =>
      (select(exams)..where((e) => e.id.equals(id))).getSingleOrNull();

  Future<int> insertExam(ExamsCompanion entry) => into(exams).insert(entry);

  Future<void> updateExam(int id, ExamsCompanion entry) =>
      (update(exams)..where((e) => e.id.equals(id))).write(entry);

  Future<void> deleteExam(int id) => (delete(exams)..where((e) => e.id.equals(id))).go();

  // --- deadline extensions -------------------------------------------------

  Future<List<DeadlineExtension>> extensionsOf(String activityType, Iterable<int> ids) {
    final list = ids.toList();
    if (list.isEmpty) return Future.value(const <DeadlineExtension>[]);
    return (select(deadlineExtensions)
          ..where((x) => x.activityType.equals(activityType) & x.activityId.isIn(list))
          ..orderBy([(x) => OrderingTerm.asc(x.createdAt)]))
        .get();
  }

  Future<int> insertExtension(DeadlineExtensionsCompanion entry) =>
      into(deadlineExtensions).insert(entry);

  /// Removes history rows whose assignment/phase no longer exists
  /// (they have no FK because the target is polymorphic).
  Future<void> purgeOrphanExtensions() async {
    await customStatement(
      "DELETE FROM deadline_extensions WHERE "
      "(activity_type = 'assignment' AND activity_id NOT IN (SELECT id FROM assignments)) OR "
      "(activity_type = 'phase' AND activity_id NOT IN (SELECT id FROM project_phases))",
    );
  }
}
