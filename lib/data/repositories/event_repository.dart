import 'package:drift/drift.dart';

import '../../domain/enums.dart';
import '../../services/reminder_sync.dart';
import '../db/app_database.dart';
import 'read_models.dart';

class EventInput {
  const EventInput({
    required this.title,
    required this.category,
    required this.date,
    required this.location,
    this.description,
    this.organizer,
    this.posterPath,
    this.reminderMinutes,
  });

  final String title;
  final EventCategory category;
  final DateTime date;
  final String location;
  final String? description;
  final String? organizer;
  final String? posterPath;

  /// null = no reminder.
  final int? reminderMinutes;
}

class EventRepository {
  EventRepository(this._db, this._sync);

  final AppDatabase _db;
  final ReminderSync _sync;

  Stream<List<CampusEvent>> watchAll() => watchDatabase(_db, _db.eventsDao.allEvents);

  Stream<CampusEvent?> watchEvent(int id) => watchDatabase(_db, () => _db.eventsDao.eventById(id));

  Future<int> saveEvent(int? id, EventInput input) async {
    final companion = EventsCompanion(
      title: Value(input.title),
      category: Value(input.category.storage),
      eventDate: Value(input.date.millisecondsSinceEpoch),
      location: Value(input.location),
      description: Value(input.description),
      organizer: Value(input.organizer),
      posterPath: Value(input.posterPath),
      reminderMinutes: Value(input.reminderMinutes),
      // Schema compatibility: has_reminder = reminder_minutes != null.
      hasReminder: Value(input.reminderMinutes != null),
    );
    final int eventId;
    if (id == null) {
      eventId = await _db.eventsDao.insertEvent(companion);
    } else {
      await _db.eventsDao.updateEvent(id, companion);
      eventId = id;
    }
    await _sync.syncTarget(TargetType.event, eventId);
    return eventId;
  }

  Future<void> deleteEvent(int id) async {
    await _sync.cancelTarget(TargetType.event, id);
    await _db.eventsDao.deleteEvent(id);
  }
}
