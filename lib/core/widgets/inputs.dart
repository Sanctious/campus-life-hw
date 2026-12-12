import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n_ext.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// Label shown above a form field.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.isRequired = false});

  final String text;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 6, start: 2),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(text: text),
          if (isRequired) TextSpan(text: ' *', style: TextStyle(color: t.error)),
        ]),
        style: context.text.labelMedium?.copyWith(fontSize: 12),
      ),
    );
  }
}

/// Component/Input/TextField/{Default, Focused}: 52dp, 12 radius,
/// surface-container-low fill → surface + primary stroke when focused.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.validator,
    this.keyboardType,
    this.maxLines = 1,
    this.minLines,
    this.isRequired = false,
    this.textInputAction,
    this.onChanged,
    this.inputFormatters,
    this.autofocus = false,
    this.obscureText = false,
    this.maxLength,
    this.textDirection,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? minLines;
  final bool isRequired;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;
  final bool autofocus;
  final bool obscureText;
  final int? maxLength;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: c, width: w),
        );
    final field = TextFormField(
      controller: controller,
      autofocus: autofocus,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      maxLines: obscureText ? 1 : maxLines,
      minLines: minLines,
      maxLength: maxLength,
      onChanged: onChanged,
      inputFormatters: inputFormatters,
      textDirection: textDirection,
      style: context.text.bodyMedium,
      validator: validator ??
          (isRequired
              ? (v) => (v == null || v.trim().isEmpty) ? l10n.validationRequired : null
              : null),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: context.text.bodyMedium?.copyWith(color: t.disabled),
        isDense: true,
        filled: true,
        fillColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.focused) ? t.surface : t.surfaceContainerLow,
        ),
        contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
        border: border(t.outlineVariant),
        enabledBorder: border(t.outlineVariant),
        focusedBorder: border(t.primary, 1.5),
        errorBorder: border(t.error),
        focusedErrorBorder: border(t.error, 1.5),
        errorStyle: context.text.bodySmall?.copyWith(color: t.error),
        counterText: '',
      ),
    );
    if (label == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [FieldLabel(label!, isRequired: isRequired), field],
    );
  }
}

/// Component/Input/SearchBar: pill-shaped, search icon at the start.
/// With [onTap] it is a read-only shortcut that opens the search screen.
class AppSearchBar extends StatelessWidget {
  const AppSearchBar({
    super.key,
    required this.hint,
    this.controller,
    this.onChanged,
    this.onTap,
    this.autofocus = false,
    this.focused = false,
  });

  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final bool autofocus;
  final bool focused;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final readOnly = onTap != null;
    return Material(
      color: t.surfaceContainerLow,
      shape: StadiumBorder(side: BorderSide(color: focused ? t.primary : t.outlineVariant)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(Icons.search_rounded, size: 20, color: focused ? t.primary : t.onSurfaceVariant),
                const SizedBox(width: 10),
                Expanded(
                  child: readOnly
                      ? Text(
                          hint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodySmall?.copyWith(fontSize: 12),
                        )
                      : TextField(
                          controller: controller,
                          autofocus: autofocus,
                          onChanged: onChanged,
                          textInputAction: TextInputAction.search,
                          style: context.text.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: hint,
                            hintStyle: context.text.bodyMedium?.copyWith(color: t.onSurfaceVariant),
                          ),
                        ),
                ),
                if (!readOnly && controller != null)
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller!,
                    builder: (context, value, _) => value.text.isEmpty
                        ? const SizedBox.shrink()
                        : IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: context.l10n.actionClear,
                            icon: Icon(Icons.close_rounded, size: 18, color: t.onSurfaceVariant),
                            onPressed: () {
                              controller!.clear();
                              onChanged?.call('');
                            },
                          ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A tappable field that shows a value and opens a picker (date, time, select).
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.value,
    required this.onTap,
    this.label,
    this.icon,
    this.placeholder,
    this.isRequired = false,
    this.errorText,
  });

  final String? value;
  final VoidCallback? onTap;
  final String? label;
  final IconData? icon;
  final String? placeholder;
  final bool isRequired;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final hasValue = value != null && value!.isNotEmpty;
    final box = Material(
      color: t.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: errorText != null ? t.error : t.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    hasValue ? value! : (placeholder ?? ''),
                    style: context.text.bodyMedium?.copyWith(
                      color: hasValue ? t.onSurface : t.disabled,
                    ),
                  ),
                ),
                Icon(icon ?? Icons.expand_more_rounded, size: 20, color: t.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) FieldLabel(label!, isRequired: isRequired),
        box,
        if (errorText != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 4, start: 12),
            child: Text(errorText!, style: context.text.bodySmall?.copyWith(color: t.error)),
          ),
      ],
    );
  }
}

/// Switch row for forms and settings.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: t.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: t.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 8, 6),
          child: Row(
            children: [
              if (icon != null) ...[Icon(icon, size: 20, color: t.primary), const SizedBox(width: 10)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: context.text.titleSmall?.copyWith(fontSize: 12)),
                    if (subtitle != null) Text(subtitle!, style: context.text.bodySmall),
                  ],
                ),
              ),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}
