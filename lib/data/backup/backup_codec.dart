import '../../core/constants.dart';
import '../db/app_database.dart';
import '../../core/utils/num_utils.dart';

/// Thrown when a JSON backup is malformed or not a CampusLife backup.
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => 'BackupFormatException: $message';
}

/// Every table's rows, flat. The JSON form is nested (Schema §3, extended).
class BackupSnapshot {
  const BackupSnapshot({
    this.profile,
    this.semesters = const [],
    this.courses = const [],
    this.sessions = const [],
    this.assignments = const [],
    this.checklist = const [],
    this.projects = const [],
    this.phases = const [],
    this.tasks = const [],
    this.exams = const [],
    this.events = const [],
    this.extensions = const [],
    this.reminders = const [],
  });

  final ProfileRow? profile;
  final List<Semester> semesters;
  final List<Course> courses;
  final List<TimetableSession> sessions;
  final List<Assignment> assignments;
  final List<ChecklistItem> checklist;
  final List<Project> projects;
  final List<ProjectPhase> phases;
  final List<ProjectTask> tasks;
  final List<Exam> exams;
  final List<CampusEvent> events;
  final List<DeadlineExtension> extensions;
  final List<Reminder> reminders;

  int get recordCount =>
      (profile == null ? 0 : 1) +
      semesters.length +
      courses.length +
      sessions.length +
      assignments.length +
      checklist.length +
      projects.length +
      phases.length +
      tasks.length +
      exams.length +
      events.length +
      extensions.length +
      reminders.length;
}

/// Pure JSON <-> [BackupSnapshot] mapping (no I/O, unit-tested).
///
/// Format (CHANGES.md documents the extension of Schema §3):
/// `{app, version, format, exportedAt, profile, semesters:[{…, courses:[{…,
/// sessions, assignments:[{…, checklist, extensions}], projects:[{…,
/// phases:[{…, tasks, extensions}]}], exams}]}], events, reminders}`.
/// Every object keeps its `id` so relations and reminder targets survive.
abstract final class BackupCodec {
  static Map<String, dynamic> encode(BackupSnapshot s, {required DateTime exportedAt}) {
    List<Map<String, dynamic>> extensionsOf(String type, int id) => [
          for (final x in s.extensions)
            if (x.activityType == type && x.activityId == id)
              {
                'id': x.id,
                'previousDeadline': x.previousDeadline,
                'newDeadline': x.newDeadline,
                'reason': x.reason,
                'createdAt': x.createdAt,
              },
        ];

    Map<String, dynamic> course(Course c) => {
          'id': c.id,
          'title': c.title,
          'code': c.code,
          'instructor': c.instructor,
          'credits': c.credits,
          'colorHex': c.colorHex,
          'defaultRoom': c.defaultRoom,
          'createdAt': c.createdAt,
          'sessions': [
            for (final t in s.sessions)
              if (t.courseId == c.id)
                {
                  'id': t.id,
                  'dayOfWeek': t.dayOfWeek,
                  'startTime': t.startTime,
                  'endTime': t.endTime,
                  'classroom': t.classroom,
                  'repeatWeekly': t.repeatWeekly,
                  'topic': t.topic,
                },
          ],
          'assignments': [
            for (final a in s.assignments)
              if (a.courseId == c.id)
                {
                  'id': a.id,
                  'title': a.title,
                  'description': a.description,
                  'assignedDate': a.assignedDate,
                  'originalDeadline': a.originalDeadline,
                  'extendedDeadline': a.extendedDeadline,
                  'extensionReason': a.extensionReason,
                  'isCompleted': a.isCompleted,
                  'reminderMinutes': a.reminderMinutes,
                  'createdAt': a.createdAt,
                  'checklist': [
                    for (final i in s.checklist)
                      if (i.assignmentId == a.id)
                        {'id': i.id, 'title': i.title, 'isDone': i.isDone, 'sortOrder': i.sortOrder},
                  ],
                  'extensions': extensionsOf('assignment', a.id),
                },
          ],
          'projects': [
            for (final p in s.projects)
              if (p.courseId == c.id)
                {
                  'id': p.id,
                  'title': p.title,
                  'description': p.description,
                  'isGroup': p.isGroup,
                  'createdAt': p.createdAt,
                  'phases': [
                    for (final ph in s.phases)
                      if (ph.projectId == p.id)
                        {
                          'id': ph.id,
                          'phaseNumber': ph.phaseNumber,
                          'title': ph.title,
                          'description': ph.description,
                          'deadline': ph.deadline,
                          'extendedDeadline': ph.extendedDeadline,
                          'isCompleted': ph.isCompleted,
                          'reminderMinutes': ph.reminderMinutes,
                          'tasks': [
                            for (final t in s.tasks)
                              if (t.phaseId == ph.id)
                                {'id': t.id, 'title': t.title, 'isCompleted': t.isCompleted},
                          ],
                          'extensions': extensionsOf('phase', ph.id),
                        },
                  ],
                },
          ],
          'exams': [
            for (final e in s.exams)
              if (e.courseId == c.id)
                {
                  'id': e.id,
                  'title': e.title,
                  'examType': e.examType,
                  'examDate': e.examDate,
                  'durationMinutes': e.durationMinutes,
                  'classroom': e.classroom,
                  'seatNumber': e.seatNumber,
                  'topics': e.topics,
                  'description': e.description,
                  'prepPercent': e.prepPercent,
                  'reminderMinutes': e.reminderMinutes,
                },
          ],
        };

    return {
      'app': AppDefaults.backupAppName,
      'version': AppDefaults.backupVersion,
      'format': AppDefaults.backupFormat,
      'exportedAt': exportedAt.toUtc().toIso8601String(),
      'profile': s.profile == null
          ? null
          : {
              'name': s.profile!.name,
              'major': s.profile!.major,
              'faculty': s.profile!.faculty,
              'studentId': s.profile!.studentId,
              'photoPath': s.profile!.photoPath,
            },
      'semesters': [
        for (final sem in s.semesters)
          {
            'id': sem.id,
            'title': sem.title,
            'startDate': sem.startDate,
            'endDate': sem.endDate,
            'isArchived': sem.isArchived,
            'gpa': sem.gpa,
            'totalCredits': sem.totalCredits,
            'createdAt': sem.createdAt,
            'courses': [
              for (final c in s.courses)
                if (c.semesterId == sem.id) course(c),
            ],
          },
      ],
      'events': [
        for (final e in s.events)
          {
            'id': e.id,
            'title': e.title,
            'description': e.description,
            'category': e.category,
            'eventDate': e.eventDate,
            'location': e.location,
            'hasReminder': e.hasReminder,
            'reminderMinutes': e.reminderMinutes,
            'organizer': e.organizer,
            'posterPath': e.posterPath,
          },
      ],
      'reminders': [
        for (final r in s.reminders)
          {
            'id': r.id,
            'targetType': r.targetType,
            'targetId': r.targetId,
            'fireAt': r.fireAt,
            'notificationId': r.notificationId,
            'isFired': r.isFired,
            'createdAt': r.createdAt,
          },
      ],
    };
  }

