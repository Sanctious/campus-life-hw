/// App-wide constants that are not design tokens.
abstract final class AppDefaults {
  /// Default reminder lead time (minutes) before a deadline/exam/event.
  static const int reminderMinutes = 60;

  /// Lead-time choices offered in settings and item forms (minutes).
  static const List<int> reminderChoices = [0, 15, 30, 60, 180, 720, 1440, 2880, 10080];

  /// Lock again if the app stayed in background longer than this.
  static const Duration relockAfter = Duration(seconds: 45);

  /// Minimum time the in-app splash stays visible.
  static const Duration splashMinimum = Duration(milliseconds: 1100);

  static const int pinLength = 4;

  static const String backupAppName = 'CampusLife';
  static const String backupVersion = '1.0.0';
  static const int backupFormat = 1;
}

/// Accent colours a course can use (`courses.color_hex`). Taken from the
/// course colours used in the design screens + the brand palette.
abstract final class CoursePalette {
  static const List<String> hexes = [
    '#2563EB', // primary blue (Data Structures)
    '#0D9488', // secondary teal (Operating Systems)
    '#7C3AED', // tertiary violet (Databases)
    '#D97706', // warning amber (Networks)
    '#0284C7', // sky (navigation board)
    '#EA580C', // orange (navigation board)
    '#DC2626', // red
    '#16A34A', // green
  ];
}

/// Canonical day-of-week values (1 = Saturday … 7 = Friday).
abstract final class Weekday {
  static const int saturday = 1;
  static const int sunday = 2;
  static const int monday = 3;
  static const int tuesday = 4;
  static const int wednesday = 5;
  static const int thursday = 6;
  static const int friday = 7;
  static const List<int> all = [1, 2, 3, 4, 5, 6, 7];
}
