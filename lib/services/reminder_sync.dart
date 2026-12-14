import 'package:flutter/widgets.dart';

import '../core/l10n/l10n_ext.dart';
import '../data/db/app_database.dart';
import '../data/settings/app_settings.dart';
import '../domain/enums.dart';
import '../domain/status.dart';
import 'notification_service.dart';

/// Keeps the `reminders` table and the scheduled OS notifications in sync
/// with the dated items:
/// create/update → cancel + reschedule; complete/delete/archive → cancel.
class ReminderSync {
  ReminderSync({
    required AppDatabase db,
    required NotificationService notifications,
    required AppSettings Function() settings,
  })  : _db = db,
        _notifications = notifications,
        _settings = settings;

  final AppDatabase _db;
  final NotificationService _notifications;
  final AppSettings Function() _settings;

  /// Deterministic, unique (per target) Android notification id.
  static int notificationIdFor(TargetType type, int targetId) =>
      (type.index + 1) * 10000000 + (targetId % 10000000);

  static String payloadFor(TargetType type, int targetId) => '${type.storage}:$targetId';

  AppLocalizations get _l10n => lookupAppLocalizations(Locale(_settings().languageCode));

  /// Re-evaluates one item: cancels its reminder and schedules a new one if
  /// the item is still pending, in an active semester, and in the future.
  Future<void> syncTarget(TargetType type, int targetId) async {
    await cancelTarget(type, targetId);
    final settings = _settings();
    if (!settings.notificationsEnabled) return;
    final plan = await _plan(type, targetId);
    if (plan == null) return;
    final fireAt = reminderFireTime(
      deadline: plan.when,
      leadMinutes: plan.leadMinutes,
      now: DateTime.now(),
    );
    if (fireAt == null) return;
    final notificationId = notificationIdFor(type, targetId);
    await _db.remindersDao.insertReminder(RemindersCompanion.insert(
      targetType: type.storage,
      targetId: targetId,
      fireAt: fireAt.millisecondsSinceEpoch,
      notificationId: notificationId,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));
    final l10n = _l10n;
    await _notifications.schedule(
      id: notificationId,
      title: plan.title,
      body: plan.body,
      at: fireAt,
      payload: payloadFor(type, targetId),
      channelName: l10n.notifChannelName,
      channelDescription: l10n.notifChannelDescription,
    );
  }

  /// Cancels the item's pending reminder. Reminders that already fired stay
  /// in the table as history for the notifications center.
  Future<void> cancelTarget(TargetType type, int targetId) async {
    await markFired();
    final existing = await _db.remindersDao.remindersFor(type.storage, targetId);
    for (final r in existing.where((r) => !r.isFired)) {
      await _notifications.cancel(r.notificationId);
    }
    await _db.remindersDao.deletePendingFor(type.storage, targetId);
  }

  /// Cancels reminders whose target row was deleted (e.g. by a cascade).
  Future<void> purgeOrphans() async {
    final all = await _db.remindersDao.allReminders();
    if (all.isEmpty) return;
    final assignmentIds = (await _db.select(_db.assignments).get()).map((e) => e.id).toSet();
    final phaseIds = (await _db.select(_db.projectPhases).get()).map((e) => e.id).toSet();
    final examIds = (await _db.select(_db.exams).get()).map((e) => e.id).toSet();
    final eventIds = (await _db.select(_db.events).get()).map((e) => e.id).toSet();
    final courseIds = (await _db.select(_db.courses).get()).map((e) => e.id).toSet();
    final orphanIds = <int>[];
    for (final r in all) {
      final type = TargetType.tryParse(r.targetType);
      final alive = switch (type) {
        TargetType.assignment => assignmentIds.contains(r.targetId),
        TargetType.phase => phaseIds.contains(r.targetId),
        TargetType.exam => examIds.contains(r.targetId),
        TargetType.event => eventIds.contains(r.targetId),
        TargetType.course => courseIds.contains(r.targetId),
        null => false,
      };
      if (!alive) {
        await _notifications.cancel(r.notificationId);
        orphanIds.add(r.id);
      }
    }
    await _db.remindersDao.deleteByIds(orphanIds);
    await _db.activitiesDao.purgeOrphanExtensions();
  }

