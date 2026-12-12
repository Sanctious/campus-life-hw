import 'package:campuslife/core/utils/calendar_math.dart';
import 'package:campuslife/core/utils/date_formatter.dart';
import 'package:campuslife/core/utils/date_utils.dart';
import 'package:campuslife/core/utils/digits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const jalali = CalendarMath(persian: true);
  const gregorian = CalendarMath(persian: false);

  group('CalendarMath (Solar Hijri)', () {
    test('Nowruz 1403 is 20 March 2024', () {
      expect(jalali.toDate(1403, 1, 1), DateTime(2024, 3, 20));
      expect(jalali.monthOf(DateTime(2024, 3, 20)), const CalendarMonth(1403, 1));
      expect(jalali.dayOfMonth(DateTime(2024, 3, 20)), 1);
    });

    test('Nowruz 1405 is 21 March 2026', () {
      expect(jalali.toDate(1405, 1, 1), DateTime(2026, 3, 21));
    });

    test('19 Aban 1405 is 10 November 2026', () {
      expect(jalali.toDate(1405, 8, 19), DateTime(2026, 11, 10));
      expect(jalali.monthOf(DateTime(2026, 11, 10)), const CalendarMonth(1405, 8));
    });

    test('month lengths: first six months 31, Mehr..Bahman 30', () {
      expect(jalali.lengthOf(const CalendarMonth(1405, 1)), 31);
      expect(jalali.lengthOf(const CalendarMonth(1405, 6)), 31);
      expect(jalali.lengthOf(const CalendarMonth(1405, 7)), 30);
      expect(jalali.lengthOf(const CalendarMonth(1405, 11)), 30);
    });

    test('addMonths wraps years', () {
      expect(jalali.addMonths(const CalendarMonth(1405, 12), 1), const CalendarMonth(1406, 1));
      expect(jalali.addMonths(const CalendarMonth(1405, 1), -1), const CalendarMonth(1404, 12));
      expect(jalali.addMonths(const CalendarMonth(1405, 8), 14), const CalendarMonth(1406, 10));
    });

    test('firstDay round-trips through monthOf', () {
      final first = jalali.firstDay(const CalendarMonth(1405, 8));
      expect(jalali.monthOf(first), const CalendarMonth(1405, 8));
      expect(jalali.dayOfMonth(first), 1);
    });
  });

  group('CalendarMath (Gregorian)', () {
    test('lengths and arithmetic', () {
      expect(gregorian.lengthOf(const CalendarMonth(2024, 2)), 29);
      expect(gregorian.lengthOf(const CalendarMonth(2026, 2)), 28);
      expect(gregorian.addMonths(const CalendarMonth(2026, 12), 1), const CalendarMonth(2027, 1));
      expect(gregorian.firstDay(const CalendarMonth(2026, 11)), DateTime(2026, 11, 1));
    });
  });

  group('DateUtilsX', () {
    test('canonical day index: 1 = Saturday … 7 = Friday', () {
      expect(DateUtilsX.dayIndexOf(DateTime(2026, 11, 7)), 1); // Saturday
      expect(DateUtilsX.dayIndexOf(DateTime(2026, 11, 8)), 2); // Sunday
      expect(DateUtilsX.dayIndexOf(DateTime(2026, 11, 9)), 3); // Monday
      expect(DateUtilsX.dayIndexOf(DateTime(2026, 11, 13)), 7); // Friday
    });

    test('start of week honours the first day setting', () {
      final tuesday = DateTime(2026, 11, 10, 15);
      expect(DateUtilsX.startOfWeek(tuesday), DateTime(2026, 11, 7));
      expect(DateUtilsX.startOfWeek(tuesday, firstDayIndex: 3), DateTime(2026, 11, 9));
    });

    test('HH:mm parsing and formatting', () {
      expect(DateUtilsX.parseHm('08:30'), 510);
      expect(DateUtilsX.formatHm(510), '08:30');
      expect(DateUtilsX.parseHm('bad'), 0);
    });

    test('overlap detection (half-open ranges)', () {
      expect(DateUtilsX.rangesOverlap(480, 600, 540, 660), isTrue);
      expect(DateUtilsX.rangesOverlap(480, 600, 600, 720), isFalse);
    });
  });

  group('Digits', () {
    test('Latin <-> Persian', () {
      expect(Digits.toPersian('18.45 / 1405'), '۱۸.۴۵ / ۱۴۰۵');
      expect(Digits.toLatin('۹۹۱۰۲۳۴۵'), '99102345');
      expect(Digits.toLatin('٣'), '3');
    });
  });

  group('AppDateFormatter', () {
    final fa = AppDateFormatter.fromLists(
      persian: true,
      months: 'فروردین,اردیبهشت,خرداد,تیر,مرداد,شهریور,مهر,آبان,آذر,دی,بهمن,اسفند',
      monthsShort: 'فروردین,اردیبهشت,خرداد,تیر,مرداد,شهریور,مهر,آبان,آذر,دی,بهمن,اسفند',
      weekdays: 'شنبه,یکشنبه,دوشنبه,سه‌شنبه,چهارشنبه,پنجشنبه,جمعه',
      weekdaysShort: 'ش,ی,د,س,چ,پ,ج',
      weekdaysCompact: 'شنبه,۱شنبه,۲شنبه,۳شنبه,۴شنبه,۵شنبه,جمعه',
    );
    final en = AppDateFormatter.fromLists(
      persian: false,
      months: 'January,February,March,April,May,June,July,August,September,October,November,December',
      monthsShort: 'Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec',
      weekdays: 'Saturday,Sunday,Monday,Tuesday,Wednesday,Thursday,Friday',
      weekdaysShort: 'Sa,Su,Mo,Tu,We,Th,Fr',
      weekdaysCompact: 'Sat,Sun,Mon,Tue,Wed,Thu,Fri',
    );
    final day = DateTime(2026, 11, 10, 8, 5);

    test('Persian: Solar Hijri with Persian digits', () {
      expect(fa.dayMonth(day), '۱۹ آبان');
      expect(fa.fullDate(day), 'سه‌شنبه ۱۹ آبان ۱۴۰۵');
      expect(fa.time(day), '۰۸:۰۵');
    });

    test('English: Gregorian with Latin digits', () {
      expect(en.dayMonth(day), 'Nov 10');
      expect(en.fullDate(day), 'Tuesday, Nov 10, 2026');
      expect(en.time(day), '08:05');
    });
  });
}
