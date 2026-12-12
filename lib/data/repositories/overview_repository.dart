import 'package:drift/drift.dart';

import '../../core/utils/date_utils.dart';
import '../../domain/enums.dart';
import '../../domain/models.dart';
import '../db/app_database.dart';
import 'read_models.dart';

/// Cross-feature read models: dashboard, calendar, search, reminders, stats.
class OverviewRepository {
  OverviewRepository(this._db) : _loader = ReadModelLoader(_db);

  final AppDatabase _db;
  final ReadModelLoader _loader;

  // --- dashboard -------------------------------------------------------------

  Stream<DashboardData> watchDashboard(DateTime today) => watchDatabase(_db, () async {
        final now = DateTime.now();
        final semester = await _db.semestersDao.activeSemester();
        final profile = await _db.profileDao.profile();
        final courses = semester == null
            ? const <Course>[]
            : await _db.coursesDao.coursesOfSemester(semester.id);
        final assignments = await _loader.assignments(courses);
        final projects = await _loader.projects(courses);
        final exams = await _loader.exams(courses);
        final sessions = await _loader.sessions(courses);
        final events = await _db.eventsDao.allEvents();

        final todayIndex = DateUtilsX.dayIndexOf(today);
        final todaySessions = sessions.where((s) => s.session.dayOfWeek == todayIndex).toList()
          ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));

        final work = <WorkItem>[
          for (final a in assignments)
            if (!a.assignment.isCompleted) WorkItem.assignment(a),
          for (final p in projects)
            for (final ph in p.phases)
              if (!ph.phase.isCompleted) WorkItem.phase(ph, p),
        ]..sort((a, b) => a.deadline.compareTo(b.deadline));

        ExamView? nextExam;
        for (final e in exams) {
          if (!e.date.isBefore(now)) {
            nextExam = e;
            break;
          }
        }
        CampusEvent? nextEvent;
        for (final e in events) {
          if (e.eventDate >= now.millisecondsSinceEpoch) {
            nextEvent = e;
            break;
          }
        }

