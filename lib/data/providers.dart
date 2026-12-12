import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/date_utils.dart';
import '../services/lock_service.dart';
import '../services/notification_service.dart';
import '../services/reminder_sync.dart';
import 'backup/backup_service.dart';
import 'db/app_database.dart';
import 'repositories/activity_repository.dart';
import 'repositories/course_repository.dart';
import 'repositories/event_repository.dart';
import 'repositories/overview_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/semester_repository.dart';
import 'settings/app_settings.dart';

// =============================================================================
// Infrastructure
// =============================================================================

/// Overridden in `main()` with the loaded instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  final service = NotificationService();
  ref.onDispose(service.dispose);
  return service;
});

final lockServiceProvider = Provider<LockService>((ref) => LockService());

final reminderSyncProvider = Provider<ReminderSync>((ref) => ReminderSync(
      db: ref.watch(databaseProvider),
      notifications: ref.watch(notificationServiceProvider),
      settings: () => ref.read(settingsProvider),
    ));

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(ref.watch(databaseProvider)),
);

// =============================================================================
// Repositories (UI → providers → repositories → DAOs)
// =============================================================================

final semesterRepositoryProvider = Provider<SemesterRepository>(
  (ref) => SemesterRepository(ref.watch(databaseProvider), ref.watch(reminderSyncProvider)),
);

final courseRepositoryProvider = Provider<CourseRepository>(
  (ref) => CourseRepository(ref.watch(databaseProvider), ref.watch(reminderSyncProvider)),
);

final activityRepositoryProvider = Provider<ActivityRepository>(
  (ref) => ActivityRepository(ref.watch(databaseProvider), ref.watch(reminderSyncProvider)),
);

final eventRepositoryProvider = Provider<EventRepository>(
  (ref) => EventRepository(ref.watch(databaseProvider), ref.watch(reminderSyncProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(databaseProvider)),
);

final overviewRepositoryProvider = Provider<OverviewRepository>(
  (ref) => OverviewRepository(ref.watch(databaseProvider)),
);

// =============================================================================
// Settings
// =============================================================================

final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => SettingsStore(ref.watch(sharedPreferencesProvider)),
);

final settingsProvider = StateNotifierProvider<SettingsController, AppSettings>(
  (ref) => SettingsController(ref.watch(settingsStoreProvider)),
);

class SettingsController extends StateNotifier<AppSettings> {
  SettingsController(this._store) : super(_store.load());

  final SettingsStore _store;

  Future<void> _set(AppSettings next) async {
    state = next;
    await _store.save(next);
  }

  Future<void> setLanguage(String code) => _set(state.copyWith(languageCode: code));

  Future<void> setThemeMode(ThemeMode mode) => _set(state.copyWith(themeMode: mode));

  Future<void> setNotificationsEnabled(bool value) =>
      _set(state.copyWith(notificationsEnabled: value));

  Future<void> setDefaultReminderMinutes(int minutes) =>
      _set(state.copyWith(defaultReminderMinutes: minutes));

  Future<void> setFirstDayOfWeek(int canonicalDay) =>
      _set(state.copyWith(firstDayOfWeek: canonicalDay));

  Future<void> enableLock(String pinHash) =>
      _set(state.copyWith(lockEnabled: true, pinHash: pinHash));

  Future<void> disableLock() =>
      _set(state.copyWith(lockEnabled: false, biometricEnabled: false, clearPin: true));

  Future<void> setBiometricEnabled(bool value) =>
      _set(state.copyWith(biometricEnabled: value));

  Future<void> completeOnboarding() => _set(state.copyWith(onboardingDone: true));
}

// =============================================================================
// Clock (status/progress depend on "now"; refreshed every 30 s)
// =============================================================================

final clockProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream<DateTime>.periodic(const Duration(seconds: 30), (_) => DateTime.now());
});

final nowProvider = Provider<DateTime>(
  (ref) => ref.watch(clockProvider).valueOrNull ?? DateTime.now(),
);

/// Today's date (changes once per day, so day-based queries rebuild then).
final todayProvider = Provider<DateTime>((ref) => DateUtilsX.dateOnly(ref.watch(nowProvider)));

// =============================================================================
// Shared queries
// =============================================================================

final activeSemesterProvider = StreamProvider<Semester?>(
  (ref) => ref.watch(semesterRepositoryProvider).watchActive(),
);
