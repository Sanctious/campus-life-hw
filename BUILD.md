# BUILD — CampusLife (Flutter, Android)

## 1. Prerequisites

- Flutter stable **3.47.6** (Dart 3.13)
- Android SDK (compile/target SDK 36), JDK 17+
- An Android 6.0+ (API 23) device or emulator

## 2. Build locally

```bash
flutter pub get                    # also runs gen-l10n → lib/core/l10n/generated/
dart run build_runner build        # Drift code → lib/**/*.g.dart (the only codegen step)
flutter analyze
flutter test
flutter build apk --release        # signed with the debug key, installs directly
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. Check it with:

```bash
aapt2 dump badging build/app/outputs/flutter-apk/app-release.apk | head -1
# package: name='ir.sharif.mp.s403106421' …   application-label:'403106421'
```

Generated files (`*.g.dart`, `lib/core/l10n/generated/`, `android/gradlew*`,
`android/local.properties`) are not committed; the commands above recreate them.

Launcher icons and the native splash are committed. To regenerate them after changing
the logo: `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`.

## 3. CI and releases (GitHub Actions)

| Workflow | Trigger | Steps |
|---|---|---|
| `.github/workflows/ci.yml` | push to `main`, pull requests | pub get → build_runner → analyze → test |
| `.github/workflows/release.yml` | tag `v*` (or manual run) | same checks → `flutter build apk --release` → GitHub release with `403106421-<tag>.apk` |

To publish a release:

```bash
git tag -a v1.2.0 -m "CampusLife v1.2.0"
git push origin v1.2.0
```

## 4. Packages

| Package | Version | Why |
|---|---|---|
| flutter_localizations, intl | SDK | fa/en Material localizations, number/date formatting |
| flutter_riverpod | ^2.6.1 | State management with plain providers (no codegen) |
| go_router | ^14.8.1 | Navigation; `StatefulShellRoute` for the 5-tab bottom nav, redirects for splash/onboarding/lock |
| drift, drift_flutter | ^2.36.0 / ^0.3.1 | Typed SQLite with reactive queries and foreign keys |
| path_provider, path | ^2.1.4 | Documents/temp dirs for backups, posters and the profile photo |
| shamsi_date | ^1.1.1 | Solar Hijri ⇄ Gregorian conversion |
| shared_preferences | ^2.3.2 | Settings (language, theme, reminders, lock …) |
| flutter_local_notifications, timezone | ^18.0.1 | Local reminders (exact with inexact fallback, boot receiver) |
| share_plus | ^13.3.1 | Share sheet for the JSON export |
| file_picker | ^13.6.3 | Pick a JSON backup to import |
| image_picker | ^1.1.2 | Event poster and profile photo |
| local_auth | ^2.3.0 | Fingerprint unlock on the lock screen |
| crypto | ^3.0.5 | Salted SHA-256 of the PIN (the PIN itself is never stored) |
| **dev:** drift_dev, build_runner | ^2.36.0 / ^2.17.1 | Drift code generation |
| **dev:** flutter_lints | ^5.0.0 | Analyzer rules |
| **dev:** flutter_launcher_icons, flutter_native_splash | ^0.14.1 / ^2.4.1 | Launcher icon and Android 12+ splash |

## 5. Application ID and display name

- `android/app/build.gradle.kts` → `val campusLifeAppId = "ir.sharif.mp.s403106421"`
  (namespace + applicationId). Android rejects a package segment that starts with a digit,
  so `ir.sharif.mp.403106421` cannot build — see CHANGES.md #1. If the ID changes, move
  `MainActivity.kt` to the matching folder and update its `package` line.
- `android/app/src/main/AndroidManifest.xml` → `android:label="403106421"`.

## 6. Android notes

- `MainActivity` extends `FlutterFragmentActivity` (required by `local_auth`).
- Core-library desugaring is enabled for `flutter_local_notifications`; R8 keep rules for
  it are in `android/app/proguard-rules.pro`.
- On Android 14+ exact alarms are off by default. The app falls back to inexact reminders;
  Profile → "Exact reminder times" opens the system screen to allow them.

## 7. Manual test checklist

- First launch → splash → onboarding (FA/EN + theme switch live) → dashboard with demo data.
- FA ↔ EN (Profile → Language): RTL/LTR mirror, Jalali ↔ Gregorian, Persian ↔ Latin digits.
- Light / Dark / System (Profile → Appearance).
- Course details: toggle checklist items, complete/reopen, extend a deadline (history appears).
- Timetable: add an overlapping session → conflict dialog; "Live now" pill during a class.
- Calendar: month/week, filter by type/course, tap an item → its detail screen.
- Notifications: create an assignment due in ~1 h 5 min with "60 minutes before" →
  notification in ~5 min; complete it → cancelled.
- Data: export → share → reset to demo → import the file → data restored.
- Lock: enable PIN, background the app > 45 s → lock screen; fingerprint if enrolled.
- Semesters: end & archive → new empty semester; archived one browsable read-only.
