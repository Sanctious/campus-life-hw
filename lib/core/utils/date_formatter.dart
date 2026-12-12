import 'package:shamsi_date/shamsi_date.dart';

import 'calendar_math.dart';
import 'date_utils.dart';
import 'digits.dart';
import 'num_utils.dart';

/// Formats dates for the UI: Solar Hijri + Persian digits in FA,
/// Gregorian + Latin digits in EN. Names come from the ARB files so no
/// user-facing word is hard-coded here (see [AppDateFormatter.fromLists]).
class AppDateFormatter {
  AppDateFormatter({
    required this.persian,
    required List<String> monthNames,
    required List<String> monthShortNames,
    required List<String> weekdayNames,
    required List<String> weekdayShortNames,
    required List<String> weekdayCompactNames,
  })  : assert(monthNames.length == 12),
        assert(weekdayNames.length == 7),
        _months = monthNames,
        _monthsShort = monthShortNames.length == 12 ? monthShortNames : monthNames,
        _weekdays = weekdayNames,
        _weekdaysShort = weekdayShortNames.length == 7 ? weekdayShortNames : weekdayNames,
        _weekdaysCompact =
            weekdayCompactNames.length == 7 ? weekdayCompactNames : weekdayNames;

  /// Builds a formatter from comma-separated lists (as stored in the ARB files).
  factory AppDateFormatter.fromLists({
    required bool persian,
    required String months,
    required String monthsShort,
    required String weekdays,
    required String weekdaysShort,
    required String weekdaysCompact,
  }) {
    List<String> split(String s) => s.split(',').map((e) => e.trim()).toList();
    return AppDateFormatter(
      persian: persian,
      monthNames: split(months),
      monthShortNames: split(monthsShort),
      weekdayNames: split(weekdays),
      weekdayShortNames: split(weekdaysShort),
      weekdayCompactNames: split(weekdaysCompact),
    );
  }

  final bool persian;
  final List<String> _months;
  final List<String> _monthsShort;
  // Indexed by canonical day: [0] = Saturday … [6] = Friday.
  final List<String> _weekdays;
  final List<String> _weekdaysShort;
  final List<String> _weekdaysCompact;

  CalendarMath get math => CalendarMath(persian: persian);

  /// Localizes the digits of any value.
  String n(Object value) => Digits.localize(value.toString(), persian: persian);

  /// Number with one decimal place (e.g. a GPA), localized.
  String decimal(double value, {int digits = 2}) => n(value.toStringAsFixed(digits));

  String _two(int v) => v.toString().padLeft(2, '0');

  /// "08:30" (24h) with localized digits.
  String time(DateTime d) => n('${_two(d.hour)}:${_two(d.minute)}');

  /// Localizes a stored "HH:mm" string.
  String hm(String storage) => n(storage);

  String weekdayOfIndex(int canonicalDay) => _weekdays[(canonicalDay - 1).clampInt(0, 6)];

  String weekdayShortOfIndex(int canonicalDay) =>
      _weekdaysShort[(canonicalDay - 1).clampInt(0, 6)];

  String weekdayCompactOfIndex(int canonicalDay) =>
      _weekdaysCompact[(canonicalDay - 1).clampInt(0, 6)];

  String weekday(DateTime d) => weekdayOfIndex(DateUtilsX.dayIndexOf(d));

  String monthName(int month) => _months[(month - 1).clampInt(0, 11)];

  /// "آبان ۱۴۰۵" / "November 2026".
  String monthTitle(CalendarMonth m) => '${monthName(m.month)} ${n(m.year)}';

  /// "۱۹ آبان" / "Nov 9".
  String dayMonth(DateTime d) {
    if (persian) {
      final j = Jalali.fromDateTime(d);
      return '${n(j.day)} ${_months[j.month - 1]}';
    }
    return '${_monthsShort[d.month - 1]} ${d.day}';
  }

  /// "۱۹ آبان ۱۴۰۵" / "Nov 9, 2026".
  String dayMonthYear(DateTime d) {
    if (persian) {
      final j = Jalali.fromDateTime(d);
      return '${n(j.day)} ${_months[j.month - 1]} ${n(j.year)}';
    }
    return '${_monthsShort[d.month - 1]} ${d.day}, ${d.year}';
  }

  /// "دوشنبه ۱۹ آبان" / "Monday, Nov 9".
  String weekdayDayMonth(DateTime d) =>
      persian ? '${weekday(d)} ${dayMonth(d)}' : '${weekday(d)}, ${dayMonth(d)}';

  /// "دوشنبه ۱۹ آبان ۱۴۰۵" / "Monday, Nov 9, 2026".
  String fullDate(DateTime d) =>
      persian ? '${weekday(d)} ${dayMonthYear(d)}' : '${weekday(d)}, ${dayMonthYear(d)}';

  /// "۱۹ آبان • ۱۰:۰۰" / "Nov 9 • 10:00".
  String dayMonthTime(DateTime d) => '${dayMonth(d)} • ${time(d)}';

  /// "۱۹ آبان ۱۴۰۵ • ۱۰:۰۰".
  String dayMonthYearTime(DateTime d) => '${dayMonthYear(d)} • ${time(d)}';
}
