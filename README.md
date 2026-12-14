# CampusLife

A simple offline app for students to organize their semester: courses, weekly
timetable, assignments, projects, exams and events — all stored on the phone.

Built with Flutter for Android (Sharif Mobile Programming, HW2).

- Package: `ir.sharif.mp.s403106421`
- App name: `403106421`

## What it does

- **Home** — today's classes, upcoming deadlines and exams
- **Timetable** — weekly class schedule (Saturday to Friday)
- **Courses** — courses with their assignments, projects and exams
- **Calendar** — Solar Hijri month/week calendar of all activities
- **Events** — personal and university events
- **Profile** — student info and settings

Also: Persian and English, light and dark theme, local reminders, backup to JSON.

## Download

Get the APK from the [Releases](../../releases) page.

## Build

```bash
flutter pub get
dart run build_runner build
flutter build apk --release
```

More details: [BUILD.md](BUILD.md) · Changes from the design: [CHANGES.md](CHANGES.md)
