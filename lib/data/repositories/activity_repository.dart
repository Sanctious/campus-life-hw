import 'package:drift/drift.dart';

import '../../domain/enums.dart';
import '../../domain/models.dart';
import '../../services/reminder_sync.dart';
import '../db/app_database.dart';
import 'read_models.dart';
import '../../core/utils/num_utils.dart';

/// A checklist row (assignment question or phase task) while editing a form.
class ChecklistDraft {
  const ChecklistDraft({this.id, required this.title, this.done = false});

  final int? id;
  final String title;
  final bool done;
}

class AssignmentInput {
  const AssignmentInput({
    required this.courseId,
    required this.title,
    required this.deadline,
    this.description,
    this.assignedDate,
    this.reminderMinutes,
    this.checklist = const [],
  });

  final int courseId;
  final String title;
  final String? description;
  final DateTime? assignedDate;
  final DateTime deadline;
  final int? reminderMinutes;
  final List<ChecklistDraft> checklist;
}

class ProjectInput {
  const ProjectInput({
    required this.courseId,
    required this.title,
    this.description,
    this.isGroup = false,
  });

  final int courseId;
  final String title;
  final String? description;
  final bool isGroup;
}

class PhaseInput {
  const PhaseInput({
    required this.projectId,
    required this.title,
    required this.deadline,
    this.description,
    this.reminderMinutes,
    this.tasks = const [],
  });

  final int projectId;
  final String title;
  final String? description;
  final DateTime deadline;
  final int? reminderMinutes;
  final List<ChecklistDraft> tasks;
}

class ExamInput {
  const ExamInput({
    required this.courseId,
    required this.title,
    required this.type,
    required this.date,
    required this.classroom,
    this.durationMinutes,
    this.seatNumber,
    this.topics,
    this.description,
    this.prepPercent = 0,
    this.reminderMinutes,
  });

  final int courseId;
  final String title;
  final ExamType type;
  final DateTime date;
  final int? durationMinutes;
  final String classroom;
  final String? seatNumber;
  final String? topics;
  final String? description;
  final int prepPercent;
  final int? reminderMinutes;
}

/// Assignments, projects (phases/tasks), exams, and deadline extensions.
/// Every mutation of a dated item re-syncs its reminder.
class ActivityRepository {
  ActivityRepository(this._db, this._sync) : _loader = ReadModelLoader(_db);

  final AppDatabase _db;
  final ReminderSync _sync;
  final ReadModelLoader _loader;

  int get _now => DateTime.now().millisecondsSinceEpoch;

  Future<List<Course>> _course(int courseId) async {
    final c = await _db.coursesDao.courseById(courseId);
    return c == null ? const [] : [c];
  }

  // ===========================================================================
  // Assignments
  // ===========================================================================

  Stream<List<AssignmentView>> watchAssignmentsOfCourse(int courseId) =>
      watchDatabase(_db, () async => _loader.assignments(await _course(courseId)));

  Stream<AssignmentView?> watchAssignment(int id) => watchDatabase(_db, () async {
        final a = await _db.activitiesDao.assignmentById(id);
        if (a == null) return null;
        final list = await _loader.assignments(await _course(a.courseId));
        for (final v in list) {
          if (v.id == id) return v;
        }
        return null;
      });

  Future<int> saveAssignment(int? id, AssignmentInput input) async {
    final savedId = await _db.transaction(() async {
      final companion = AssignmentsCompanion(
        courseId: Value(input.courseId),
        title: Value(input.title),
        description: Value(input.description),
        assignedDate: Value(input.assignedDate?.millisecondsSinceEpoch),
        originalDeadline: Value(input.deadline.millisecondsSinceEpoch),
        reminderMinutes: Value(input.reminderMinutes),
      );
      final int targetId;
      if (id == null) {
        targetId = await _db.activitiesDao.insertAssignment(
          companion.copyWith(createdAt: Value(_now)),
        );
      } else {
        await _db.activitiesDao.updateAssignment(id, companion);
        targetId = id;
      }
      await _syncChecklist(targetId, input.checklist);
      return targetId;
    });
    await _sync.syncTarget(TargetType.assignment, savedId);
    return savedId;
  }

  Future<void> _syncChecklist(int assignmentId, List<ChecklistDraft> drafts) async {
    final existing = await _db.activitiesDao.checklistOf([assignmentId]);
    final keep = drafts.map((d) => d.id).whereType<int>().toSet();
    for (final e in existing) {
      if (!keep.contains(e.id)) await _db.activitiesDao.deleteChecklistItem(e.id);
    }
    for (var i = 0; i < drafts.length; i++) {
      final d = drafts[i];
      if (d.title.trim().isEmpty) continue;
      if (d.id == null) {
        await _db.activitiesDao.insertChecklistItem(ChecklistItemsCompanion.insert(
          assignmentId: assignmentId,
          title: d.title.trim(),
          isDone: Value(d.done),
          sortOrder: Value(i),
        ));
      } else {
        await _db.activitiesDao.updateChecklistItem(
          d.id!,
          ChecklistItemsCompanion(
            title: Value(d.title.trim()),
            isDone: Value(d.done),
            sortOrder: Value(i),
          ),
        );
      }
    }
  }

