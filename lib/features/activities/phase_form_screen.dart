import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/widgets/choice_fields.dart';
import '../../core/widgets/date_pickers.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/inputs.dart';
import '../../data/providers.dart';
import '../../data/repositories/activity_repository.dart';
import 'activity_providers.dart';
import 'checklist_editor.dart';

/// Create / edit a project phase with its tasks.
class PhaseFormScreen extends ConsumerStatefulWidget {
  const PhaseFormScreen({super.key, this.phaseId, this.projectId});

  final int? phaseId;
  final int? projectId;

  @override
  ConsumerState<PhaseFormScreen> createState() => _PhaseFormScreenState();
}

class _PhaseFormScreenState extends ConsumerState<PhaseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _tasks = ChecklistEditorController();
  int? _projectId;
  DateTime? _deadline;
  int? _reminder;
  bool _saving = false;
  bool _loaded = false;
  bool _submitted = false;

  bool get _isEdit => widget.phaseId != null;

  @override
  void initState() {
    super.initState();
    _projectId = widget.projectId;
    _reminder = ref.read(settingsProvider).defaultReminderMinutes;
    if (_isEdit) {
      _load();
    } else {
      final now = DateTime.now();
      _deadline = DateTime(now.year, now.month, now.day + 14, 23, 59);
      _tasks.load(const [ChecklistDraft(title: '')]);
      _loaded = true;
    }
  }

  Future<void> _load() async {
    final view = await ref.read(phaseProvider(widget.phaseId!).future);
    if (!mounted || view == null) return;
    setState(() {
      _projectId = view.phase.projectId;
      _title.text = view.phase.title;
      _description.text = view.phase.description ?? '';
      _deadline = view.originalDeadline;
      _reminder = view.phase.reminderMinutes;
      _tasks.load([
        for (final t in view.tasks) ChecklistDraft(id: t.id, title: t.title, done: t.isCompleted),
      ]);
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _tasks.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (!(_formKey.currentState?.validate() ?? false) || _deadline == null || _projectId == null) {
      return;
    }
    setState(() => _saving = true);
    await ref.read(activityRepositoryProvider).savePhase(
          widget.phaseId,
          PhaseInput(
            projectId: _projectId!,
            title: _title.text.trim(),
            description: _description.text.trim().isEmpty ? null : _description.text.trim(),
            deadline: _deadline!,
            reminderMinutes: _reminder,
            tasks: _tasks.drafts,
          ),
        );
    if (!mounted) return;
    showAppSnackBar(context, context.l10n.savedMessage);
    context.pop();
  }

  Future<void> _delete() async {
    await ref.read(activityRepositoryProvider).deletePhase(widget.phaseId!);
    if (!mounted) return;
    showAppSnackBar(context, context.l10n.deletedMessage);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!_loaded) return const Scaffold(body: LoadingView());
    return FormPage(
      title: _isEdit ? l10n.phaseEdit : l10n.phaseAdd,
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
      onDelete: _isEdit ? _delete : null,
      deleteConfirmMessage: l10n.phaseDeleteMessage,
      children: [
        AppTextField(
          controller: _title,
          label: l10n.phaseTitleLabel,
          hint: l10n.phaseTitleHint,
          isRequired: true,
        ),
        AppTextField(
          controller: _description,
          label: l10n.descriptionLabel,
          hint: l10n.descriptionHint,
          maxLines: 3,
          minLines: 2,
        ),
        DateTimeField(
          label: l10n.deadlineFieldLabel,
          value: _deadline,
          isRequired: true,
          firstDayIndex: ref.watch(settingsProvider).firstDayOfWeek,
          errorText: _submitted && _deadline == null ? l10n.validationRequired : null,
          onChanged: (v) => setState(() => _deadline = v),
        ),
        ReminderField(value: _reminder, onChanged: (v) => setState(() => _reminder = v)),
        ChecklistEditor(
          controller: _tasks,
          label: l10n.tasksLabel,
          itemHint: l10n.taskHint,
          addLabel: l10n.taskAdd,
        ),
      ],
    );
  }
}
