import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/router/routes.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/choice_fields.dart';
import '../../core/widgets/date_pickers.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/inputs.dart';
import '../../data/providers.dart';
import '../../data/repositories/activity_repository.dart';
import '../courses/course_providers.dart';
import 'activity_providers.dart';
import 'checklist_editor.dart';

/// Create / edit an assignment with its question checklist.
class AssignmentFormScreen extends ConsumerStatefulWidget {
  const AssignmentFormScreen({super.key, this.assignmentId, this.courseId});

  final int? assignmentId;
  final int? courseId;

  @override
  ConsumerState<AssignmentFormScreen> createState() => _AssignmentFormScreenState();
}

class _AssignmentFormScreenState extends ConsumerState<AssignmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _checklist = ChecklistEditorController();
  int? _courseId;
  DateTime? _assigned;
  DateTime? _deadline;
  int? _reminder;
  bool _saving = false;
  bool _loaded = false;
  bool _submitted = false;
  String? _courseTitle;

  bool get _isEdit => widget.assignmentId != null;

  @override
  void initState() {
    super.initState();
    _courseId = widget.courseId;
    _reminder = ref.read(settingsProvider).defaultReminderMinutes;
    if (_isEdit) {
      _load();
    } else {
      final today = DateUtilsX.dateOnly(DateTime.now());
      _assigned = today;
      _deadline = DateTime(today.year, today.month, today.day + 7, 23, 59);
      _checklist.load(const [ChecklistDraft(title: '')]);
      _loaded = true;
    }
  }

  Future<void> _load() async {
    final view = await ref.read(assignmentProvider(widget.assignmentId!).future);
    if (!mounted || view == null) return;
    final a = view.assignment;
    setState(() {
      _title.text = a.title;
      _description.text = a.description ?? '';
      _courseId = a.courseId;
      _courseTitle = view.course.title;
      _assigned = a.assignedDate == null ? null : DateUtilsX.fromMs(a.assignedDate!);
      _deadline = view.originalDeadline;
      _reminder = a.reminderMinutes;
      _checklist.load([
        for (final c in view.checklist) ChecklistDraft(id: c.id, title: c.title, done: c.isDone),
      ]);
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _checklist.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid || _courseId == null || _deadline == null) return;
    setState(() => _saving = true);
    final input = AssignmentInput(
      courseId: _courseId!,
      title: _title.text.trim(),
      description: _description.text.trim().isEmpty ? null : _description.text.trim(),
      assignedDate: _assigned,
      deadline: _deadline!,
      reminderMinutes: _reminder,
      checklist: _checklist.drafts,
    );
    final id = await ref.read(activityRepositoryProvider).saveAssignment(widget.assignmentId, input);
    if (!mounted) return;
    showAppSnackBar(context, context.l10n.savedMessage);
    if (_isEdit) {
      context.pop();
    } else {
      context.pushReplacement(Routes.assignment(id));
    }
  }

  Future<void> _delete() async {
    await ref.read(activityRepositoryProvider).deleteAssignment(widget.assignmentId!);
    if (!mounted) return;
    showAppSnackBar(context, context.l10n.deletedMessage);
    // Leave both the form and the (now empty) detail screen.
    context.pop();
    if (context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!_loaded) return const Scaffold(body: LoadingView());
    final courses = ref.watch(activeCoursesProvider);
    final options = <(int, String)>[
      for (final c in courses) (c.id, c.title),
      if (_courseId != null && _courseTitle != null && !courses.any((c) => c.id == _courseId))
        (_courseId!, _courseTitle!),
    ];
    final firstDay = ref.watch(settingsProvider).firstDayOfWeek;
    return FormPage(
      title: _isEdit ? l10n.assignmentEdit : l10n.assignmentAdd,
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
      onDelete: _isEdit ? _delete : null,
      deleteConfirmMessage: l10n.assignmentDeleteMessage,
      children: [
        SelectField<int>(
          label: l10n.courseLabelField,
          value: _courseId,
          options: options,
          isRequired: true,
          errorText: _submitted && _courseId == null ? l10n.validationRequired : null,
          onChanged: (v) => setState(() => _courseId = v),
        ),
        AppTextField(
          controller: _title,
          label: l10n.assignmentTitleLabel,
          hint: l10n.assignmentTitleHint,
          isRequired: true,
        ),
        AppTextField(
          controller: _description,
          label: l10n.descriptionLabel,
          hint: l10n.descriptionHint,
          maxLines: 4,
          minLines: 2,
        ),
        DateTimeField(
          label: l10n.assignedDateLabel,
          value: _assigned,
          withTime: false,
          firstDayIndex: firstDay,
          onChanged: (v) => setState(() => _assigned = v),
        ),
        DateTimeField(
          label: l10n.deadlineFieldLabel,
          value: _deadline,
          isRequired: true,
          firstDayIndex: firstDay,
          errorText: _submitted && _deadline == null ? l10n.validationRequired : null,
          onChanged: (v) => setState(() => _deadline = v),
        ),
        ReminderField(value: _reminder, onChanged: (v) => setState(() => _reminder = v)),
        ChecklistEditor(
          controller: _checklist,
          label: l10n.checklistLabel,
          itemHint: l10n.checklistItemHint,
          addLabel: l10n.checklistAdd,
        ),
      ],
    );
  }
}