  /// Parses and validates a backup. Throws [BackupFormatException].
  static BackupSnapshot decode(Object? json) {
    final root = _map(json, 'root');
    if (root['app'] != AppDefaults.backupAppName) {
      throw const BackupFormatException('not a CampusLife backup');
    }
    final semesters = <Semester>[];
    final courses = <Course>[];
    final sessions = <TimetableSession>[];
    final assignments = <Assignment>[];
    final checklist = <ChecklistItem>[];
    final projects = <Project>[];
    final phases = <ProjectPhase>[];
    final tasks = <ProjectTask>[];
    final exams = <Exam>[];
    final events = <CampusEvent>[];
    final extensions = <DeadlineExtension>[];
    final reminders = <Reminder>[];

    void readExtensions(Map<String, dynamic> owner, String type, int ownerId) {
      for (final x in _list(owner, 'extensions', optional: true)) {
        final m = _map(x, 'extension');
        extensions.add(DeadlineExtension(
          id: _int(m, 'id'),
          activityType: type,
          activityId: ownerId,
          previousDeadline: _int(m, 'previousDeadline'),
          newDeadline: _int(m, 'newDeadline'),
          reason: _optStr(m, 'reason'),
          createdAt: _int(m, 'createdAt'),
        ));
      }
    }

    for (final semJson in _list(root, 'semesters')) {
      final sm = _map(semJson, 'semester');
      final semId = _int(sm, 'id');
      semesters.add(Semester(
        id: semId,
        title: _str(sm, 'title'),
        startDate: _int(sm, 'startDate'),
        endDate: _int(sm, 'endDate'),
        isArchived: _bool(sm, 'isArchived'),
        gpa: _optDouble(sm, 'gpa'),
        totalCredits: _optInt(sm, 'totalCredits') ?? 0,
        createdAt: _optInt(sm, 'createdAt') ?? 0,
      ));
      for (final cJson in _list(sm, 'courses', optional: true)) {
        final cm = _map(cJson, 'course');
        final courseId = _int(cm, 'id');
        courses.add(Course(
          id: courseId,
          semesterId: semId,
          title: _str(cm, 'title'),
          code: _str(cm, 'code'),
          instructor: _str(cm, 'instructor'),
          credits: _optInt(cm, 'credits') ?? 3,
          colorHex: _str(cm, 'colorHex'),
          defaultRoom: _optStr(cm, 'defaultRoom'),
          createdAt: _optInt(cm, 'createdAt') ?? 0,
        ));
        for (final tJson in _list(cm, 'sessions', optional: true)) {
          final tm = _map(tJson, 'session');
          final day = _int(tm, 'dayOfWeek');
          if (day < 1 || day > 7) throw const BackupFormatException('dayOfWeek out of range');
          sessions.add(TimetableSession(
            id: _int(tm, 'id'),
            courseId: courseId,
            dayOfWeek: day,
            startTime: _str(tm, 'startTime'),
            endTime: _str(tm, 'endTime'),
            classroom: _str(tm, 'classroom'),
            repeatWeekly: _optBool(tm, 'repeatWeekly') ?? true,
            topic: _optStr(tm, 'topic'),
          ));
        }
        for (final aJson in _list(cm, 'assignments', optional: true)) {
          final am = _map(aJson, 'assignment');
          final aId = _int(am, 'id');
          assignments.add(Assignment(
            id: aId,
            courseId: courseId,
            title: _str(am, 'title'),
            description: _optStr(am, 'description'),
            assignedDate: _optInt(am, 'assignedDate'),
            originalDeadline: _int(am, 'originalDeadline'),
            extendedDeadline: _optInt(am, 'extendedDeadline'),
            extensionReason: _optStr(am, 'extensionReason'),
            isCompleted: _optBool(am, 'isCompleted') ?? false,
            reminderMinutes: _optInt(am, 'reminderMinutes'),
            createdAt: _optInt(am, 'createdAt') ?? 0,
          ));
          var order = 0;
          for (final iJson in _list(am, 'checklist', optional: true)) {
            final im = _map(iJson, 'checklist item');
            checklist.add(ChecklistItem(
              id: _int(im, 'id'),
              assignmentId: aId,
              title: _str(im, 'title'),
              isDone: _optBool(im, 'isDone') ?? false,
              sortOrder: _optInt(im, 'sortOrder') ?? order,
            ));
            order++;
          }
          readExtensions(am, 'assignment', aId);
        }
        for (final pJson in _list(cm, 'projects', optional: true)) {
          final pm = _map(pJson, 'project');
          final pId = _int(pm, 'id');
          projects.add(Project(
            id: pId,
            courseId: courseId,
            title: _str(pm, 'title'),
            description: _optStr(pm, 'description'),
            isGroup: _optBool(pm, 'isGroup') ?? false,
            createdAt: _optInt(pm, 'createdAt') ?? 0,
          ));
          for (final phJson in _list(pm, 'phases', optional: true)) {
            final hm = _map(phJson, 'phase');
            final phId = _int(hm, 'id');
            phases.add(ProjectPhase(
              id: phId,
              projectId: pId,
              phaseNumber: _int(hm, 'phaseNumber'),
              title: _str(hm, 'title'),
              description: _optStr(hm, 'description'),
              deadline: _int(hm, 'deadline'),
              extendedDeadline: _optInt(hm, 'extendedDeadline'),
              isCompleted: _optBool(hm, 'isCompleted') ?? false,
              reminderMinutes: _optInt(hm, 'reminderMinutes'),
            ));
            for (final tJson in _list(hm, 'tasks', optional: true)) {
              final tm = _map(tJson, 'task');
              tasks.add(ProjectTask(
                id: _int(tm, 'id'),
                phaseId: phId,
                title: _str(tm, 'title'),
                isCompleted: _optBool(tm, 'isCompleted') ?? false,
              ));
            }
            readExtensions(hm, 'phase', phId);
          }
        }
        for (final eJson in _list(cm, 'exams', optional: true)) {
          final em = _map(eJson, 'exam');
          final prep = _optInt(em, 'prepPercent') ?? 0;
          exams.add(Exam(
            id: _int(em, 'id'),
            courseId: courseId,
            title: _str(em, 'title'),
            examType: _str(em, 'examType'),
            examDate: _int(em, 'examDate'),
            durationMinutes: _optInt(em, 'durationMinutes'),
            classroom: _str(em, 'classroom'),
            seatNumber: _optStr(em, 'seatNumber'),
            topics: _optStr(em, 'topics'),
            description: _optStr(em, 'description'),
            prepPercent: prep.clampInt(0, 100),
            reminderMinutes: _optInt(em, 'reminderMinutes'),
          ));
        }
      }
    }
    if (semesters.where((s) => !s.isArchived).length > 1) {
      throw const BackupFormatException('more than one active semester');
    }

    for (final evJson in _list(root, 'events', optional: true)) {
      final m = _map(evJson, 'event');
      final reminder = _optInt(m, 'reminderMinutes');
      events.add(CampusEvent(
        id: _int(m, 'id'),
        title: _str(m, 'title'),
        description: _optStr(m, 'description'),
        category: _str(m, 'category'),
        eventDate: _int(m, 'eventDate'),
        location: _str(m, 'location'),
        hasReminder: reminder != null,
        reminderMinutes: reminder,
        organizer: _optStr(m, 'organizer'),
        posterPath: _optStr(m, 'posterPath'),
      ));
    }

    for (final rJson in _list(root, 'reminders', optional: true)) {
      final m = _map(rJson, 'reminder');
      reminders.add(Reminder(
        id: _int(m, 'id'),
        targetType: _str(m, 'targetType'),
        targetId: _int(m, 'targetId'),
        fireAt: _int(m, 'fireAt'),
        notificationId: _int(m, 'notificationId'),
        isFired: _optBool(m, 'isFired') ?? false,
        createdAt: _optInt(m, 'createdAt') ?? 0,
      ));
    }

    ProfileRow? profile;
    final p = root['profile'];
    if (p != null) {
      final m = _map(p, 'profile');
      profile = ProfileRow(
        id: 1,
        name: _optStr(m, 'name') ?? '',
        major: _optStr(m, 'major') ?? '',
        faculty: _optStr(m, 'faculty') ?? '',
        studentId: _optStr(m, 'studentId'),
        photoPath: _optStr(m, 'photoPath'),
      );
    }

    _checkUnique('semester', semesters.map((e) => e.id));
    _checkUnique('course', courses.map((e) => e.id));
    _checkUnique('session', sessions.map((e) => e.id));
    _checkUnique('assignment', assignments.map((e) => e.id));
    _checkUnique('checklist item', checklist.map((e) => e.id));
    _checkUnique('project', projects.map((e) => e.id));
    _checkUnique('phase', phases.map((e) => e.id));
    _checkUnique('task', tasks.map((e) => e.id));
    _checkUnique('exam', exams.map((e) => e.id));
    _checkUnique('event', events.map((e) => e.id));
    _checkUnique('extension', extensions.map((e) => e.id));
    _checkUnique('reminder', reminders.map((e) => e.id));

    return BackupSnapshot(
      profile: profile,
      semesters: semesters,
      courses: courses,
      sessions: sessions,
      assignments: assignments,
      checklist: checklist,
      projects: projects,
      phases: phases,
      tasks: tasks,
      exams: exams,
      events: events,
      extensions: extensions,
      reminders: reminders,
    );
  }