  Future<void> setChecklistItemDone(ChecklistItem item, bool done) async {
    await _db.activitiesDao.updateChecklistItem(item.id, ChecklistItemsCompanion(isDone: Value(done)));
    await _sync.syncTarget(TargetType.assignment, item.assignmentId);
  }

  Future<void> addChecklistItem(int assignmentId, String title) async {
    final existing = await _db.activitiesDao.checklistOf([assignmentId]);
    await _db.activitiesDao.insertChecklistItem(ChecklistItemsCompanion.insert(
      assignmentId: assignmentId,
      title: title.trim(),
      sortOrder: Value(existing.length),
    ));
  }

  Future<void> deleteChecklistItem(int itemId) => _db.activitiesDao.deleteChecklistItem(itemId);

  /// Complete / reopen. Completing cancels the reminder; reopening reschedules.
  Future<void> setAssignmentCompleted(int id, bool completed) async {
    await _db.activitiesDao.updateAssignment(id, AssignmentsCompanion(isCompleted: Value(completed)));
    await _sync.syncTarget(TargetType.assignment, id);
  }

  Future<void> deleteAssignment(int id) async {
    await _sync.cancelTarget(TargetType.assignment, id);
    await _db.activitiesDao.deleteAssignment(id);
    await _db.activitiesDao.purgeOrphanExtensions();
  }

  // ===========================================================================
  // Deadline extensions (assignments and phases)
  // ===========================================================================

  /// Keeps the original deadline, sets the new one, logs the history row and
  /// reschedules the reminder (Overview §9.2).
  Future<void> extendDeadline({
    required TargetType type,
    required int id,
    required DateTime newDeadline,
    String? reason,
  }) async {
    assert(type == TargetType.assignment || type == TargetType.phase);
    final newMs = newDeadline.millisecondsSinceEpoch;
    final cleanReason = (reason == null || reason.trim().isEmpty) ? null : reason.trim();
    await _db.transaction(() async {
      final int previous;
      if (type == TargetType.assignment) {
        final a = await _db.activitiesDao.assignmentById(id);
        if (a == null) return;
        previous = a.extendedDeadline ?? a.originalDeadline;
        await _db.activitiesDao.updateAssignment(
          id,
          AssignmentsCompanion(
            extendedDeadline: Value(newMs),
            extensionReason: Value(cleanReason),
          ),
        );
      } else {
        final p = await _db.activitiesDao.phaseById(id);
        if (p == null) return;
        previous = p.extendedDeadline ?? p.deadline;
        await _db.activitiesDao.updatePhase(id, ProjectPhasesCompanion(extendedDeadline: Value(newMs)));
      }
      await _db.activitiesDao.insertExtension(DeadlineExtensionsCompanion.insert(
        activityType: type.storage,
        activityId: id,
        previousDeadline: previous,
        newDeadline: newMs,
        reason: Value(cleanReason),
        createdAt: _now,
      ));
    });
    await _sync.syncTarget(type, id);
  }

  // ===========================================================================
  // Projects, phases, tasks
  // ===========================================================================

  Stream<List<ProjectView>> watchProjectsOfCourse(int courseId) =>
      watchDatabase(_db, () async => _loader.projects(await _course(courseId)));

  Stream<ProjectView?> watchProject(int id) => watchDatabase(_db, () async {
        final p = await _db.activitiesDao.projectById(id);
        if (p == null) return null;
        final list = await _loader.projects(await _course(p.courseId));
        for (final v in list) {
          if (v.id == id) return v;
        }
        return null;
      });

  Stream<PhaseView?> watchPhase(int id) => watchDatabase(_db, () async {
        final phase = await _db.activitiesDao.phaseById(id);
        if (phase == null) return null;
        return PhaseView(
          phase: phase,
          tasks: await _db.activitiesDao.tasksOf([id]),
          extensions: await _db.activitiesDao.extensionsOf(TargetType.phase.storage, [id]),
        );
      });

  Future<int> saveProject(int? id, ProjectInput input) async {
    final companion = ProjectsCompanion(
      courseId: Value(input.courseId),
      title: Value(input.title),
      description: Value(input.description),
      isGroup: Value(input.isGroup),
    );
    if (id == null) {
      return _db.activitiesDao.insertProject(companion.copyWith(createdAt: Value(_now)));
    }
    await _db.activitiesDao.updateProject(id, companion);
    return id;
  }

  Future<void> deleteProject(int id) async {
    final phases = await _db.activitiesDao.phasesOf([id]);
    for (final p in phases) {
      await _sync.cancelTarget(TargetType.phase, p.id);
    }
    await _db.activitiesDao.deleteProject(id);
    await _db.activitiesDao.purgeOrphanExtensions();
  }

