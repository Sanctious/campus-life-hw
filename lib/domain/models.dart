import '../core/utils/date_utils.dart';
import '../data/db/app_database.dart';
import 'enums.dart';
import 'status.dart';

/// Read models composed from Drift rows. They hold no DB handles, only data,
/// plus derived values computed with the pure functions in `status.dart`.

class CourseSummary {
  const CourseSummary({
    required this.course,
    required this.sessions,
    required this.activeAssignments,
    required this.totalAssignments,
    required this.projectCount,
    required this.upcomingExams,
    this.currentPhaseLabel,
  });

  final Course course;
  final List<TimetableSession> sessions;
  final int activeAssignments;
  final int totalAssignments;
  final int projectCount;
  final int upcomingExams;

  /// e.g. "فاز ۱" of the nearest unfinished project phase, if any.
  final int? currentPhaseLabel;
}

class CourseDetail {
  const CourseDetail({required this.course, required this.semester, required this.sessions});

  final Course course;
  final Semester semester;
  final List<TimetableSession> sessions;

  /// Archived semesters are browsed read-only.
  bool get readOnly => semester.isArchived;
}

class AssignmentView {
  const AssignmentView({
    required this.assignment,
    required this.course,
    required this.checklist,
    required this.extensions,
    required this.readOnly,
  });

  final Assignment assignment;
  final Course course;
  final List<ChecklistItem> checklist;
  final List<DeadlineExtension> extensions;
  final bool readOnly;

  int get id => assignment.id;
  DateTime get originalDeadline => DateUtilsX.fromMs(assignment.originalDeadline);
  DateTime? get extendedDeadline =>
      assignment.extendedDeadline == null ? null : DateUtilsX.fromMs(assignment.extendedDeadline!);
  DateTime get deadline => effectiveDeadline(originalDeadline, extendedDeadline);
  int get doneCount => checklist.where((c) => c.isDone).length;
  int get totalCount => checklist.length;
  double get progress =>
      progressOf(done: doneCount, total: totalCount, isCompleted: assignment.isCompleted);

  ActivityStatus statusAt(DateTime now) => computeStatus(
        isCompleted: assignment.isCompleted,
        originalDeadline: originalDeadline,
        extendedDeadline: extendedDeadline,
        doneCount: doneCount,
        now: now,
      );
}

class PhaseView {
  const PhaseView({required this.phase, required this.tasks, required this.extensions});

  final ProjectPhase phase;
  final List<ProjectTask> tasks;
  final List<DeadlineExtension> extensions;

  int get id => phase.id;
  DateTime get originalDeadline => DateUtilsX.fromMs(phase.deadline);
  DateTime? get extendedDeadline =>
      phase.extendedDeadline == null ? null : DateUtilsX.fromMs(phase.extendedDeadline!);
  DateTime get deadline => effectiveDeadline(originalDeadline, extendedDeadline);
  int get doneCount => tasks.where((t) => t.isCompleted).length;
  int get totalCount => tasks.length;
  double get progress =>
      progressOf(done: doneCount, total: totalCount, isCompleted: phase.isCompleted);

  ActivityStatus statusAt(DateTime now) => computeStatus(
        isCompleted: phase.isCompleted,
        originalDeadline: originalDeadline,
        extendedDeadline: extendedDeadline,
        doneCount: doneCount,
        now: now,
      );
}

class ProjectView {
  const ProjectView({
    required this.project,
    required this.course,
    required this.phases,
    required this.readOnly,
  });

  final Project project;
  final Course course;
  final List<PhaseView> phases;
  final bool readOnly;

  int get id => project.id;

  double get progress => aggregateProgress(phases.map((p) => PhaseProgressInput(
        done: p.doneCount,
        total: p.totalCount,
        isCompleted: p.phase.isCompleted,
      )));

  /// First phase that is not completed (null when all are done).
  PhaseView? get currentPhase {
    for (final p in phases) {
      if (!p.phase.isCompleted) return p;
    }
    return null;
  }

  bool get isCompleted => phases.isNotEmpty && currentPhase == null;
}

class ExamView {
  const ExamView({required this.exam, required this.course, required this.readOnly});

  final Exam exam;
  final Course course;
  final bool readOnly;

  int get id => exam.id;
  DateTime get date => DateUtilsX.fromMs(exam.examDate);
  ExamType get type => ExamType.parse(exam.examType);
  List<String> get topicList => (exam.topics ?? '')
      .split(RegExp(r'[,،\n]'))
      .map((t) => t.trim())
      .where((t) => t.isNotEmpty)
      .toList();
}

