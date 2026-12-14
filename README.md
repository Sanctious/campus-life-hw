# CampusLife (کمپس‌لایف) — Sharif MP 14051, HW2

An offline academic-life planner for students, built in Flutter (Android) from the
approved Figcraft design: courses, weekly timetable, assignments with checklists,
multi-phase projects, exams & quizzes, events, a Solar Hijri calendar and local reminders.
Persian (RTL, default) and English (LTR), light/dark themes, all data in a local SQLite DB.

- Package: `ir.sharif.mp.s403106421` · App name: `403106421`
- Build steps, CI/release and package list: **[BUILD.md](BUILD.md)**
- Every deviation from the design/schema: **[CHANGES.md](CHANGES.md)**
- Demo outline: **[PRESENTATION_NOTES.md](PRESENTATION_NOTES.md)**

## Architecture

Feature-first and layered. Widgets never touch the database:

```
UI (features/*) ──watch/read──▶ Riverpod providers ──▶ Repositories ──▶ Drift DAOs ──▶ SQLite
                                         │                   │
                                         │                   └─▶ ReminderSync ─▶ NotificationService
                                         └─▶ SettingsController ─▶ shared_preferences
```

- **Reactive reads**: repositories expose `Stream`s built with `watchDatabase()`, which
  re-runs a loader after every committed write (`db.tableUpdates()`); providers are plain
  `StreamProvider`s (no Riverpod codegen).
- **Domain logic is pure** (`lib/domain/status.dart`): status (Not started / In progress /
  Completed / Overdue / Extended), progress, project aggregate progress and reminder fire
  times take `now` as a parameter and are unit-tested.
- **Design tokens are generated** from the Figcraft file: `tool/gen_tokens.py` →
  `lib/core/theme/app_tokens.dart` (34 colour tokens × Light/Dark, spacing, radius).
  Widgets read colours only through `context.tokens` / `context.statusColors`.
- **Localization**: every string is in `lib/core/l10n/app_{en,fa}.arb` (gen-l10n);
  dates go through `AppDateFormatter` (Solar Hijri + Persian digits in FA, Gregorian in EN).
- **Navigation**: `go_router` with a `StatefulShellRoute` (5 tabs keep their own stacks)
  and redirects for splash → onboarding → lock.
- **Only codegen step**: Drift (`*.g.dart`).

## Folder map

```
lib/
  main.dart, app.dart              ProviderScope, MaterialApp.router, theme/locale, lifecycle
  core/
    theme/      app_tokens (generated), app_theme (M3 L/D), status_colors, typography
    router/     routes (all paths), app_router (redirects + shell), shell_scaffold
    l10n/       app_en.arb, app_fa.arb, l10n_ext (context.l10n / context.fmt), labels
    utils/      calendar_math (Jalali/Gregorian months), date_formatter, date_utils, digits
    widgets/    AppCard, Pill/StatusChip, PrimaryButton, AppTextField, AppSearchBar,
                AppTopBar, AppBottomNav, SegmentedTabs, ChipPill, EmptyState, dialogs,
                MonthGrid/WeekStrip, Jalali date picker, form fields
  data/
    db/         app_database (+ indexes, migration), tables/, daos/, seed (demo data)
    repositories/ semester, course, activity, event, profile, overview (dashboard/calendar/search)
    backup/     backup_codec (pure JSON ⇄ snapshot), backup_service (export/import/reset)
    settings/   AppSettings + SettingsStore (shared_preferences)
    providers.dart  infrastructure + repository + settings + clock providers
  domain/       status.dart (pure rules), models.dart (read models), enums.dart
  services/     notification_service, reminder_sync, lock_service, image_store
  features/     dashboard, timetable, courses, course_details, activities, calendar, events,
                profile, notifications, semesters, data_management, search, onboarding,
                splash, lock
test/           status_test, jalali_test, backup_codec_test, database_test (in-memory SQLite)
tool/           gen_tokens.py
```

## Features per screen

| Screen | Design frame | What works |
|---|---|---|
| Splash | SCR_Sup_00 | Opens DB (seeds demo data on first launch), inits notifications, reschedules reminders |
| Onboarding | SCR_Sup_01/02 | Language + theme (applied live), name, semester title; skippable; shown once |
| Lock | SCR_Sup_06 | 4-digit PIN (hashed), fingerprint (`local_auth`), re-lock after 45 s in background |
| Dashboard | SCR_01 / SCR_11 (LTR) | Greeting + Jalali date + semester, KPIs, today's classes (live pill), nearest deadlines (assignments + phases), nearest exam & event alerts, quick-add sheet, empty states, bell → notifications |
| Timetable | SCR_04 | Sat→Fri day pills, sessions of the day, current-time line, overlap warnings, week grid, add/edit/delete sessions |
| Courses | SCR_02 | Active semester's courses (credits, instructor, meeting times, activity summary), filters, search shortcut, add/edit/delete |
| Course details | SCR_03 | Tabs Overview / Assignments (checklist, progress, complete/reopen, status, extend) / Projects (phases → tasks) / Exams (type, date, room, seat, topics, prep %) |
| Extend deadline | SCR_Sup_04 | Keeps original, sets new deadline + reason, logs history, reschedules reminder |
| Assignment / Project / Exam details | (components) | Full checklist editing, phases with tasks/status/extension, prep slider, history |
| Calendar | SCR_05 | Month + week views (Jalali in FA), today/selected highlight, coloured markers per type, day agenda incl. classes, type/course filters, item → its detail screen |
| Events | (components) | Create/edit/delete personal & university events: title, description, date/time, location, category, organizer, poster, reminder |
| Profile & settings | SCR_06 | Student card + photo; theme, language, notifications, default reminder, exact alarms, first day of week, PIN, fingerprint; links to semesters & data |
| Notifications | SCR_07 | Upcoming and sent reminders, tap → item |
| Semester management | SCR_08 + SCR_Sup_05 | Active term card, End & archive (confirm modal), new term, archived terms read-only |
| Data management | SCR_09 | Privacy banner, storage stats, JSON export (share sheet), validated JSON import with confirm, reset to demo, delete all |
| Global search | SCR_10 | Courses, assignments, projects/phases, exams, events with per-type counts |

## Running

See [BUILD.md](BUILD.md). In short: `flutter pub get` → `dart run build_runner build` →
`flutter test` → `flutter build apk --release`.

Every `v*` tag is built by GitHub Actions (`.github/workflows/release.yml`), which attaches
the APK to the matching GitHub release.