  // --- validation helpers ----------------------------------------------------

  static void _checkUnique(String what, Iterable<int> ids) {
    final seen = <int>{};
    for (final id in ids) {
      if (!seen.add(id)) throw BackupFormatException('duplicate $what id $id');
    }
  }

  static Map<String, dynamic> _map(Object? v, String what) {
    if (v is Map) return v.map((k, value) => MapEntry(k.toString(), value));
    throw BackupFormatException('$what must be an object');
  }

  static List<Object?> _list(Map<String, dynamic> m, String key, {bool optional = false}) {
    final v = m[key];
    if (v == null && optional) return const [];
    if (v is List) return v.cast<Object?>();
    throw BackupFormatException('"$key" must be a list');
  }

  static int _int(Map<String, dynamic> m, String key) {
    final v = m[key];
    if (v is int) return v;
    if (v is num && v == v.roundToDouble()) return v.toInt();
    throw BackupFormatException('"$key" must be an integer');
  }

  static int? _optInt(Map<String, dynamic> m, String key) => m[key] == null ? null : _int(m, key);

  static double? _optDouble(Map<String, dynamic> m, String key) {
    final v = m[key];
    if (v == null) return null;
    if (v is num) return v.toDouble();
    throw BackupFormatException('"$key" must be a number');
  }

  static String _str(Map<String, dynamic> m, String key) {
    final v = m[key];
    if (v is String) return v;
    throw BackupFormatException('"$key" must be a string');
  }

  static String? _optStr(Map<String, dynamic> m, String key) => m[key] == null ? null : _str(m, key);

  static bool _bool(Map<String, dynamic> m, String key) {
    final v = m[key];
    if (v is bool) return v;
    if (v is num) return v != 0;
    throw BackupFormatException('"$key" must be a boolean');
  }

  static bool? _optBool(Map<String, dynamic> m, String key) => m[key] == null ? null : _bool(m, key);
}
