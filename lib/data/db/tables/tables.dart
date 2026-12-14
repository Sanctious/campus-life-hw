import 'package:drift/drift.dart';

// Drift tables for CampusLife. Names/columns follow docs-repo/DATABASE_SCHEMA.md
// §2 plus the additions listed in CHANGES.md §B. Timestamps are epoch
// milliseconds (INTEGER). Foreign keys cascade on delete.

/// 2.1 `semesters`
@DataClassName('Semester')
class Semesters extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  IntColumn get startDate => integer()();
  IntColumn get endDate => integer()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  RealColumn get gpa => real().nullable()();
  IntColumn get totalCredits => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
}

/// 2.2 `courses`
@DataClassName('Course')
class Courses extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get semesterId =>
      integer().references(Semesters, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get code => text()();
  TextColumn get instructor => text()();
  IntColumn get credits => integer().withDefault(const Constant(3))();
  TextColumn get colorHex => text()();
  TextColumn get defaultRoom => text().nullable()();
  IntColumn get createdAt => integer()();
}

/// 2.3 `timetable_sessions` — `day_of_week`: 1 = Saturday … 7 = Friday.
@DataClassName('TimetableSession')
class TimetableSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  IntColumn get dayOfWeek => integer()();
  TextColumn get startTime => text()();
  TextColumn get endTime => text()();
  TextColumn get classroom => text()();
  BoolColumn get repeatWeekly => boolean().withDefault(const Constant(true))();

  /// the design's class cards show a session topic ("مبحث: …").
  TextColumn get topic => text().nullable()();
}

/// 2.4 `assignments`
@DataClassName('Assignment')
class Assignments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();

  /// Overview §3.4.1 lists the assignment's definition date.
  IntColumn get assignedDate => integer().nullable()();
  IntColumn get originalDeadline => integer()();

  /// Denormalized "current" extension (history lives in deadline_extensions).
  IntColumn get extendedDeadline => integer().nullable()();
  TextColumn get extensionReason => text().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();

  /// per-item reminder lead time in minutes (null = no reminder).
  IntColumn get reminderMinutes => integer().nullable()();
  IntColumn get createdAt => integer()();
}

/// 2.5 `checklist_items`
@DataClassName('ChecklistItem')
class ChecklistItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get assignmentId =>
      integer().references(Assignments, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  BoolColumn get isDone => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// 2.6 `projects`
@DataClassName('Project')
class Projects extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();

  /// the design's project card has a "group project" badge.
  BoolColumn get isGroup => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
}

/// 2.7 `project_phases` (+ description, extended_deadline)
@DataClassName('ProjectPhase')
class ProjectPhases extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get projectId =>
      integer().references(Projects, #id, onDelete: KeyAction.cascade)();
  IntColumn get phaseNumber => integer()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  IntColumn get deadline => integer()();
  IntColumn get extendedDeadline => integer().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();

  /// per-item reminder lead time in minutes (null = no reminder).
  IntColumn get reminderMinutes => integer().nullable()();
}

/// 2.8 `project_tasks`
@DataClassName('ProjectTask')
class ProjectTasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get phaseId =>
      integer().references(ProjectPhases, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
}

/// 2.9 `exams` (+ title, description, duration)
@DataClassName('Exam')
class Exams extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get courseId =>
      integer().references(Courses, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();

  /// 'midterm' | 'final' | 'quiz'
  TextColumn get examType => text()();
  IntColumn get examDate => integer()();
  IntColumn get durationMinutes => integer().nullable()();
  TextColumn get classroom => text()();
  TextColumn get seatNumber => text().nullable()();
  TextColumn get topics => text().nullable()();
  TextColumn get description => text().nullable()();
  IntColumn get prepPercent => integer().withDefault(const Constant(0))();

  /// per-item reminder lead time in minutes (null = no reminder).
  IntColumn get reminderMinutes => integer().nullable()();
}

/// 2.10 `events` (+ description, poster_path, reminder_minutes)
@DataClassName('CampusEvent')
class Events extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();

  /// 'academic' | 'workshop' | 'seminar' | 'cultural' | 'sports' | 'personal' | 'other'
  TextColumn get category => text()();
  IntColumn get eventDate => integer()();
  TextColumn get location => text()();

  /// Kept for schema compatibility: always `reminder_minutes != null`.
  BoolColumn get hasReminder => boolean().withDefault(const Constant(false))();
  IntColumn get reminderMinutes => integer().nullable()();
  TextColumn get organizer => text().nullable()();
  TextColumn get posterPath => text().nullable()();
}

/// full deadline-extension history for assignments and phases.
@DataClassName('DeadlineExtension')
class DeadlineExtensions extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// 'assignment' | 'phase'
  TextColumn get activityType => text()();
  IntColumn get activityId => integer()();
  IntColumn get previousDeadline => integer()();
  IntColumn get newDeadline => integer()();
  TextColumn get reason => text().nullable()();
  IntColumn get createdAt => integer()();
}

/// scheduled local reminders (one per dated item).
@DataClassName('Reminder')
class Reminders extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// 'assignment' | 'phase' | 'exam' | 'event' | 'course'
  TextColumn get targetType => text()();
  IntColumn get targetId => integer()();
  IntColumn get fireAt => integer()();

  /// Deterministic per target, so fired history rows may share it.
  IntColumn get notificationId => integer()();
  BoolColumn get isFired => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
}

/// single-row student profile.
@DataClassName('ProfileRow')
class ProfileTable extends Table {
  @override
  String get tableName => 'profile';

  IntColumn get id => integer()();
  TextColumn get name => text().withDefault(const Constant(''))();
  TextColumn get major => text().withDefault(const Constant(''))();
  TextColumn get faculty => text().withDefault(const Constant(''))();
  TextColumn get studentId => text().nullable()();
  TextColumn get photoPath => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
