import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/date_pickers.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/inputs.dart';
import '../../data/providers.dart';
import '../../domain/enums.dart';

/// SCR_Sup_04_ExtendDeadlineSheet. Keeps the original deadline, records the
/// new one with an optional reason, and reschedules the reminder.
Future<void> showExtendDeadlineSheet(
  BuildContext context, {
  required TargetType type,
  required int id,
  required String itemTitle,
  required DateTime originalDeadline,
  required DateTime currentDeadline,
}) async {
  final extended = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ExtendDeadlineSheet(
      type: type,
      id: id,
      itemTitle: itemTitle,
      originalDeadline: originalDeadline,
      currentDeadline: currentDeadline,
    ),
  );
  if (extended == true && context.mounted) {
    showAppSnackBar(context, context.l10n.extendSuccess);
  }
}

class _ExtendDeadlineSheet extends ConsumerStatefulWidget {
  const _ExtendDeadlineSheet({
    required this.type,
    required this.id,
    required this.itemTitle,
    required this.originalDeadline,
    required this.currentDeadline,
  });

  final TargetType type;
  final int id;
  final String itemTitle;
  final DateTime originalDeadline;
  final DateTime currentDeadline;

  @override
  ConsumerState<_ExtendDeadlineSheet> createState() => _ExtendDeadlineSheetState();
}

class _ExtendDeadlineSheetState extends ConsumerState<_ExtendDeadlineSheet> {
  late DateTime _newDeadline = widget.currentDeadline.add(const Duration(days: 3));
  final _reason = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_newDeadline.isAfter(widget.currentDeadline)) {
      setState(() => _error = context.l10n.extendMustBeLater(
            context.fmt.dayMonthTime(widget.currentDeadline),
          ));
      return;
    }
    setState(() => _saving = true);
    await ref.read(activityRepositoryProvider).extendDeadline(
          type: widget.type,
          id: widget.id,
          newDeadline: _newDeadline,
          reason: _reason.text,
        );
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final extended = context.statusColors.extended;
    final t = context.tokens;
    return SheetScaffold(
      title: l10n.extendTitle,
      subtitle: widget.itemTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: extended.bg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              side: BorderSide(color: extended.fg.withValues(alpha: 0.3)),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: () async {
                final picked = await showAppDatePicker(
                  context,
                  initial: _newDeadline,
                  firstDate: widget.currentDeadline,
                  firstDayIndex: ref.read(settingsProvider).firstDayOfWeek,
                );
                if (picked == null || !context.mounted) return;
                final time = await showAppTimePicker(context, TimeOfDay.fromDateTime(_newDeadline));
                if (!mounted) return;
                setState(() {
                  _error = null;
                  _newDeadline = DateTime(
                    picked.year,
                    picked.month,
                    picked.day,
                    time?.hour ?? _newDeadline.hour,
                    time?.minute ?? _newDeadline.minute,
                  );
                });
              },
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.extendOriginal(fmt.dayMonth(widget.originalDeadline)),
                        style: context.text.bodySmall,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit_calendar_rounded, size: 16, color: extended.fg),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              l10n.extendNew(fmt.dayMonthTime(_newDeadline)),
                              style: context.text.labelMedium?.copyWith(color: extended.fg),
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
          if (_error != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 6, start: 4),
              child: Text(_error!, style: context.text.bodySmall?.copyWith(color: t.error)),
            ),
          const SizedBox(height: AppSpacing.s16),
          AppTextField(
            controller: _reason,
            label: l10n.extendReasonLabel,
            hint: l10n.extendReasonHint,
            maxLines: 3,
            minLines: 3,
          ),
          const SizedBox(height: AppSpacing.s16),
          PrimaryButton(
            label: l10n.extendSubmit,
            variant: AppButtonVariant.warning,
            loading: _saving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
