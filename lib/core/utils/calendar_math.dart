import 'package:shamsi_date/shamsi_date.dart';

/// A month in the display calendar (Solar Hijri when [persian], else Gregorian).
class CalendarMonth {
  const CalendarMonth(this.year, this.month);

  final int year;
  final int month;

  @override
  bool operator ==(Object other) =>
      other is CalendarMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => 'CalendarMonth($year-$month)';
}

/// Month arithmetic for the display calendar.
///
/// All inputs/outputs are Gregorian [DateTime]s (local), so storage never
/// depends on the calendar the user sees.
class CalendarMath {
  const CalendarMath({required this.persian});

  final bool persian;

  CalendarMonth monthOf(DateTime d) {
    if (persian) {
      final j = Jalali.fromDateTime(d);
      return CalendarMonth(j.year, j.month);
    }
    return CalendarMonth(d.year, d.month);
  }

  /// Day number inside the display month.
  int dayOfMonth(DateTime d) => persian ? Jalali.fromDateTime(d).day : d.day;

  /// Year number in the display calendar.
  int yearOf(DateTime d) => persian ? Jalali.fromDateTime(d).year : d.year;

  /// Gregorian date of the first day of [m].
  DateTime firstDay(CalendarMonth m) {
    if (persian) {
      final g = Jalali(m.year, m.month, 1).toDateTime();
      return DateTime(g.year, g.month, g.day);
    }
    return DateTime(m.year, m.month, 1);
  }

  int lengthOf(CalendarMonth m) {
    if (persian) return Jalali(m.year, m.month, 1).monthLength;
    return DateTime(m.year, m.month + 1, 0).day;
  }

  CalendarMonth addMonths(CalendarMonth m, int delta) {
    final zeroBased = (m.year * 12 + (m.month - 1)) + delta;
    return CalendarMonth(zeroBased ~/ 12, (zeroBased % 12) + 1);
  }

  /// Converts a display-calendar date to a Gregorian [DateTime].
  DateTime toDate(int year, int month, int day) {
    if (persian) {
      final g = Jalali(year, month, day).toDateTime();
      return DateTime(g.year, g.month, g.day);
    }
    return DateTime(year, month, day);
  }
}
