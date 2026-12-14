# CHANGES — deviations from the design, schema and assignment

Every change from the approved design (`CampusLife_inspect.figcraft`), the schema
(`DATABASE_SCHEMA.md`) or the assignment text, with the reason. Items marked **[fix]**
correct a real flaw; **[gap]** fill something the docs require but the design/schema lacks.

## A. App settings

1. **Application ID is `ir.sharif.mp.s403106421`, not `ir.sharif.mp.403106421`. [fix]**
   Android rejects a package segment that starts with a digit. Verified with a real build
   (Flutter 3.47.6, build-tools 36):
   ```
   AAPT: error: attribute 'package' in <manifest> tag is not a valid Android package name: 'ir.sharif.mp.403106421'
   ```
   The `s` prefix is the smallest change that builds. It is set once
   (`android/app/build.gradle.kts → campusLifeAppId`) so another prefix is a one-line edit.
2. **Display name** is exactly `403106421` (`android:label`), as required.

## B. Database schema (Drift, `lib/data/db/tables/tables.dart`)

All tables/columns of Schema §2 are kept with the same names. Additions:

3. **New table `deadline_extensions`** (`id, activity_type, activity_id, previous_deadline,
   new_deadline, reason, created_at`). [gap] Overview §9.2 requires the full extension
   history; the schema had one `extended_deadline` field. `assignments.extended_deadline`
   (and `extension_reason`) are kept as the denormalized "current" value.
4. **`project_phases` + `description`, `extended_deadline`.** [gap] Overview §3.4.2/§9.2:
   phases have descriptions and the extension rule applies to all activities.
5. **`exams` + `title`, `description`, `duration_minutes`.** [gap] Overview §3.4.3 and the
   handoff board list an exam title; the design cards show title + time.
6. **`events` + `description`, `poster_path`, `reminder_minutes`.** [gap] Overview §5.
   `has_reminder` is kept and always written as `reminder_minutes != null`.
7. **New table `reminders`** (`id, target_type, target_id, fire_at, notification_id,
   is_fired, created_at`). [gap] The ERD has REMINDER but §2 never defines it.
   It backs the Notifications center and the cancel/reschedule logic.
8. **New single-row table `profile`** (`name, major, faculty, student_id NULL,
   photo_path NULL`). [gap] Overview §7.
9. **Settings live in `shared_preferences`** (language, theme, notifications, default
   reminder, first day of week, PIN lock + biometric, onboarding done). Chosen over a table
   so that "reset all data" and JSON import never change the user's UI/lock configuration.
10. **`day_of_week` has one meaning: 1 = Saturday … 7 = Friday.** [fix] The schema mixed it
    with 1 = Monday. One canonical value avoids off-by-one bugs; the calendar's "first day
    of week" setting only changes the display order.
11. **Design-driven extra columns** [gap]:
    `timetable_sessions.topic` (cards show "مبحث: …"), `assignments.assigned_date`
    (Overview §3.4.1 "تاریخ تعریف"), `projects.is_group` (Project card "پروژه گروهی"
    badge), and per-item `reminder_minutes` on `assignments`, `project_phases`, `exams`
    (per-item and default lead time; `null` = no reminder; new items start with the
    default from settings).
12. **Indexes** on every FK and on deadline/date columns (+ `notification_id`).
    Foreign keys are enforced (`PRAGMA foreign_keys = ON`) with `ON DELETE CASCADE`.
    `deadline_extensions` and `reminders` point at several tables, so they have no FK;
    orphans are purged (and their notifications cancelled) after every delete.
13. **Status is never stored** — computed by pure functions (`lib/domain/status.dart`).
14. **Demo seed only on first creation** (`OpeningDetails.wasCreated`). After "Delete all
    data" the app stays empty on the next launch instead of re-seeding. Demo dates are
    relative to the first launch, so "today", "overdue" and "extended" items always exist.