  Future<int> savePhase(int? id, PhaseInput input) async {
    final savedId = await _db.transaction(() async {
      final companion = ProjectPhasesCompanion(
        projectId: Value(input.projectId),
        title: Value(input.title),
        description: Value(input.description),
        deadline: Value(input.deadline.millisecondsSinceEpoch),
        reminderMinutes: Value(input.reminderMinutes),
      );
      final int phaseId;
      if (id == null) {
        final siblings = await _db.activitiesDao.phasesOf([input.projectId]);
        final next = siblings.fold<int>(0, (m, p) => p.phaseNumber > m ? p.phaseNumber : m) + 1;
        phaseId = await _db.activitiesDao.insertPhase(companion.copyWith(phaseNumber: Value(next)));
      } else {
        await _db.activitiesDao.updatePhase(id, companion);
        phaseId = id;
      }
      await _syncTasks(phaseId, input.tasks);
      return phaseId;
    });
    await _sync.syncTarget(TargetType.phase, savedId);
    return savedId;
  }

  Future<void> _syncTasks(int phaseId, List<ChecklistDraft> drafts) async {
    final existing = await _db.activitiesDao.tasksOf([phaseId]);
    final keep = drafts.map((d) => d.id).whereType<int>().toSet();
    for (final e in existing) {
      if (!keep.contains(e.id)) await _db.activitiesDao.deleteTask(e.id);
    }
    for (final d in drafts) {
      if (d.title.trim().isEmpty) continue;
      if (d.id == null) {
        await _db.activitiesDao.insertTask(ProjectTasksCompanion.insert(
          phaseId: phaseId,
          title: d.title.trim(),
          isCompleted: Value(d.done),
        ));
      } else {
        await _db.activitiesDao.updateTask(
          d.id!,
          ProjectTasksCompanion(title: Value(d.title.trim()), isCompleted: Value(d.done)),
        );
      }
    }
  }

  Future<void> setTaskDone(ProjectTask task, bool done) async {
    await _db.activitiesDao.updateTask(task.id, ProjectTasksCompanion(isCompleted: Value(done)));
    await _sync.syncTarget(TargetType.phase, task.phaseId);
  }

  Future<void> addTask(int phaseId, String title) => _db.activitiesDao.insertTask(
        ProjectTasksCompanion.insert(phaseId: phaseId, title: title.trim()),
      );

  Future<void> deleteTask(int taskId) => _db.activitiesDao.deleteTask(taskId);

  Future<void> setPhaseCompleted(int id, bool completed) async {
    await _db.activitiesDao.updatePhase(id, ProjectPhasesCompanion(isCompleted: Value(completed)));
    await _sync.syncTarget(TargetType.phase, id);
  }

  /// Deletes a phase and renumbers the remaining ones 1..n.
  Future<void> deletePhase(int id) async {
    final phase = await _db.activitiesDao.phaseById(id);
    if (phase == null) return;
    await _sync.cancelTarget(TargetType.phase, id);
    await _db.transaction(() async {
      await _db.activitiesDao.deletePhase(id);
      final rest = await _db.activitiesDao.phasesOf([phase.projectId]);
      for (var i = 0; i < rest.length; i++) {
        if (rest[i].phaseNumber != i + 1) {
          await _db.activitiesDao.updatePhase(rest[i].id, ProjectPhasesCompanion(phaseNumber: Value(i + 1)));
        }
      }
    });
    await _db.activitiesDao.purgeOrphanExtensions();
  }

  // ===========================================================================
  // Exams & quizzes
  // ===========================================================================

  Stream<List<ExamView>> watchExamsOfCourse(int courseId) =>
      watchDatabase(_db, () async => _loader.exams(await _course(courseId)));

  Stream<ExamView?> watchExam(int id) => watchDatabase(_db, () async {
        final e = await _db.activitiesDao.examById(id);
        if (e == null) return null;
        final list = await _loader.exams(await _course(e.courseId));
        for (final v in list) {
          if (v.id == id) return v;
        }
        return null;
      });

  Future<int> saveExam(int? id, ExamInput input) async {
    final companion = ExamsCompanion(
      courseId: Value(input.courseId),
      title: Value(input.title),
      examType: Value(input.type.storage),
      examDate: Value(input.date.millisecondsSinceEpoch),
      durationMinutes: Value(input.durationMinutes),
      classroom: Value(input.classroom),
      seatNumber: Value(input.seatNumber),
      topics: Value(input.topics),
      description: Value(input.description),
      prepPercent: Value(input.prepPercent.clampInt(0, 100)),
      reminderMinutes: Value(input.reminderMinutes),
    );
    final int examId;
    if (id == null) {
      examId = await _db.activitiesDao.insertExam(companion);
    } else {
      await _db.activitiesDao.updateExam(id, companion);
      examId = id;
    }
    await _sync.syncTarget(TargetType.exam, examId);
    return examId;
  }

  Future<void> setExamPrep(int id, int percent) => _db.activitiesDao
      .updateExam(id, ExamsCompanion(prepPercent: Value(percent.clampInt(0, 100))));

  Future<void> deleteExam(int id) async {
    await _sync.cancelTarget(TargetType.exam, id);
    await _db.activitiesDao.deleteExam(id);
  }
}
