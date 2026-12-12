import 'package:drift/drift.dart';

import '../../core/constants.dart';
import '../../core/utils/date_utils.dart';
import 'app_database.dart';

/// Fills an empty database with demo data that mirrors the design mockups
/// (texts are reused from the SCR_* frames). Dates are relative to [seed]'s
/// `now` so the demo always shows "today", "overdue", "extended" … items.
class DemoSeeder {
  DemoSeeder(this.db);

  final AppDatabase db;

  Future<void> seed(DateTime now) async {
    final today = DateUtilsX.dateOnly(now);
    int at(int dayOffset, int hour, int minute) =>
        DateTime(today.year, today.month, today.day + dayOffset, hour, minute)
            .millisecondsSinceEpoch;
    final d0 = DateUtilsX.dayIndexOf(today);
    int dayPlus(int k) => ((d0 - 1 + k) % 7) + 1;
    final created = now.millisecondsSinceEpoch;
    const lead = AppDefaults.reminderMinutes;

    await db.transaction(() async {
      // --- profile ----------------------------------------------------------
      await db.into(db.profileTable).insertOnConflictUpdate(
            const ProfileTableCompanion(
              id: Value(1),
              name: Value('حسین احمدی'),
              major: Value('مهندسی کامپیوتر'),
              faculty: Value('دانشکده مهندسی کامپیوتر'),
              studentId: Value('99102345'),
            ),
          );

      // --- archived semesters ----------------------------------------------
      final past2 = await db.into(db.semesters).insert(SemestersCompanion.insert(
            title: 'نیم‌سال دوم ۱۴۰۴-۱۴۰۵',
            startDate: at(-290, 8, 0),
            endDate: at(-170, 8, 0),
            isArchived: const Value(true),
            gpa: const Value(18.20),
            totalCredits: const Value(20),
            createdAt: created,
          ));
      final past1 = await db.into(db.semesters).insert(SemestersCompanion.insert(
            title: 'نیم‌سال اول ۱۴۰۴-۱۴۰۵',
            startDate: at(-450, 8, 0),
            endDate: at(-310, 8, 0),
            isArchived: const Value(true),
            gpa: const Value(17.90),
            totalCredits: const Value(17),
            createdAt: created,
          ));
      const archivedCourses = <(String, String, String, int, String)>[
        ('ریاضیات گسسته', 'CE-181', 'دکتر نادری', 3, '#7C3AED'),
        ('مدارهای منطقی', 'CE-221', 'دکتر صادقی', 3, '#0D9488'),
        ('برنامه‌سازی پیشرفته', 'CE-244', 'دکتر رحیمی', 4, '#2563EB'),
        ('معماری کامپیوتر', 'CE-262', 'دکتر کاظمی', 3, '#D97706'),
        ('آمار و احتمال مهندسی', 'CE-181', 'دکتر نجفی', 3, '#0284C7'),
      ];
      for (var i = 0; i < archivedCourses.length; i++) {
        final c = archivedCourses[i];
        await db.into(db.courses).insert(CoursesCompanion.insert(
              semesterId: i < 3 ? past2 : past1,
              title: c.$1,
              code: c.$2,
              instructor: c.$3,
              credits: Value(c.$4),
              colorHex: c.$5,
              createdAt: created,
            ));
      }

      // --- active semester ---------------------------------------------------
      final sem = await db.into(db.semesters).insert(SemestersCompanion.insert(
            title: 'نیم‌سال اول ۱۴۰۵-۱۴۰۶',
            startDate: at(-75, 8, 0),
            endDate: at(45, 20, 0),
            gpa: const Value(18.45),
            createdAt: created,
          ));

      Future<int> course(String title, String code, String instructor, String color,
              String room) =>
          db.into(db.courses).insert(CoursesCompanion.insert(
                semesterId: sem,
                title: title,
                code: code,
                instructor: instructor,
                credits: const Value(3),
                colorHex: color,
                defaultRoom: Value(room),
                createdAt: created,
              ));

      final ds = await course('ساختمان داده‌ها و الگوریتم‌ها', 'CE-204',
          'دکتر علیرضا محمدی', '#2563EB', 'کلاس ۱۰۲ مهندسی');
      final os = await course(
          'سیستم‌های عامل', 'CE-302', 'دکتر حمید حسینی', '#0D9488', 'کلاس ۲۰۴ مهندسی');
      final dbc = await course(
          'پایگاه داده‌ها', 'CE-384', 'دکتر زهرا کریمی', '#7C3AED', 'کلاس ۳۰۱ مهندسی');
      final net = await course('شبکه‌های کامپیوتری', 'CE-443', 'مهندس رضا اکبری',
          '#D97706', 'سایت کامپیوتر ۲');
      final web = await course(
          'طراحی وب', 'CE-419', 'دکتر مریم صالحی', '#0284C7', 'کلاس ۱۰۵ مهندسی');
      final ai = await course(
          'هوش مصنوعی', 'CE-417', 'دکتر سارا رضایی', '#EA580C', 'تالار شهید رضایی');

      Future<void> session(int courseId, int day, String start, String end, String room,
              [String? topic]) =>
          db.into(db.timetableSessions).insert(TimetableSessionsCompanion.insert(
                courseId: courseId,
                dayOfWeek: day,
                startTime: start,
                endTime: end,
                classroom: room,
                topic: Value(topic),
              ));

      await session(ds, dayPlus(0), '08:00', '10:00', 'کلاس ۱۰۲ مهندسی',
          'پیاده‌سازی درخت متعادل AVL');
      await session(ds, dayPlus(2), '08:00', '10:00', 'کلاس ۱۰۲ مهندسی', 'درخت‌های قرمز-سیاه');
      await session(os, dayPlus(0), '13:30', '15:30', 'کلاس ۲۰۴ مهندسی', 'زمان‌بندی CPU');
      await session(os, dayPlus(2), '13:30', '15:30', 'کلاس ۲۰۴ مهندسی', 'بن‌بست');
      await session(dbc, dayPlus(1), '10:00', '12:00', 'کلاس ۳۰۱ مهندسی', 'نرمال‌سازی');
      await session(dbc, dayPlus(3), '10:00', '12:00', 'کلاس ۳۰۱ مهندسی');
      await session(net, dayPlus(1), '14:00', '16:00', 'سایت کامپیوتر ۲', 'لایه انتقال');
      await session(web, dayPlus(0), '16:00', '17:30', 'کلاس ۱۰۵ مهندسی', 'CSS Grid');
      await session(ai, dayPlus(3), '08:00', '10:00', 'تالار شهید رضایی', 'جستجوی آگاهانه');
      // A deliberate overlap so the timetable's conflict warning is visible.
      await session(ai, dayPlus(1), '11:00', '12:30', 'تالار شهید رضایی', 'حل تمرین');

      // --- assignments -------------------------------------------------------
      Future<int> assignment(int courseId, String title, int deadline,
          {String? description,
          int? extended,
          String? reason,
          bool completed = false,
          required List<(String, bool)> checklist}) async {
        final id = await db.into(db.assignments).insert(AssignmentsCompanion.insert(
              courseId: courseId,
              title: title,
              description: Value(description),
              assignedDate: Value(deadline - const Duration(days: 10).inMilliseconds),
              originalDeadline: deadline,
              extendedDeadline: Value(extended),
              extensionReason: Value(reason),
              isCompleted: Value(completed),
              reminderMinutes: const Value(lead),
              createdAt: created,
            ));
        for (var i = 0; i < checklist.length; i++) {
          await db.into(db.checklistItems).insert(ChecklistItemsCompanion.insert(
                assignmentId: id,
                title: checklist[i].$1,
                isDone: Value(checklist[i].$2),
                sortOrder: Value(i),
              ));
        }
        if (extended != null) {
          await db.into(db.deadlineExtensions).insert(DeadlineExtensionsCompanion.insert(
                activityType: 'assignment',
                activityId: id,
                previousDeadline: deadline,
                newDeadline: extended,
                reason: Value(reason),
                createdAt: deadline - const Duration(days: 2).inMilliseconds,
              ));
        }
        return id;
      }

      // Extended (matches SCR_03 / SCR_Sup_04)
      await assignment(ds, 'تمرین ۳: درخت‌های دودویی جستجو و AVL', at(-1, 23, 59),
          description: 'پیاده‌سازی عملیات درج، حذف و چرخش‌های درخت AVL به زبان C++',
          extended: at(3, 23, 59),
          reason: 'هماهنگی با استاد جهت تکمیل پیاده‌سازی چرخش‌ها',
          checklist: const [
            ('سوال ۱: درج و حذف گره در درخت BST', true),
            ('سوال ۲: پیمایش‌های پیش‌ترتیب و میان‌ترتیب', true),
            ('سوال ۳: پیاده‌سازی چرخش‌های چپ و راست AVL', false),
          ]);
      // Completed
      await assignment(ds, 'تمرین ۲: پشته و صف', at(-18, 23, 59),
          completed: true,
          checklist: const [
            ('سوال ۱: پیاده‌سازی پشته با آرایه', true),
            ('سوال ۲: صف حلقوی', true),
          ]);
      // Overdue
      await assignment(os, 'تمرین ۲: الگوریتم‌های زمان‌بندی CPU', at(-2, 23, 59),
          description: 'شبیه‌سازی FCFS، SJF و Round Robin',
          checklist: const [
            ('سوال ۱: نمودار گانت', true),
            ('سوال ۲: میانگین زمان انتظار', false),
            ('سوال ۳: مقایسه الگوریتم‌ها', false),
          ]);
      // Not started
      await assignment(os, 'تمرین ۳: همگام‌سازی و سمافور', at(6, 23, 59), checklist: const [
        ('سوال ۱: مسئله تولیدکننده-مصرف‌کننده', false),
        ('سوال ۲: فیلسوفان غذاخور', false),
      ]);
      // In progress (due tomorrow — matches SCR_07 "1 day left")
      await assignment(net, 'تمرین ۱: لایه کاربرد و HTTP', at(1, 23, 59), checklist: const [
        ('سوال ۱: تحلیل بسته‌ها با Wireshark', true),
        ('سوال ۲: سرور HTTP ساده', false),
      ]);
      // Due today (matches SCR_05 agenda "مهلت تمرین ۳ طراحی وب")
      await assignment(web, 'تمرین ۳ طراحی وب: صفحه واکنش‌گرا', at(0, 23, 59),
          checklist: const [
            ('بخش ۱: طرح‌بندی با Grid', true),
            ('بخش ۲: نسخه موبایل', false),
          ]);
      await assignment(ai, 'تمرین ۱: جستجوی A*', at(9, 23, 59), checklist: const [
        ('سوال ۱: تابع اکتشافی قابل قبول', false),
        ('سوال ۲: پیاده‌سازی A*', false),
      ]);

      // --- projects ----------------------------------------------------------
      Future<void> project(int courseId, String title, String description, bool group,
          List<(String, int, bool, List<(String, bool)>)> phases) async {
        final pid = await db.into(db.projects).insert(ProjectsCompanion.insert(
              courseId: courseId,
              title: title,
              description: Value(description),
              isGroup: Value(group),
              createdAt: created,
            ));
        for (var i = 0; i < phases.length; i++) {
          final ph = phases[i];
          final phaseId = await db.into(db.projectPhases).insert(ProjectPhasesCompanion.insert(
                projectId: pid,
                phaseNumber: i + 1,
                title: ph.$1,
                deadline: ph.$2,
                isCompleted: Value(ph.$3),
                reminderMinutes: const Value(lead),
              ));
          for (final t in ph.$4) {
            await db.into(db.projectTasks).insert(ProjectTasksCompanion.insert(
                  phaseId: phaseId,
                  title: t.$1,
                  isCompleted: Value(t.$2),
                ));
          }
        }
      }

      await project(os, 'طراحی و پیاده‌سازی سیستم فایل', 'یک سیستم فایل ساده مبتنی بر inode',
          true, [
        ('فاز ۱: معماری پایه', at(5, 23, 59), false, const [
          ('طراحی ساختار superblock', true),
          ('جدول inode', true),
          ('مدیریت بلوک‌های آزاد', false),
        ]),
        ('فاز ۲: پیاده‌سازی inode و دایرکتوری', at(20, 23, 59), false, const [
          ('ایجاد و حذف فایل', false),
          ('دایرکتوری‌های تودرتو', false),
        ]),
        ('فاز ۳: تست و مستندسازی', at(40, 23, 59), false, const [
          ('تست واحد', false),
          ('گزارش نهایی', false),
        ]),
      ]);
      await project(dbc, 'پروژه پایگاه داده کتابخانه', 'طراحی ER و پیاده‌سازی در PostgreSQL',
          true, [
        ('فاز ۱: نمودار ER', at(-10, 23, 59), true, const [
          ('شناسایی موجودیت‌ها', true),
          ('رسم نمودار', true),
        ]),
        ('فاز ۲: پیاده‌سازی جداول و پرس‌وجوها', at(12, 23, 59), false, const [
          ('ایجاد جداول', true),
          ('پرس‌وجوهای پیچیده', false),
        ]),
      ]);
      await project(ds, 'پروژه موتور جستجو', 'موتور جستجوی متنی با درخت‌های متوازن', false, [
        ('فاز ۱: طراحی ساختار درخت جستجو', at(8, 23, 59), false, const [
          ('انتخاب ساختار داده', true),
          ('پیاده‌سازی درج', false),
        ]),
        ('فاز ۲: رتبه‌بندی نتایج', at(30, 23, 59), false, const [
          ('الگوریتم TF-IDF', false),
        ]),
      ]);

      // --- exams -------------------------------------------------------------
      Future<void> exam(int courseId, String title, String type, int date, int duration,
              String room, String? seat, String? topics, int prep) =>
          db.into(db.exams).insert(ExamsCompanion.insert(
                courseId: courseId,
                title: title,
                examType: type,
                examDate: date,
                durationMinutes: Value(duration),
                classroom: room,
                seatNumber: Value(seat),
                topics: Value(topics),
                prepPercent: Value(prep),
                reminderMinutes: const Value(1440),
              ));

      await exam(os, 'میان‌ترم سیستم‌های عامل', 'midterm', at(5, 10, 0), 120,
          'تالار امتحانات شماره ۲', '۴۲', 'زمان‌بندی CPU، بن‌بست', 40);
      await exam(ds, 'کوییز درخت‌ها', 'quiz', at(2, 8, 0), 30, 'کلاس ۱۰۲ مهندسی', null,
          'درخت AVL، درخت BST', 70);
      await exam(net, 'میان‌ترم شبکه', 'midterm', at(15, 14, 0), 90, 'تالار امتحانات شماره ۱',
          '۱۷', 'لایه کاربرد، لایه انتقال', 10);
      await exam(dbc, 'پایان‌ترم پایگاه داده‌ها', 'final', at(42, 9, 0), 150,
          'تالار امتحانات مرکزی', null, 'کل مباحث', 0);

      // --- events ------------------------------------------------------------
      Future<void> event(String title, String category, int date, String location,
              String? organizer, String? description, int? reminder) =>
          db.into(db.events).insert(EventsCompanion.insert(
                title: title,
                category: category,
                eventDate: date,
                location: location,
                organizer: Value(organizer),
                description: Value(description),
                reminderMinutes: Value(reminder),
                hasReminder: Value(reminder != null),
              ));

      await event('جلسه با استاد راهنما', 'personal', at(1, 11, 0), 'اتاق ۴۱۲ دانشکده', null,
          'بررسی پیشرفت پروژه پژوهشی', 30);
      await event('سمینار رایانش کوانتومی', 'seminar', at(3, 16, 0),
          'آمفی‌تئاتر دانشکده کامپیوتر', 'انجمن علمی کامپیوتر',
          'معرفی الگوریتم‌های کوانتومی و سخت‌افزارهای جدید', 60);
      await event('کارگاه گیت و گیت‌هاب', 'workshop', at(7, 14, 0), 'سایت کامپیوتر ۱',
          'انجمن علمی کامپیوتر', null, 60);
      await event('مسابقه فوتسال دانشکده‌ها', 'sports', at(10, 17, 0), 'سالن ورزشی شماره ۱',
          'اداره تربیت بدنی', null, null);
    });
  }
}
