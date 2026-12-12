import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'daos/activities_dao.dart';
import 'daos/courses_dao.dart';
import 'daos/events_dao.dart';
import 'daos/profile_dao.dart';
import 'daos/reminders_dao.dart';
import 'daos/semesters_dao.dart';
import 'seed.dart';
import 'tables/tables.dart';

export 'tables/tables.dart';

part 'app_database.g.dart';

/// The CampusLife SQLite database (Drift). `app_database.g.dart` is produced
/// by `dart run build_runner build --delete-conflicting-outputs`.
@DriftDatabase(
  tables: [
    Semesters,
    Courses,
    TimetableSessions,
    Assignments,
    ChecklistItems,
    Projects,
    ProjectPhases,
    ProjectTasks,
    Exams,
    Events,
    DeadlineExtensions,
    Reminders,
    ProfileTable,
  ],
  daos: [
    SemestersDao,
    CoursesDao,
    ActivitiesDao,
    EventsDao,
    RemindersDao,
    ProfileDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  static const String fileName = 'campuslife';

  static QueryExecutor _openConnection() => driftDatabase(name: fileName);

  /// First release: no migrations needed yet.
  @override
  int get schemaVersion => 1;

  /// Indexes on FK and date columns (+ the unique notification id).
  static const List<String> _indexStatements = [
    'CREATE INDEX IF NOT EXISTS idx_courses_semester ON courses (semester_id)',
    'CREATE INDEX IF NOT EXISTS idx_sessions_course ON timetable_sessions (course_id)',
    'CREATE INDEX IF NOT EXISTS idx_sessions_day ON timetable_sessions (day_of_week)',
    'CREATE INDEX IF NOT EXISTS idx_assignments_course ON assignments (course_id)',
    'CREATE INDEX IF NOT EXISTS idx_assignments_deadline ON assignments (original_deadline)',
    'CREATE INDEX IF NOT EXISTS idx_assignments_ext_deadline ON assignments (extended_deadline)',
    'CREATE INDEX IF NOT EXISTS idx_checklist_assignment ON checklist_items (assignment_id)',
    'CREATE INDEX IF NOT EXISTS idx_projects_course ON projects (course_id)',
    'CREATE INDEX IF NOT EXISTS idx_phases_project ON project_phases (project_id)',
    'CREATE INDEX IF NOT EXISTS idx_phases_deadline ON project_phases (deadline)',
    'CREATE INDEX IF NOT EXISTS idx_tasks_phase ON project_tasks (phase_id)',
    'CREATE INDEX IF NOT EXISTS idx_exams_course ON exams (course_id)',
    'CREATE INDEX IF NOT EXISTS idx_exams_date ON exams (exam_date)',
    'CREATE INDEX IF NOT EXISTS idx_events_date ON events (event_date)',
    'CREATE INDEX IF NOT EXISTS idx_extensions_target ON deadline_extensions (activity_type, activity_id)',
    'CREATE INDEX IF NOT EXISTS idx_reminders_target ON reminders (target_type, target_id)',
    'CREATE INDEX IF NOT EXISTS idx_reminders_fire_at ON reminders (fire_at)',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_reminders_notification ON reminders (notification_id)',
  ];

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          for (final statement in _indexStatements) {
            await customStatement(statement);
          }
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          if (details.wasCreated) {
            // First launch: the database is empty, fill it with demo data.
            await DemoSeeder(this).seed(DateTime.now());
          }
        },
      );

  /// Every table in dependency order (parents first) — used by reset/import.
  List<TableInfo<Table, Object?>> get orderedTables => [
        semesters,
        courses,
        timetableSessions,
        assignments,
        checklistItems,
        projects,
        projectPhases,
        projectTasks,
        exams,
        events,
        deadlineExtensions,
        reminders,
        profileTable,
      ];

  /// Deletes all rows from all tables (children first).
  Future<void> wipeAll() async {
    await transaction(() async {
      for (final table in orderedTables.reversed) {
        await delete(table).go();
      }
    });
  }
}
