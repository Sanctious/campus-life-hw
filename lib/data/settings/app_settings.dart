import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants.dart';

/// User settings. Stored in `shared_preferences`, not in the
/// database, so that "reset all data" and JSON import never change the
/// app's language/theme/lock configuration.
@immutable
class AppSettings {
  const AppSettings({
    this.languageCode = 'fa',
    this.themeMode = ThemeMode.system,
    this.notificationsEnabled = true,
    this.defaultReminderMinutes = AppDefaults.reminderMinutes,
    this.firstDayOfWeek = Weekday.saturday,
    this.lockEnabled = false,
    this.biometricEnabled = false,
    this.pinHash,
    this.onboardingDone = false,
  });

  /// 'fa' (default, RTL) or 'en' (LTR).
  final String languageCode;
  final ThemeMode themeMode;
  final bool notificationsEnabled;
  final int defaultReminderMinutes;

  /// Canonical day index: 1 = Saturday, 2 = Sunday, 3 = Monday.
  final int firstDayOfWeek;
  final bool lockEnabled;
  final bool biometricEnabled;

  /// SHA-256 of the PIN (never the PIN itself).
  final String? pinHash;
  final bool onboardingDone;

  bool get isPersian => languageCode == 'fa';
  Locale get locale => Locale(languageCode);

  AppSettings copyWith({
    String? languageCode,
    ThemeMode? themeMode,
    bool? notificationsEnabled,
    int? defaultReminderMinutes,
    int? firstDayOfWeek,
    bool? lockEnabled,
    bool? biometricEnabled,
    String? pinHash,
    bool clearPin = false,
    bool? onboardingDone,
  }) {
    return AppSettings(
      languageCode: languageCode ?? this.languageCode,
      themeMode: themeMode ?? this.themeMode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      defaultReminderMinutes: defaultReminderMinutes ?? this.defaultReminderMinutes,
      firstDayOfWeek: firstDayOfWeek ?? this.firstDayOfWeek,
      lockEnabled: lockEnabled ?? this.lockEnabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      pinHash: clearPin ? null : (pinHash ?? this.pinHash),
      onboardingDone: onboardingDone ?? this.onboardingDone,
    );
  }
}

/// Reads/writes [AppSettings] in shared_preferences.
class SettingsStore {
  SettingsStore(this._prefs);

  final SharedPreferences _prefs;

  static const _kLanguage = 'settings.language';
  static const _kTheme = 'settings.themeMode';
  static const _kNotifications = 'settings.notifications';
  static const _kReminder = 'settings.defaultReminderMinutes';
  static const _kFirstDay = 'settings.firstDayOfWeek';
  static const _kLock = 'settings.lockEnabled';
  static const _kBiometric = 'settings.biometricEnabled';
  static const _kPin = 'settings.pinHash';
  static const _kOnboarding = 'settings.onboardingDone';

  AppSettings load() {
    const d = AppSettings();
    final themeName = _prefs.getString(_kTheme);
    return AppSettings(
      languageCode: _prefs.getString(_kLanguage) ?? d.languageCode,
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == themeName,
        orElse: () => d.themeMode,
      ),
      notificationsEnabled: _prefs.getBool(_kNotifications) ?? d.notificationsEnabled,
      defaultReminderMinutes: _prefs.getInt(_kReminder) ?? d.defaultReminderMinutes,
      firstDayOfWeek: _prefs.getInt(_kFirstDay) ?? d.firstDayOfWeek,
      lockEnabled: _prefs.getBool(_kLock) ?? d.lockEnabled,
      biometricEnabled: _prefs.getBool(_kBiometric) ?? d.biometricEnabled,
      pinHash: _prefs.getString(_kPin),
      onboardingDone: _prefs.getBool(_kOnboarding) ?? d.onboardingDone,
    );
  }

  Future<void> save(AppSettings s) async {
    await _prefs.setString(_kLanguage, s.languageCode);
    await _prefs.setString(_kTheme, s.themeMode.name);
    await _prefs.setBool(_kNotifications, s.notificationsEnabled);
    await _prefs.setInt(_kReminder, s.defaultReminderMinutes);
    await _prefs.setInt(_kFirstDay, s.firstDayOfWeek);
    await _prefs.setBool(_kLock, s.lockEnabled);
    await _prefs.setBool(_kBiometric, s.biometricEnabled);
    if (s.pinHash == null) {
      await _prefs.remove(_kPin);
    } else {
      await _prefs.setString(_kPin, s.pinHash!);
    }
    await _prefs.setBool(_kOnboarding, s.onboardingDone);
  }
}
