import 'package:campuslife/data/db/app_database.dart';
import 'package:campuslife/data/settings/app_settings.dart';
import 'package:campuslife/domain/enums.dart';
import 'package:campuslife/services/notification_service.dart';
import 'package:campuslife/services/reminder_sync.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> count(String table, [String where = '1 = 1']) async =>
      (await db.customSelect('SELECT COUNT(*) AS c FROM $table WHERE $where').getSingle())
          .read<int>('c');

  test('first open seeds one active semester with demo data', () async {
    expect(await count('semesters', 'is_archived = 0'), 1);
    expect(await count('courses'), greaterThan(0));
    expect(await count('assignments'), greaterThan(0));
  });

  test('foreign keys are declared and enforced', () async {
    final pragma = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(pragma.read<int>('foreign_keys'), 1);
    final fks = await db
        .customSelect("SELECT m.name FROM sqlite_master m "
            "JOIN pragma_foreign_key_list(m.name) p WHERE m.type = 'table'")
        .get();
    expect(fks.length, 8);
  });

  test('deleting a course cascades to its sessions, work and exams', () async {
    final course = (await db.select(db.courses).get()).first;
    await (db.delete(db.courses)..where((c) => c.id.equals(course.id))).go();
    for (final table in ['timetable_sessions', 'assignments', 'projects', 'exams']) {
      expect(await count(table, 'course_id = ${course.id}'), 0, reason: table);
    }
    expect(await count('checklist_items', 'assignment_id NOT IN (SELECT id FROM assignments)'), 0);
  });

  test('re-syncing reminders keeps the ones that already fired', () async {
    final sync = ReminderSync(
      db: db,
      notifications: NotificationService(), // not initialised: OS calls are no-ops
      settings: () => const AppSettings(),
    );
    final past = DateTime.now().subtract(const Duration(hours: 1)).millisecondsSinceEpoch;
    await db.remindersDao.insertReminder(RemindersCompanion.insert(
      targetType: TargetType.event.storage,
      targetId: 1,
      fireAt: past,
      notificationId: ReminderSync.notificationIdFor(TargetType.event, 1),
      createdAt: past,
    ));

    await sync.resyncAll();

    final fired = await (db.select(db.reminders)..where((r) => r.fireAt.equals(past))).get();
    expect(fired, hasLength(1));
    expect(fired.single.isFired, isTrue);
  });
}