class SessionView {
  const SessionView({required this.session, required this.course, this.conflicts = const []});

  final TimetableSession session;
  final Course course;

  /// Other sessions on the same day whose time ranges overlap this one.
  final List<int> conflicts;

  int get startMinutes => DateUtilsX.parseHm(session.startTime);
  int get endMinutes => DateUtilsX.parseHm(session.endTime);
  bool get hasConflict => conflicts.isNotEmpty;
}

/// One dated thing on the calendar; tapping it opens [type]/[id].
class CalendarItem {
  const CalendarItem({
    required this.type,
    required this.id,
    required this.title,
    required this.start,
    this.subtitle,
    this.colorHex,
    this.courseId,
    this.isDone = false,
  });

  final CalendarItemType type;
  final int id;
  final String title;
  final String? subtitle;
  final DateTime start;
  final String? colorHex;
  final int? courseId;
  final bool isDone;
}

class SearchItem {
  const SearchItem({
    required this.type,
    required this.id,
    required this.title,
    this.subtitle,
    this.date,
  });

  final SearchItemType type;
  final int id;
  final String title;
  final String? subtitle;
  final DateTime? date;
}

/// Everything the dashboard needs, loaded at once.
class DashboardData {
  const DashboardData({
    required this.semester,
    required this.profile,
    required this.courseCount,
    required this.totalCredits,
    required this.activeAssignments,
    required this.todaySessions,
    required this.upcomingWork,
    required this.nextExam,
    required this.nextEvent,
  });

  final Semester? semester;
  final ProfileRow? profile;
  final int courseCount;
  final int totalCredits;
  final int activeAssignments;
  final List<SessionView> todaySessions;

  /// Unfinished assignments and phases sorted by deadline (overdue first).
  final List<WorkItem> upcomingWork;
  final ExamView? nextExam;
  final CampusEvent? nextEvent;

  bool get isEmpty => semester == null || courseCount == 0;
}

/// An assignment or a project phase in a deadline list.
class WorkItem {
  const WorkItem.assignment(AssignmentView this.assignment) : phase = null, project = null;
  const WorkItem.phase(PhaseView this.phase, ProjectView this.project) : assignment = null;

  final AssignmentView? assignment;
  final PhaseView? phase;
  final ProjectView? project;

  bool get isAssignment => assignment != null;
  DateTime get deadline => assignment?.deadline ?? phase!.deadline;
  String get title => assignment?.assignment.title ?? phase!.phase.title;
  Course get course => assignment?.course ?? project!.course;
  double get progress => assignment?.progress ?? phase!.progress;
  int get doneCount => assignment?.doneCount ?? phase!.doneCount;
  int get totalCount => assignment?.totalCount ?? phase!.totalCount;
  DateTime? get extendedDeadline =>
      isAssignment ? assignment!.extendedDeadline : phase!.extendedDeadline;
  ActivityStatus statusAt(DateTime now) =>
      assignment?.statusAt(now) ?? phase!.statusAt(now);
}

class ReminderView {
  const ReminderView({
    required this.reminder,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.targetTime,
    this.courseId,
  });

  final Reminder reminder;
  final TargetType type;
  final String title;
  final String subtitle;

  /// The deadline/exam/event time the reminder is about.
  final DateTime targetTime;
  final int? courseId;

  DateTime get fireAt => DateUtilsX.fromMs(reminder.fireAt);
}

class SemesterStats {
  const SemesterStats({required this.semester, required this.courseCount, required this.credits});

  final Semester semester;
  final int courseCount;
  final int credits;
}

/// Calendar source data: dated items + weekly sessions expanded per day in the UI.
class CalendarData {
  const CalendarData({
    required this.semester,
    required this.items,
    required this.sessions,
    required this.courses,
  });

  final Semester? semester;
  final List<CalendarItem> items;
  final List<SessionView> sessions;
  final List<Course> courses;
}

/// Row counts shown on the Data Management screen.
class DataStats {
  const DataStats({
    required this.semesters,
    required this.courses,
    required this.assignments,
    required this.projects,
    required this.exams,
    required this.events,
    required this.totalRecords,
    this.fileBytes,
  });

  final int semesters;
  final int courses;
  final int assignments;
  final int projects;
  final int exams;
  final int events;
  final int totalRecords;
  final int? fileBytes;
}
