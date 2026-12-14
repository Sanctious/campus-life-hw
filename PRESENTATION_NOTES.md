# Presentation notes (≈10 minutes)

## 1. Goal & approach (1 min)
- Turn the approved CampusLife design into a complete, installable Android app — not demo
  screens. Analysed the Figcraft file with a small Python script (screen outlines, tokens,
  prototype links) and built the app feature by feature.
- Stack: Flutter · Riverpod (plain providers) · go_router · Drift/SQLite · shamsi_date ·
  flutter_local_notifications · local_auth.

## 2. Code structure (2 min) — show the diagram + folder map below

```
UI (features/*) ──watch/read──▶ Riverpod providers ──▶ Repositories ──▶ Drift DAOs ──▶ SQLite
                                         │                   │
                                         │                   └─▶ ReminderSync ─▶ NotificationService
                                         └─▶ SettingsController ─▶ shared_preferences
```

**Folder map**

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

- **Layers**: UI → providers → repositories → DAOs → SQLite. No DB calls in widgets.
- **Reactive repositories**: one `watchDatabase()` helper re-runs a loader after every write,
  so every screen updates live (toggle a checklist item → dashboard, calendar and course card
  update).
- **Pure domain rules** (`domain/status.dart`) with unit tests: status, progress, reminder time.
- **Design tokens generated from the design file** (`tool/gen_tokens.py` → `app_tokens.dart`)
  → Light/Dark themes; widgets never use raw hex colours.
- **Shared components** mirror the design's component library: AppCard, StatusChip,
  PrimaryButton, AppTextField, SearchBar, TopAppBar, BottomNav, SegmentedTabs, EmptyState.
- **i18n**: 442 strings in ARB files (FA/EN), RTL/LTR via `Directionality` +
  `EdgeInsetsDirectional`, Jalali/Gregorian + Persian/Latin digits in one formatter.

## 3. Features per screen (3 min) — follow the demo script below

## 4. Bonus items done (1 min)
- Tier 1: real Drift DB + demo seed + reset; local notifications with per-item & default lead
  time, reschedule on change, cancel on complete/delete; Solar Hijri everywhere; FA/EN at
  runtime; Light/Dark/System; computed statuses; deadline extension with history; semester
  archive / new term / read-only archive.
- Tier 2: global search, notifications center, data management (JSON export/import/reset),
  splash, onboarding, PIN/fingerprint lock, calendar filters.
- Extras that keep the design identity: timetable conflict warning, event posters, undo on
  complete, week grid, quick-add sheet, text-scale-safe layouts.

## 5. Design / schema fixes (2 min) — from `CHANGES.md`
- Package name `ir.sharif.mp.403106421` is invalid on Android (AAPT error) → `s403106421`.
- Schema gaps: extension history table, reminders table, profile table, exam title, event
  description/poster, phase description/extension, one `day_of_week` encoding.
- Design inconsistencies: off-scale radii snapped to tokens, wrong weekday in the mock date,
  credit totals that don't add up, missing Event screen built from existing components.

## Demo script (on the device)
1. Cold start → splash → onboarding: switch to **English** and **Dark** live, back to
   Persian/Light, enter a name, finish.
2. **Dashboard**: greeting + Jalali date, KPIs, today's classes (live pill), deadlines
   (one *extended*, one *overdue*), exam alert → open exam, move the prep slider.
3. **Courses** → "ساختمان داده‌ها": Assignments tab → tick question 3 → progress 3/3 →
   "تکمیل شد" → Undo. Tap "تمدید مهلت" → pick a date + reason → history appears in details.
4. Projects tab → file-system project → phase 1 tasks → mark phase done → progress updates.
5. **Timetable**: switch days, current-time line; add a session overlapping AI → conflict
   dialog → save anyway → warning on both cards; week-grid view.
6. **Calendar**: month ↔ week, tap a day with markers, filter "Exam" only, tap an item →
   detail screen; + → create an event with a poster and a 15-minute reminder.
7. **Notifications** (bell): upcoming reminders. To show one firing live, create an
   assignment due in ~65 minutes with "60 minutes before" → it arrives ~5 minutes later.
8. **Profile**: theme segmented control, language (FA ↔ EN, dates/digits change), enable
   PIN → background the app → lock screen → unlock.
9. **Semester management**: End & archive → modal → new empty term; open the archived term
   (read-only course details).
10. **Data management**: export JSON (share sheet) → reset to demo → import the file →
    confirm → data back.
