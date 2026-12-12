import 'num_utils.dart';

/// Calendar-agnostic date helpers. Storage is always epoch milliseconds.
///
/// Day-of-week uses the app's canonical encoding everywhere:
/// 1 = Saturday, 2 = Sunday, 3 = Monday, 4 = Tuesday, 5 = Wednesday,
/// 6 = Thursday, 7 = Friday.
abstract final class DateUtilsX {
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Canonical day index (1 = Saturday … 7 = Friday) of [d].
  static int dayIndexOf(DateTime d) => ((d.weekday + 1) % 7) + 1;

  /// First day of the week containing [d], for a week that starts on the
  /// canonical day [firstDayIndex] (1 = Saturday, 2 = Sunday, 3 = Monday).
  static DateTime startOfWeek(DateTime d, {int firstDayIndex = 1}) {
    final day = dateOnly(d);
    final offset = (dayIndexOf(day) - firstDayIndex + 7) % 7;
    return addDays(day, -offset);
  }

  /// Adds [days] calendar days (DST-safe: works on y/m/d, not on hours).
  static DateTime addDays(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days, d.hour, d.minute);

  /// Whole calendar days from [from] to [to] (negative when [to] is earlier).
  static int daysBetween(DateTime from, DateTime to) {
    final a = DateTime.utc(from.year, from.month, from.day);
    final b = DateTime.utc(to.year, to.month, to.day);
    return b.difference(a).inDays;
  }

  /// Parses "HH:mm" into minutes after midnight. Returns 0 on bad input.
  static int parseHm(String hm) {
    final parts = hm.split(':');
    if (parts.length != 2) return 0;
    final h = int.tryParse(parts[0].trim()) ?? 0;
    final m = int.tryParse(parts[1].trim()) ?? 0;
    return (h.clampInt(0, 23) * 60) + m.clampInt(0, 59);
  }

  /// Formats minutes after midnight as "HH:mm" (Latin digits, storage format).
  static String formatHm(int minutes) {
    final h = (minutes ~/ 60) % 24;
    final m = minutes % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  /// [day] at [minutes] after midnight.
  static DateTime atMinutes(DateTime day, int minutes) =>
      DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60);

  /// True when the half-open ranges [aStart, aEnd) and [bStart, bEnd) overlap.
  static bool rangesOverlap(int aStart, int aEnd, int bStart, int bEnd) =>
      aStart < bEnd && bStart < aEnd;

  static DateTime fromMs(int ms) => DateTime.fromMillisecondsSinceEpoch(ms);

  static int toMs(DateTime d) => d.millisecondsSinceEpoch;
}
