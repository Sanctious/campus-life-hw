import 'package:flutter/material.dart';

import '../constants.dart';
import '../l10n/l10n_ext.dart';
import '../l10n/labels.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../utils/color_utils.dart';
import 'feedback.dart';
import 'inputs.dart';

/// Picks one value from a bottom sheet of options.
class SelectField<T> extends StatelessWidget {
  const SelectField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.placeholder,
    this.isRequired = false,
    this.errorText,
    this.enabled = true,
  });

  final String label;
  final T? value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  final String? placeholder;
  final bool isRequired;
  final String? errorText;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    String? text;
    for (final o in options) {
      if (o.$1 == value) text = o.$2;
    }
    return PickerField(
      label: label,
      value: text,
      placeholder: placeholder ?? context.l10n.selectPlaceholder,
      isRequired: isRequired,
      errorText: errorText,
      onTap: !enabled
          ? null
          : () async {
              final picked = await showOptionsSheet<T>(
                context,
                title: label,
                options: options,
                selected: value,
              );
              if (picked != null) onChanged(picked);
            },
    );
  }
}

/// Reminder lead-time picker. `null` = no reminder (sentinel -1 in the sheet).
class ReminderField extends StatelessWidget {
  const ReminderField({super.key, required this.value, required this.onChanged, this.label});

  final int? value;
  final ValueChanged<int?> onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    const none = -1;
    return SelectField<int>(
      label: label ?? context.l10n.reminderLabel,
      value: value ?? none,
      options: [
        (none, context.reminderLabel(null)),
        for (final m in AppDefaults.reminderChoices) (m, context.reminderLabel(m)),
      ],
      onChanged: (v) => onChanged(v == none ? null : v),
    );
  }
}

/// Course accent colour swatches.
class ColorChoiceField extends StatelessWidget {
  const ColorChoiceField({super.key, required this.value, required this.onChanged, required this.label});

  final String value;
  final ValueChanged<String> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(label),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final hex in CoursePalette.hexes)
              Semantics(
                selected: hex.toUpperCase() == value.toUpperCase(),
                button: true,
                label: hex,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => onChanged(hex),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: ColorUtils.fromHex(hex),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: hex.toUpperCase() == value.toUpperCase()
                            ? t.onSurface
                            : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: hex.toUpperCase() == value.toUpperCase()
                        ? Icon(Icons.check_rounded, color: t.surfaceContainerLowest, size: 18)
                        : null,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Integer stepper (credits, duration …).
class StepperField extends StatelessWidget {
  const StepperField({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step = 1,
    this.format,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;
  final String Function(int)? format;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(label),
        Container(
          decoration: BoxDecoration(
            color: t.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: t.outlineVariant),
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: l10n.actionDecrease,
                icon: Icon(Icons.remove_rounded, color: t.primary),
                onPressed: value - step < min ? null : () => onChanged(value - step),
              ),
              Expanded(
                child: Text(
                  format?.call(value) ?? context.fmt.n(value),
                  textAlign: TextAlign.center,
                  style: context.text.titleSmall?.copyWith(fontSize: 14),
                ),
              ),
              IconButton(
                tooltip: l10n.actionIncrease,
                icon: Icon(Icons.add_rounded, color: t.primary),
                onPressed: value + step > max ? null : () => onChanged(value + step),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
