import 'dart:convert';

import 'package:campuslife/data/backup/backup_codec.dart';
import 'package:campuslife/data/db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pure JSON mapping tests: no database is opened (the Drift data classes
/// are plain Dart objects).
BackupSnapshot _sample() => const BackupSnapshot(
      profile: ProfileRow(
        id: 1,
        name: 'حسین احمدی',
        major: 'مهندسی کامپیوتر',
        faculty: 'دانشکده مهندسی کامپیوتر',
        studentId: '99102345',
        photoPath: null,
      ),
      semesters: [
        Semester(
          id: 1,
          title: 'نیم‌سال اول ۱۴۰۵-۱۴۰۶',
          startDate: 1788739200000,
          endDate: 1798761600000,
          isArchived: false,
          gpa: 18.45,
          totalCredits: 0,
          createdAt: 1,
        ),
      ],
      courses: [
        Course(
          id: 10,
          semesterId: 1,
          title: 'ساختمان داده‌ها و الگوریتم‌ها',
          code: 'CE-204',
          instructor: 'دکتر علیرضا محمدی',
          credits: 3,
          colorHex: '#2563EB',
          defaultRoom: 'کلاس ۱۰۲ مهندسی',
          createdAt: 2,
        ),
      ],
      sessions: [
        TimetableSession(
          id: 100,
          courseId: 10,
          dayOfWeek: 1,
          startTime: '08:00',
          endTime: '10:00',
          classroom: '۱۰۲ مهندسی',
          repeatWeekly: true,
          topic: 'AVL',
        ),
      ],
      assignments: [
        Assignment(
          id: 20,
          courseId: 10,
          title: 'تمرین ۳: درخت‌های AVL',
          description: null,
          assignedDate: null,
          originalDeadline: 1794268799000,
          extendedDeadline: 1794527999000,
          extensionReason: 'هماهنگی با استاد',
          isCompleted: false,
          reminderMinutes: 60,
          createdAt: 3,
        ),
      ],
      checklist: [
        ChecklistItem(id: 200, assignmentId: 20, title: 'سوال ۱', isDone: true, sortOrder: 0),
        ChecklistItem(id: 201, assignmentId: 20, title: 'سوال ۲', isDone: false, sortOrder: 1),
      ],
      projects: [
        Project(id: 30, courseId: 10, title: 'موتور جستجو', description: null, isGroup: true, createdAt: 4),
      ],
      phases: [
        ProjectPhase(
          id: 300,
          projectId: 30,
          phaseNumber: 1,
          title: 'فاز ۱',
          description: 'طراحی',
          deadline: 1794268799000,
          extendedDeadline: null,
          isCompleted: false,
          reminderMinutes: null,
        ),
      ],
      tasks: [
        ProjectTask(id: 3000, phaseId: 300, title: 'درج', isCompleted: true),
      ],
      exams: [
        Exam(
          id: 40,
          courseId: 10,
          title: 'کوییز درخت‌ها',
          examType: 'quiz',
          examDate: 1794300000000,
          durationMinutes: 30,
          classroom: 'کلاس ۱۰۲',
          seatNumber: '۴۲',
          topics: 'AVL, BST',
          description: null,
          prepPercent: 70,
          reminderMinutes: 1440,
        ),
      ],
      events: [
        CampusEvent(
          id: 50,
          title: 'سمینار رایانش کوانتومی',
          description: null,
          category: 'seminar',
          eventDate: 1794400000000,
          location: 'آمفی‌تئاتر',
          hasReminder: true,
          reminderMinutes: 60,
          organizer: 'انجمن علمی',
          posterPath: null,
        ),
      ],
      extensions: [
        DeadlineExtension(
          id: 60,
          activityType: 'assignment',
          activityId: 20,
          previousDeadline: 1794268799000,
          newDeadline: 1794527999000,
          reason: 'هماهنگی با استاد',
          createdAt: 5,
        ),
      ],
      reminders: [
        Reminder(
          id: 70,
          targetType: 'assignment',
          targetId: 20,
          fireAt: 1794524399000,
          notificationId: 10000020,
          isFired: false,
          createdAt: 6,
        ),
      ],
    );

void main() {
  group('BackupCodec', () {
    test('round-trips every table through JSON', () {
      final original = _sample();
      final json = jsonDecode(jsonEncode(
        BackupCodec.encode(original, exportedAt: DateTime.utc(2026, 11, 9, 12, 2, 28)),
      ));
      final restored = BackupCodec.decode(json);

      expect(restored.profile, original.profile);
      expect(restored.semesters, original.semesters);
      expect(restored.courses, original.courses);
      expect(restored.sessions, original.sessions);
      expect(restored.assignments, original.assignments);
      expect(restored.checklist, original.checklist);
      expect(restored.projects, original.projects);
      expect(restored.phases, original.phases);
      expect(restored.tasks, original.tasks);
      expect(restored.exams, original.exams);
      expect(restored.events, original.events);
      expect(restored.extensions, original.extensions);
      expect(restored.reminders, original.reminders);
      expect(restored.recordCount, original.recordCount);
    });

    test('uses the Schema §3 nesting and header', () {
      final json = BackupCodec.encode(_sample(), exportedAt: DateTime.utc(2026));
      expect(json['app'], 'CampusLife');
      expect(json['version'], '1.0.0');
      expect(json['exportedAt'], '2026-01-01T00:00:00.000Z');
      final semester = (json['semesters'] as List).first as Map<String, dynamic>;
      final course = (semester['courses'] as List).first as Map<String, dynamic>;
      expect(course['code'], 'CE-204');
      expect((course['sessions'] as List).length, 1);
      final assignment = (course['assignments'] as List).first as Map<String, dynamic>;
      expect((assignment['checklist'] as List).length, 2);
      expect((assignment['extensions'] as List).length, 1);
    });

    test('rejects a file that is not a CampusLife backup', () {
      expect(() => BackupCodec.decode({'app': 'Other'}), throwsA(isA<BackupFormatException>()));
      expect(() => BackupCodec.decode([1, 2, 3]), throwsA(isA<BackupFormatException>()));
    });

    test('rejects wrong field types', () {
      final json = BackupCodec.encode(_sample(), exportedAt: DateTime.utc(2026));
      ((json['semesters'] as List).first as Map<String, dynamic>)['startDate'] = 'yesterday';
      expect(() => BackupCodec.decode(json), throwsA(isA<BackupFormatException>()));
    });

    test('rejects more than one active semester', () {
      final json = BackupCodec.encode(_sample(), exportedAt: DateTime.utc(2026));
      final semesters = json['semesters'] as List;
      semesters.add({...semesters.first as Map<String, dynamic>, 'id': 2, 'courses': []});
      expect(() => BackupCodec.decode(json), throwsA(isA<BackupFormatException>()));
    });

    test('rejects duplicate ids', () {
      final json = BackupCodec.encode(_sample(), exportedAt: DateTime.utc(2026));
      (json['events'] as List).add((json['events'] as List).first);
      expect(() => BackupCodec.decode(json), throwsA(isA<BackupFormatException>()));
    });
  });
}