        return DashboardData(
          semester: semester,
          profile: profile,
          courseCount: courses.length,
          totalCredits: courses.fold<int>(0, (sum, c) => sum + c.credits),
          activeAssignments: assignments.where((a) => !a.assignment.isCompleted).length,
          todaySessions: todaySessions,
          upcomingWork: work,
          nextExam: nextExam,
          nextEvent: nextEvent,
        );
      });

  // --- calendar --------------------------------------------------------------

  Stream<CalendarData> watchCalendar() => watchDatabase(_db, () async {
        final semester = await _db.semestersDao.activeSemester();
        final courses = semester == null
            ? const <Course>[]
            : await _db.coursesDao.coursesOfSemester(semester.id);
        final assignments = await _loader.assignments(courses);
        final projects = await _loader.projects(courses);
        final exams = await _loader.exams(courses);
        final sessions = await _loader.sessions(courses);
        final events = await _db.eventsDao.allEvents();

        final items = <CalendarItem>[
          for (final a in assignments)
            CalendarItem(
              type: CalendarItemType.assignment,
              id: a.id,
              title: a.assignment.title,
              subtitle: a.course.title,
              start: a.deadline,
              colorHex: a.course.colorHex,
              courseId: a.course.id,
              isDone: a.assignment.isCompleted,
            ),
          for (final p in projects)
            for (final ph in p.phases)
              CalendarItem(
                type: CalendarItemType.phase,
                id: p.id,
                title: ph.phase.title,
                subtitle: p.project.title,
                start: ph.deadline,
                colorHex: p.course.colorHex,
                courseId: p.course.id,
                isDone: ph.phase.isCompleted,
              ),
          for (final e in exams)
            CalendarItem(
              type: CalendarItemType.exam,
              id: e.id,
              title: e.exam.title,
              subtitle: e.exam.classroom,
              start: e.date,
              colorHex: e.course.colorHex,
              courseId: e.course.id,
            ),
          for (final ev in events)
            CalendarItem(
              type: CalendarItemType.event,
              id: ev.id,
              title: ev.title,
              subtitle: ev.location,
              start: DateUtilsX.fromMs(ev.eventDate),
            ),
        ]..sort((a, b) => a.start.compareTo(b.start));

        return CalendarData(
          semester: semester,
          items: items,
          sessions: sessions,
          courses: courses,
        );
      });

  // --- search ----------------------------------------------------------------

  Stream<List<SearchItem>> watchSearchIndex() => watchDatabase(_db, () async {
        final courses = await _loader.activeCourses();
        final assignments = await _loader.assignments(courses);
        final projects = await _loader.projects(courses);
        final exams = await _loader.exams(courses);
        final events = await _db.eventsDao.allEvents();
        return [
          for (final c in courses)
            SearchItem(
              type: SearchItemType.course,
              id: c.id,
              title: c.title,
              subtitle: '${c.code} • ${c.instructor}',
            ),
          for (final a in assignments)
            SearchItem(
              type: SearchItemType.assignment,
              id: a.id,
              title: a.assignment.title,
              subtitle: a.course.title,
              date: a.deadline,
            ),
          for (final p in projects) ...[
            SearchItem(
              type: SearchItemType.project,
              id: p.id,
              title: p.project.title,
              subtitle: p.course.title,
              date: p.currentPhase?.deadline,
            ),
            for (final ph in p.phases)
              SearchItem(
                type: SearchItemType.project,
                id: p.id,
                title: ph.phase.title,
                subtitle: '${p.project.title} • ${p.course.title}',
                date: ph.deadline,
              ),
          ],
          for (final e in exams)
            SearchItem(
              type: SearchItemType.exam,
              id: e.id,
              title: e.exam.title,
              subtitle: '${e.course.title} • ${e.exam.classroom}',
              date: e.date,
            ),
          for (final ev in events)
            SearchItem(
              type: SearchItemType.event,
              id: ev.id,
              title: ev.title,
              subtitle: ev.location,
              date: DateUtilsX.fromMs(ev.eventDate),
            ),
        ];
      });

  // --- notifications center ---------------------------------------------------

  Stream<List<ReminderView>> watchReminders() => watchDatabase(_db, () async {
        final reminders = await _db.remindersDao.allReminders();
        final views = <ReminderView>[];
        for (final r in reminders) {
          final type = TargetType.tryParse(r.targetType);
          if (type == null) continue;
          final view = await _reminderView(r, type);
          if (view != null) views.add(view);
        }
        return views;
      });

  Future<ReminderView?> _reminderView(Reminder r, TargetType type) async {
    switch (type) {
      case TargetType.assignment:
        final a = await _db.activitiesDao.assignmentById(r.targetId);
        if (a == null) return null;
        final c = await _db.coursesDao.courseById(a.courseId);
        return ReminderView(
          reminder: r,
          type: type,
          title: a.title,
          subtitle: c?.title ?? '',
          targetTime: DateUtilsX.fromMs(a.extendedDeadline ?? a.originalDeadline),
          courseId: a.courseId,
        );
      case TargetType.phase:
        final p = await _db.activitiesDao.phaseById(r.targetId);
        if (p == null) return null;
        final project = await _db.activitiesDao.projectById(p.projectId);
        return ReminderView(
          reminder: r,
          type: type,
          title: p.title,
          subtitle: project?.title ?? '',
          targetTime: DateUtilsX.fromMs(p.extendedDeadline ?? p.deadline),
          courseId: project?.courseId,
        );
      case TargetType.exam:
        final e = await _db.activitiesDao.examById(r.targetId);
        if (e == null) return null;
        final c = await _db.coursesDao.courseById(e.courseId);
        return ReminderView(
          reminder: r,
          type: type,
          title: e.title,
          subtitle: '${c?.title ?? ''} • ${e.classroom}',
          targetTime: DateUtilsX.fromMs(e.examDate),
          courseId: e.courseId,
        );
      case TargetType.event:
        final ev = await _db.eventsDao.eventById(r.targetId);
        if (ev == null) return null;
        return ReminderView(
          reminder: r,
          type: type,
          title: ev.title,
          subtitle: ev.location,
          targetTime: DateUtilsX.fromMs(ev.eventDate),
        );
      case TargetType.course:
        return null;
    }
  }

  /// Project id of a phase (calendar/search/reminder links open the project).
  Future<int?> projectIdOfPhase(int phaseId) async =>
      (await _db.activitiesDao.phaseById(phaseId))?.projectId;

  // --- data management -------------------------------------------------------

  Stream<DataStats> watchStats({Future<int?> Function()? fileSize}) =>
      watchDatabase(_db, () async {
        Future<int> count(TableInfo<Table, Object?> table) async {
          final row = await _db
              .customSelect('SELECT COUNT(*) AS c FROM ${table.actualTableName}')
              .getSingle();
          return row.read<int>('c');
        }

        var total = 0;
        for (final t in _db.orderedTables) {
          total += await count(t);
        }
        return DataStats(
          semesters: await count(_db.semesters),
          courses: await count(_db.courses),
          assignments: await count(_db.assignments),
          projects: await count(_db.projects),
          exams: await count(_db.exams),
          events: await count(_db.events),
          totalRecords: total,
          fileBytes: fileSize == null ? null : await fileSize(),
        );
      });
}
