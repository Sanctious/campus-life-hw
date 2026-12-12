import 'package:flutter/material.dart';

import '../l10n/l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../utils/calendar_math.dart';
import '../utils/date_utils.dart';
import 'buttons.dart';
import 'inputs.dart';
import 'month_grid.dart';

/// Date picker in the display calendar (Solar Hijri in FA, Gregorian in EN).
/// Flutter's built-in picker is Gregorian-only, hence this dialog.
Future<DateTime?> showAppDatePicker(
  BuildContext context, {
  required DateTime initial,
  DateTime? firstDate,
  DateTime? lastDate,
  int firstDayIndex = 1,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (ctx) => _DatePickerDialog(
      initial: DateUtilsX.dateOnly(initial),
      firstDate: firstDate == null ? null : DateUtilsX.dateOnly(firstDate),
      lastDate: lastDate == null ? null : DateUtilsX.dateOnly(lastDate),
      firstDayIndex: firstDayIndex,
    ),
  );
}

class _DatePickerDialog extends StatefulWidget {
  const _DatePickerDialog({
    required this.initial,
    required this.firstDayIndex,
    this.firstDate,
    this.lastDate,
  });

  final DateTime initial;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final int firstDayIndex;

  @override
  State<_DatePickerDialog> createState() => _DatePickerDialogState();
}

class _DatePickerDialogState extends State<_DatePickerDialog> {
  late DateTime _selected = widget.initial;
  CalendarMonth? _month;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fmt = context.fmt;
    final math = fmt.math;
    final month = _month ??= math.monthOf(_selected);
    return Dialog(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(AppSpacing.s20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(fmt.fullDate(_selected), style: context.text.titleMedium),
            const SizedBox(height: AppSpacing.s8),
            MonthNavigator(
              title: fmt.monthTitle(month),
              onPrevious: () => setState(() => _month = math.addMonths(month, -1)),
              onNext: () => setState(() => _month = math.addMonths(month, 1)),
            ),
            WeekdayHeader(firstDayIndex: widget.firstDayIndex),
            const SizedBox(height: 4),
            MonthGrid(
              month: month,
              firstDayIndex: widget.firstDayIndex,
              today: DateTime.now(),
              selected: _selected,
              isEnabled: (d) =>
                  (widget.firstDate == null || !d.isBefore(widget.firstDate!)) &&
                  (widget.lastDate == null || !d.isAfter(widget.lastDate!)),
              onSelect: (d) => setState(() => _selected = d),
            ),
            const SizedBox(height: AppSpacing.s12),
            Row(
              children: [
                TextButton(
                  onPressed: () => setState(() {
                    _selected = DateUtilsX.dateOnly(DateTime.now());
                    _month = math.monthOf(_selected);
                  }),
                  child: Text(context.l10n.today),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(context.l10n.actionCancel),
                ),
                const SizedBox(width: AppSpacing.s8),
                PrimaryButton(
                  label: context.l10n.actionConfirm,
                  expand: false,
                  height: 40,
                  onPressed: () => Navigator.of(context).pop(_selected),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 24-hour Material time picker.
Future<TimeOfDay?> showAppTimePicker(BuildContext context, TimeOfDay initial) {
  return showTimePicker(
    context: context,
    initialTime: initial,
    builder: (ctx, child) => MediaQuery(
      data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
      child: child ?? const SizedBox.shrink(),
    ),
  );
}

/// Date (+ optional time) field. Shows the value in the display calendar.
class DateTimeField extends StatelessWidget {
  const DateTimeField({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.withTime = true,
    this.isRequired = false,
    this.firstDate,
    this.placeholder,
    this.errorText,
    this.firstDayIndex = 1,
  });

  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final String? label;
  final bool withTime;
  final bool isRequired;
  final DateTime? firstDate;
  final String? placeholder;
  final String? errorText;
  final int firstDayIndex;

  Future<void> _pick(BuildContext context) async {
    final base = value ?? DateTime.now();
    final date = await showAppDatePicker(
      context,
      initial: base,
      firstDate: firstDate,
      firstDayIndex: firstDayIndex,
    );
    if (date == null || !context.mounted) return;
    var result = DateTime(date.year, date.month, date.day, base.hour, base.minute);
    if (withTime) {
      final time = await showAppTimePicker(context, TimeOfDay.fromDateTime(base));
      if (time == null) return;
      result = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    }
    onChanged(result);
  }

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final text = value == null
        ? null
        : (withTime ? fmt.dayMonthYearTime(value!) : fmt.dayMonthYear(value!));
    return PickerField(
      label: label,
      value: text,
      isRequired: isRequired,
      placeholder: placeholder ?? context.l10n.pickDate,
      icon: Icons.event_rounded,
      errorText: errorText,
      onTap: () => _pick(context),
    );
  }
}

/// "HH:mm" field backed by minutes after midnight.
class TimeField extends StatelessWidget {
  const TimeField({super.key, required this.minutes, required this.onChanged, this.label});

  final int minutes;
  final ValueChanged<int> onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return PickerField(
      label: label,
      value: context.fmt.hm(DateUtilsX.formatHm(minutes)),
      icon: Icons.schedule_rounded,
      onTap: () async {
        final time = await showAppTimePicker(
          context,
          TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
        );
        if (time != null) onChanged(time.hour * 60 + time.minute);
      },
    );
  }
}