  /// Cancels everything and reschedules every pending item. Used at start-up,
  /// after import/reset, when notifications are toggled and on locale change.
  Future<void> resyncAll() async {
    await cancelAll();
    if (!_settings().notificationsEnabled) return;
    final active = await _db.semestersDao.activeSemester();
    if (active != null) {
      final courses = await _db.coursesDao.coursesOfSemester(active.id);
      final courseIds = courses.map((c) => c.id).toList();
      final assignments = await _db.activitiesDao.assignmentsOfCourses(courseIds);
      for (final a in assignments) {
        await syncTarget(TargetType.assignment, a.id);
      }
      final projects = await _db.activitiesDao.projectsOfCourses(courseIds);
      final phases = await _db.activitiesDao.phasesOf(projects.map((p) => p.id));
      for (final p in phases) {
        await syncTarget(TargetType.phase, p.id);
      }
      final exams = await _db.activitiesDao.examsOfCourses(courseIds);
      for (final e in exams) {
        await syncTarget(TargetType.exam, e.id);
      }
    }
    final events = await _db.eventsDao.allEvents();
    for (final e in events) {
      await syncTarget(TargetType.event, e.id);
    }
  }

  /// Cancels every pending reminder; fired ones are kept as history.
  Future<void> cancelAll() async {
    await markFired();
    await _notifications.cancelAll();
    await _db.remindersDao.deletePending();
  }

  /// Marks past reminders as fired (for the notifications center).
  Future<void> markFired() =>
      _db.remindersDao.markFiredBefore(DateTime.now().millisecondsSinceEpoch);

  // ---------------------------------------------------------------------------

  Future<bool> _courseIsActive(int courseId) async {
    final course = await _db.coursesDao.courseById(courseId);
    if (course == null) return false;
    final semester = await _db.semestersDao.semesterById(course.semesterId);
    return semester != null && !semester.isArchived;
  }

  Future<Course?> _course(int id) => _db.coursesDao.courseById(id);

  Future<_ReminderPlan?> _plan(TargetType type, int id) async {
    final l10n = _l10n;
    final fmt = dateFormatterOf(l10n);
    switch (type) {
      case TargetType.assignment:
        final a = await _db.activitiesDao.assignmentById(id);
        if (a == null || a.isCompleted || !await _courseIsActive(a.courseId)) return null;
        final course = await _course(a.courseId);
        final when = DateTime.fromMillisecondsSinceEpoch(a.extendedDeadline ?? a.originalDeadline);
        return _ReminderPlan(
          when: when,
          leadMinutes: a.reminderMinutes,
          title: l10n.notifAssignmentTitle(a.title),
          body: l10n.notifBody(course?.title ?? '', fmt.dayMonthTime(when)),
        );
      case TargetType.phase:
        final p = await _db.activitiesDao.phaseById(id);
        if (p == null || p.isCompleted) return null;
        final project = await _db.activitiesDao.projectById(p.projectId);
        if (project == null || !await _courseIsActive(project.courseId)) return null;
        final when = DateTime.fromMillisecondsSinceEpoch(p.extendedDeadline ?? p.deadline);
        return _ReminderPlan(
          when: when,
          leadMinutes: p.reminderMinutes,
          title: l10n.notifPhaseTitle(p.title),
          body: l10n.notifBody(project.title, fmt.dayMonthTime(when)),
        );
      case TargetType.exam:
        final e = await _db.activitiesDao.examById(id);
        if (e == null || !await _courseIsActive(e.courseId)) return null;
        final when = DateTime.fromMillisecondsSinceEpoch(e.examDate);
        return _ReminderPlan(
          when: when,
          leadMinutes: e.reminderMinutes,
          title: l10n.notifExamTitle(e.title),
          body: l10n.notifBody(e.classroom, fmt.dayMonthTime(when)),
        );
      case TargetType.event:
        final ev = await _db.eventsDao.eventById(id);
        if (ev == null) return null;
        final when = DateTime.fromMillisecondsSinceEpoch(ev.eventDate);
        return _ReminderPlan(
          when: when,
          leadMinutes: ev.reminderMinutes,
          title: l10n.notifEventTitle(ev.title),
          body: l10n.notifBody(ev.location, fmt.dayMonthTime(when)),
        );
      case TargetType.course:
        // Courses have no reminders of their own in this release.
        return null;
    }
  }
}

class _ReminderPlan {
  const _ReminderPlan({
    required this.when,
    required this.leadMinutes,
    required this.title,
    required this.body,
  });

  final DateTime when;
  final int? leadMinutes;
  final String title;
  final String body;
}

