import 'package:drift/drift.dart';

import '../app_database.dart';

part 'events_dao.g.dart';

@DriftAccessor(tables: [Events])
class EventsDao extends DatabaseAccessor<AppDatabase> with _$EventsDaoMixin {
  EventsDao(super.db);

  Future<List<CampusEvent>> allEvents() =>
      (select(events)..orderBy([(e) => OrderingTerm.asc(e.eventDate)])).get();

  Future<CampusEvent?> eventById(int id) =>
      (select(events)..where((e) => e.id.equals(id))).getSingleOrNull();

  Future<int> insertEvent(EventsCompanion entry) => into(events).insert(entry);

  Future<void> updateEvent(int id, EventsCompanion entry) =>
      (update(events)..where((e) => e.id.equals(id))).write(entry);

  Future<void> deleteEvent(int id) => (delete(events)..where((e) => e.id.equals(id))).go();
}