## C. JSON backup format (Schema §3, extended)

15. Same header (`app`, `version`, `exportedAt`) and nesting
    (`semesters → courses → sessions/assignments`), extended to round-trip **every** table:
    - every object keeps its `id` (needed to restore relations and reminder targets);
    - `assignments[].checklist[]` items have `id`, `sortOrder`; `assignments[].extensions[]`;
    - `courses[].projects[] → phases[] → tasks[]` and `phases[].extensions[]`;
    - `courses[].exams[]`; top-level `events[]`, `reminders[]`, `profile`; `format: 1`.
    Import validates the file (app name, types, ranges, unique ids, ≤1 active semester),
    shows a summary and asks for confirmation before replacing everything in one
    transaction; reminders are then rescheduled.

## D. Screens that the design does not have (built from its components)

16. **Event form + Event details.** The design has no Event screen. Both are composed from
    Component/Input/TextField, ChipPill (filter chips), Card and Button/Primary, reachable
    from the Calendar (+ FAB, "add event" in an empty day), Dashboard quick-add, alerts and search.
17. **Create/edit forms** for course, session, assignment, project, phase, exam, semester
    and profile, using the same components (FormPage = TopAppBar + fields + Button/Primary).
18. **Assignment / Project / Exam detail screens.** Overview §4 "calendar items are links":
    tapping a calendar/search/notification item must open *that item*. The course-details
    tabs list them; the detail screens show the full checklist / phases → tasks / prep
    slider and the extension history.

## E. Design fixes and interpretation

19. **Radius snapped to the token scale. [fix]** Screens use 14 / 10 / 6 px, which are not in
    `RadiusScale` (4, 8, 12, 16, 20, 24, full). Cards use `lg 16` (the handoff board says
    "radius: 16px → ShapeBorder.circular(16)"), tags `sm 8`, buttons/tabs `md 12`, search
    bars `full`.
