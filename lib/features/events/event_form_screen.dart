import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/l10n/labels.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/choice_fields.dart';
import '../../core/widgets/date_pickers.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/inputs.dart';
import '../../core/widgets/sections.dart';
import '../../data/providers.dart';
import '../../data/repositories/event_repository.dart';
import '../../domain/enums.dart';
import '../../services/image_store.dart';
import 'event_providers.dart';

/// Event create/edit. The design has no Event screen, so it is composed from
/// the existing form components (see CHANGES.md).
class EventFormScreen extends ConsumerStatefulWidget {
  const EventFormScreen({super.key, this.eventId, this.initialDate});

  final int? eventId;
  final DateTime? initialDate;

  @override
  ConsumerState<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends ConsumerState<EventFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _location = TextEditingController();
  final _organizer = TextEditingController();
  final _description = TextEditingController();
  EventCategory _category = EventCategory.academic;
  DateTime? _date;
  int? _reminder;
  String? _poster;
  bool _saving = false;
  bool _loaded = false;
  bool _submitted = false;

  bool get _isEdit => widget.eventId != null;

  @override
  void initState() {
    super.initState();
    _reminder = ref.read(settingsProvider).defaultReminderMinutes;
    if (_isEdit) {
      _load();
    } else {
      final base = widget.initialDate ?? DateUtilsX.atMinutes(DateTime.now(), 10 * 60);
      _date = base;
      _loaded = true;
    }
  }

  Future<void> _load() async {
    final e = await ref.read(eventProvider(widget.eventId!).future);
    if (!mounted || e == null) return;
    setState(() {
      _title.text = e.title;
      _location.text = e.location;
      _organizer.text = e.organizer ?? '';
      _description.text = e.description ?? '';
      _category = EventCategory.parse(e.category);
      _date = DateUtilsX.fromMs(e.eventDate);
      _reminder = e.reminderMinutes;
      _poster = e.posterPath;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _organizer.dispose();
    _description.dispose();
    super.dispose();
  }

  String? _opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _pickPoster() async {
    final path = await ref.read(imageStoreProvider).pickAndStore('posters');
    if (path != null && mounted) setState(() => _poster = path);
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (!(_formKey.currentState?.validate() ?? false) || _date == null) return;
    setState(() => _saving = true);
    final id = await ref.read(eventRepositoryProvider).saveEvent(
          widget.eventId,
          EventInput(
            title: _title.text.trim(),
            category: _category,
            date: _date!,
            location: _location.text.trim(),
            organizer: _opt(_organizer),
            description: _opt(_description),
            posterPath: _poster,
            reminderMinutes: _reminder,
          ),
        );
    if (!mounted) return;
    showAppSnackBar(context, context.l10n.savedMessage);
    if (_isEdit) {
      context.pop();
    } else {
      context.pushReplacement(Routes.event(id));
    }
  }

  Future<void> _delete() async {
    await ref.read(eventRepositoryProvider).deleteEvent(widget.eventId!);
    await ref.read(imageStoreProvider).delete(_poster);
    if (!mounted) return;
    showAppSnackBar(context, context.l10n.deletedMessage);
    context.pop();
    if (context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.tokens;
    if (!_loaded) return const Scaffold(body: LoadingView());
    return FormPage(
      title: _isEdit ? l10n.eventEdit : l10n.eventAdd,
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
      onDelete: _isEdit ? _delete : null,
      deleteConfirmMessage: l10n.eventDeleteMessage,
      children: [
        AppTextField(
          controller: _title,
          label: l10n.eventTitleLabel,
          hint: l10n.eventTitleHint,
          isRequired: true,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FieldLabel(l10n.eventCategoryLabel),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in EventCategory.values)
                  ChipPill(
                    label: context.eventCategoryLabel(c),
                    selected: _category == c,
                    onTap: () => setState(() => _category = c),
                  ),
              ],
            ),
          ],
        ),
        DateTimeField(
          label: l10n.eventDateLabel,
          value: _date,
          isRequired: true,
          firstDayIndex: ref.watch(settingsProvider).firstDayOfWeek,
          errorText: _submitted && _date == null ? l10n.validationRequired : null,
          onChanged: (v) => setState(() => _date = v),
        ),
        AppTextField(
          controller: _location,
          label: l10n.eventLocationLabel,
          hint: l10n.eventLocationHint,
          isRequired: true,
        ),
        AppTextField(controller: _organizer, label: l10n.eventOrganizerLabel, hint: l10n.eventOrganizerHint),
        AppTextField(
          controller: _description,
          label: l10n.descriptionLabel,
          hint: l10n.descriptionHint,
          maxLines: 4,
          minLines: 2,
        ),
        ReminderField(value: _reminder, onChanged: (v) => setState(() => _reminder = v)),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FieldLabel(l10n.eventPosterLabel),
            if (ImageStore.exists(_poster)) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.file(File(_poster!), fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
            ],
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: _poster == null ? l10n.eventPosterPick : l10n.eventPosterChange,
                    icon: Icons.image_outlined,
                    variant: AppButtonVariant.tonal,
                    height: 44,
                    onPressed: _pickPoster,
                  ),
                ),
                if (_poster != null) ...[
                  const SizedBox(width: AppSpacing.s8),
                  IconButton(
                    tooltip: l10n.actionRemove,
                    icon: Icon(Icons.delete_outline_rounded, color: t.error),
                    onPressed: () => setState(() => _poster = null),
                  ),
                ],
              ],
            ),
          ],
        ),
      ],
    );
  }
}
