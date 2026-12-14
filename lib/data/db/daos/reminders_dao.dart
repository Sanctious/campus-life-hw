import 'package:drift/drift.dart';

import '../app_database.dart';

part 'reminders_dao.g.dart';

@DriftAccessor(tables: [Reminders])
class RemindersDao extends DatabaseAccessor<AppDatabase> with _$RemindersDaoMixin {
  RemindersDao(super.db);

  Future<List<Reminder>> allReminders() =>
      (select(reminders)..orderBy([(r) => OrderingTerm.asc(r.fireAt)])).get();

  Future<List<Reminder>> remindersFor(String targetType, int targetId) => (select(reminders)
        ..where((r) => r.targetType.equals(targetType) & r.targetId.equals(targetId)))
      .get();

  Future<int> insertReminder(RemindersCompanion entry) => into(reminders).insert(entry);

  Future<void> deleteFor(String targetType, int targetId) => (delete(reminders)
        ..where((r) => r.targetType.equals(targetType) & r.targetId.equals(targetId)))
      .go();

  Future<void> deleteAll() => delete(reminders).go();

  /// Deletes reminders that have not fired yet (fired ones are history).
  Future<void> deletePending() => (delete(reminders)..where((r) => r.isFired.equals(false))).go();

  Future<void> deletePendingFor(String targetType, int targetId) => (delete(reminders)
        ..where((r) =>
            r.targetType.equals(targetType) &
            r.targetId.equals(targetId) &
            r.isFired.equals(false)))
      .go();

  /// Marks reminders whose time has passed as fired.
  Future<void> markFiredBefore(int epochMs) =>
      (update(reminders)..where((r) => r.fireAt.isSmallerOrEqualValue(epochMs)))
          .write(const RemindersCompanion(isFired: Value(true)));

  Future<void> deleteByIds(Iterable<int> ids) {
    final list = ids.toList();
    if (list.isEmpty) return Future.value();
    return (delete(reminders)..where((r) => r.id.isIn(list))).go();
  }
}
