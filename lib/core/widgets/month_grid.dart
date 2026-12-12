import 'package:flutter/material.dart';

import '../l10n/l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../utils/calendar_math.dart';
import '../utils/date_utils.dart';

/// Weekday header row (ش ی د س چ پ ج / Sa Su Mo …) starting at [firstDayIndex].
class WeekdayHeader extends StatelessWidget {
  const WeekdayHeader({super.key, required this.firstDayIndex});

  final int firstDayIndex;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Center(
              child: Text(
                fmt.weekdayShortOfIndex(((firstDayIndex - 1 + i) % 7) + 1),
                style: context.text.labelMedium?.copyWith(color: context.tokens.onSurfaceVariant),
              ),
            ),
          ),
      ],
    );
  }
}

/// A month of day cells in the display calendar (Jalali in FA).
class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.month,
    required this.firstDayIndex,
    required this.today,
    required this.onSelect,
    this.selected,
    this.markersFor,
    this.isEnabled,
  });

  final CalendarMonth month;
  final int firstDayIndex;
  final DateTime today;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;
  final List<Color> Function(DateTime day)? markersFor;
  final bool Function(DateTime day)? isEnabled;

  @override
  Widget build(BuildContext context) {
    final math = context.fmt.math;
    final first = math.firstDay(month);
    final length = math.lengthOf(month);
    final leading = (DateUtilsX.dayIndexOf(first) - firstDayIndex + 7) % 7;
    final cells = <DateTime?>[
      for (var i = 0; i < leading; i++) null,
      for (var d = 0; d < length; d++) DateUtilsX.addDays(first, d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < cells.length ~/ 7; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: cells[r * 7 + c] == null
                      ? const SizedBox(height: 44)
                      : DayCell(
                          day: cells[r * 7 + c]!,
                          today: today,
                          selected: selected,
                          markers: markersFor?.call(cells[r * 7 + c]!) ?? const [],
                          enabled: isEnabled?.call(cells[r * 7 + c]!) ?? true,
                          onTap: onSelect,
                        ),
                ),
            ],
          ),
      ],
    );
  }
}

/// One week of day cells starting at [weekStart] (calendar week view).
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.weekStart,
    required this.today,
    required this.onSelect,
    this.selected,
    this.markersFor,
  });

  final DateTime weekStart;
  final DateTime today;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;
  final List<Color> Function(DateTime day)? markersFor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: DayCell(
              day: DateUtilsX.addDays(weekStart, i),
              today: today,
              selected: selected,
              markers: markersFor?.call(DateUtilsX.addDays(weekStart, i)) ?? const [],
              onTap: onSelect,
            ),
          ),
      ],
    );
  }
}

/// Day cell (design: Cell_۱۹ — 34×40, 8 radius, dot marker below the number).
class DayCell extends StatelessWidget {
  const DayCell({
    super.key,
    required this.day,
    required this.today,
    required this.onTap,
    this.selected,
    this.markers = const [],
    this.enabled = true,
  });

  final DateTime day;
  final DateTime today;
  final DateTime? selected;
  final List<Color> markers;
  final bool enabled;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fmt = context.fmt;
    final isSelected = selected != null && DateUtilsX.isSameDay(selected!, day);
    final isToday = DateUtilsX.isSameDay(today, day);
    final fg = !enabled
        ? t.disabled
        : isSelected
            ? t.onPrimary
            : (isToday ? t.primary : t.onSurface);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      child: Semantics(
        selected: isSelected,
        button: true,
        label: fmt.fullDate(day),
        excludeSemantics: true,
        child: Material(
          color: isSelected ? t.primary : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            side: isToday && !isSelected
                ? BorderSide(color: t.primary, width: 1.2)
                : BorderSide.none,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            onTap: enabled ? () => onTap(DateUtilsX.dateOnly(day)) : null,
            child: SizedBox(
              height: 40,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    fmt.n(fmt.math.dayOfMonth(day)),
                    style: context.text.bodySmall?.copyWith(
                      fontSize: 12,
                      color: fg,
                      fontWeight: isSelected || isToday ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 2),
                  SizedBox(
                    height: 4,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final c in markers.take(3))
                          Container(
                            width: 4,
                            height: 4,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(
                              color: isSelected ? t.onPrimary : c,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Month navigation header: ‹ title › (chevrons follow text direction).
class MonthNavigator extends StatelessWidget {
  const MonthNavigator({
    super.key,
    required this.title,
    required this.onPrevious,
    required this.onNext,
    this.trailing,
  });

  final String title;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Row(
      children: [
        IconButton(
          tooltip: l10n.actionPrevious,
          visualDensity: VisualDensity.compact,
          icon: Icon(rtl ? Icons.chevron_right_rounded : Icons.chevron_left_rounded, color: t.primary),
          onPressed: onPrevious,
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: context.text.titleSmall?.copyWith(fontSize: 14),
          ),
        ),
        IconButton(
          tooltip: l10n.actionNext,
          visualDensity: VisualDensity.compact,
          icon: Icon(rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: t.primary),
          onPressed: onNext,
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}
