import 'package:flutter/widgets.dart';

import '../utils/date_formatter.dart';
import 'generated/app_localizations.dart';

export 'generated/app_localizations.dart';

final Expando<AppDateFormatter> _formatterCache = Expando<AppDateFormatter>('fmt');

/// The date formatter for a localization instance (cached per instance).
AppDateFormatter dateFormatterOf(AppLocalizations l10n) {
  final cached = _formatterCache[l10n];
  if (cached != null) return cached;
  final created = AppDateFormatter.fromLists(
    persian: l10n.localeName.startsWith('fa'),
    months: l10n.calendarMonths,
    monthsShort: l10n.calendarMonthsShort,
    weekdays: l10n.calendarWeekdays,
    weekdaysShort: l10n.calendarWeekdaysShort,
    weekdaysCompact: l10n.calendarWeekdaysCompact,
  );
  _formatterCache[l10n] = created;
  return created;
}

extension L10nContextX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// Persian UI (RTL, Solar Hijri, Persian digits).
  bool get isFa => Localizations.localeOf(this).languageCode == 'fa';

  AppDateFormatter get fmt => dateFormatterOf(l10n);
}