20. **Colours only from tokens. [fix]** A few one-off design colours (e.g. #FDE68A badge
    border, #F5F3FF exam card, #131B2E in Card/Course/Dark) are not tokens; they are derived
    from tokens (fg at 28–35 % alpha, token tint at 8–10 %) so dark mode stays consistent.
    The dark course card uses `surface` (#171E2A) as the tokens define.
21. **B Nazanin has no Medium weight** → "medium" text styles use Bold in Persian.
22. **Mock status bar** ("12:02 100% LTE") is not drawn; the real Android status bar is used,
    with icon brightness set per theme.
23. **Dashboard date. [fix]** SCR_01 says "دوشنبه ۱۹ آبان ۱۴۰۵", but 19 Aban 1405 is a
    Tuesday. All dates are computed from the real calendar.
24. **Course credits in the demo. [fix]** SCR_02 says "۵ درس • ۱۸ واحد" while each course card
    says "۳ واحد". The seed uses 6 courses × 3 credits = 18.
25. **Text overrides.** Many design text layers are *named* with the full sentence but render
    a shortened `characters` override. The full sentences are used, with ellipsis.
26. **Dashboard header**: a search button sits next to the bell (Global Search was otherwise
    only reachable from the Courses search bar). The bell shows a dot when a reminder fires
    within 24 h.
27. **Dashboard extras required by Overview §3.1**: a quick-add FAB (bottom sheet with
    assignment / exam / event / session / course / project), an "upcoming event" alert under
    the exam alert, and empty states (no semester / no courses / no class today / no
    deadlines). The GPA KPI shows the semester's GPA (entered in the semester form; a GPA
    calculator is out of scope).
28. **Courses filter chips**: the design's "شنبه/دوشنبه" chip is a hard-coded day pair; the
    chips are All / With project / Upcoming exam / Class today.
29. **Course details "Overview" tab** has no design; it shows course info, three stat tiles
    and the weekly sessions. Projects/Exams tabs use Component/Card/Project and
    Component/Card/Exam; Assignments uses SCR_03's AssignmentFullCard, with a
    complete/reopen action next to "Extend".
30. **Timetable**: day pills Saturday→Friday + day list as in SCR_04 (current-time line,
    "Live now" pill), plus a week-grid toggle (Overview §3.2 "weekly view Saturday→Friday").
    Overlaps show a warning on the card and a confirm dialog on save (warn, don't block).
31. **Calendar**: SCR_05 shows a single week row inside "MonthCard". The card has Month /
    Week segmented views, ‹ › navigation and a "today" link; markers are coloured per
    activity type (legend below); class sessions are part of the day agenda as in the design;
    a filter button (type + course) sits in the top bar.
32. **Profile**: besides the designed rows (theme, semesters, language, backup, PIN,
    fingerprint) it has notifications on/off, default reminder time, exact-alarm access and
    first day of week (Overview §7 lists them). The fingerprint switch needs the PIN lock first.
33. **Onboarding step 2** also asks for the student's name and the active semester title
    (03_Navigation_Architecture: "زبان، تم، نام دانشجو و نیم‌سال فعال").
34. **Notifications center** lists the `reminders` table (upcoming + sent). The design's
    "backup successful" row is not a scheduled reminder, so it is not shown.
35. **Global search** adds Exams and Events chips; phases appear as project results; the
    design's "class session" result is covered by course results.
36. **End Semester** archives the active semester (SCR_Sup_05 modal). "Define a new
    semester" while one is active shows the same modal first, then the form — so there is
    only ever one active semester.
37. **Lock screen**: the PIN is stored as a salted SHA-256 hash; the app re-locks after more
    than 45 s in the background (so image/file pickers and the share sheet don't trigger it).
38. **Text scaling** is clamped at 1.3× (the tested maximum); layouts use
    `Expanded`/`Flexible`/ellipsis so 360 dp widths don't overflow.

## F. Small product decisions

39. Completing an assignment shows a snackbar with **Undo**.
40. Deleting a course/semester data cascades; every delete asks for confirmation.
41. If exact alarms are not allowed, reminders are scheduled inexactly (may be a few
    minutes late) instead of failing.
42. Archived semesters are read-only everywhere (no FAB, no edit/delete, checklists disabled).

## G. Fixes after the first device build

43. **Drift 2.36.** With Drift 2.31 the generator silently dropped every `references(...)`,
    so the tables had no foreign keys and deleting a course left orphans. Drift 2.36 emits
    all 8 FKs; `test/database_test.dart` checks them and the cascade.
44. **Android Gradle Plugin 9 / Gradle 9.3 / Kotlin 2.4** (the current Flutter template).
    `build.gradle.kts` uses `kotlin { compilerOptions { … } }` instead of `kotlinOptions`.
45. **file_picker 13 and share_plus 13** (the old majors cannot build with AGP 9). Import
    reads the picked file through `XFile`; export uses `SharePlus.instance.share`.
46. **Dashboard crash.** `WorkItem.extendedDeadline` used `assignment?.x ?? phase!.x`, which
    threw for every assignment without an extension. It now branches on `isAssignment`.
47. **FAB hero tags.** The five tabs keep their screens alive, so their FABs use
    `heroTag: null` to avoid duplicate hero tags during navigation.
48. **Reminder history.** Re-syncing reminders (on every start-up) used to delete the
    sent ones too, so the notifications center lost its "sent" list. Past reminders are now
    marked fired and kept; only pending ones are replaced. The notification-id index is
    therefore not unique.
49. **FAB shape** follows the design (circular / pill, radius 24) instead of a 16 px square.

50. **Splash layout.** The splash column shrank to its widest child and sat at the start
    edge (left half in English); it now spans the full width so everything is centred.
51. **Course details tab.** Re-entering a course with another `?tab=` (e.g. from a
    notification while the course is open) now switches to that tab.
