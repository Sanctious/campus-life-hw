import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/l10n/labels.dart';
import '../../core/router/routes.dart';
import '../../core/widgets/choice_fields.dart';
import '../../core/widgets/date_pickers.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/inputs.dart';
import '../../data/providers.dart';
import '../../data/repositories/activity_repository.dart';
import '../../domain/enums.dart';
import '../courses/course_providers.dart';
import 'activity_providers.dart';

/// Create / edit an exam or quiz.
class ExamFormScreen extends ConsumerStatefulWidget {
  const ExamFormScreen({super.key, this.examId, this.courseId});

  final int? examId;
  final int? courseId;

  @override
  ConsumerState<ExamFormScreen> createState() => _ExamFormScreenState();
}

class _ExamFormScreenState extends ConsumerState<ExamFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _room = TextEditingController();
  final _seat = TextEditingController();
  final _topics = TextEditingController();
  final _description = TextEditingController();
  int? _courseId;
  String? _courseTitle;
  ExamType _type = ExamType.midterm;
  DateTime? _date;
  int _duration = 90;
  int _prep = 0;
  int? _reminder = 1440;
  bool _saving = false;
  bool _loaded = false;
  bool _submitted = false;

  bool get _isEdit => widget.examId != null;

  @override
  void initState() {
    super.initState();
    _courseId = widget.courseId;
    if (_isEdit) {
      _load();
    } else {
      final now = DateTime.now();
      _date = DateTime(now.year, now.month, now.day + 7, 10, 0);
      _loaded = true;
    }
  }

  Future<void> _load() async {
    final view = await ref.read(examProvider(widget.examId!).future);
    if (!mounted || view == null) return;
    final e = view.exam;
    setState(() {
      _courseId = e.courseId;
      _courseTitle = view.course.title;
      _title.text = e.title;
      _type = view.type;
      _date = view.date;
      _duration = e.durationMinutes ?? 90;
      _room.text = e.classroom;
      _seat.text = e.seatNumber ?? '';
      _topics.text = e.topics ?? '';
      _description.text = e.description ?? '';
      _prep = e.prepPercent;
      _reminder = e.reminderMinutes;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _room.dispose();
    _seat.dispose();
    _topics.dispose();
    _description.dispose();
    super.dispose();
  }

  String? _nullIfEmpty(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (!(_formKey.currentState?.validate() ?? false) || _courseId == null || _date == null) return;
    setState(() => _saving = true);
    final id = await ref.read(activityRepositoryProvider).saveExam(
          widget.examId,
          ExamInput(
            courseId: _courseId!,
            title: _title.text.trim(),
            type: _type,
            date: _date!,
            durationMinutes: _duration,
            classroom: _room.text.trim(),
            seatNumber: _nullIfEmpty(_seat),
            topics: _nullIfEmpty(_topics),
            description: _nullIfEmpty(_description),
            prepPercent: _prep,
            reminderMinutes: _reminder,
          ),
        );
    if (!mounted) return;
    showAppSnackBar(context, context.l10n.savedMessage);
    if (_isEdit) {
      context.pop();
    } else {
      context.pushReplacement(Routes.exam(id));
    }
  }

  Future<void> _delete() async {
    await ref.read(activityRepositoryProvider).deleteExam(widget.examId!);
    if (!mounted) return;
    showAppSnackBar(context, context.l10n.deletedMessage);
    context.pop();
    if (context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    if (!_loaded) return const Scaffold(body: LoadingView());
    final courses = ref.watch(activeCoursesProvider);
    final options = <(int, String)>[
      for (final c in courses) (c.id, c.title),
      if (_courseId != null && _courseTitle != null && !courses.any((c) => c.id == _courseId))
        (_courseId!, _courseTitle!),
    ];
    return FormPage(
      title: _isEdit ? l10n.examEdit : l10n.examAdd,
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
      onDelete: _isEdit ? _delete : null,
      deleteConfirmMessage: l10n.examDeleteMessage,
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
          label: l10n.examTitleLabel,
          hint: l10n.examTitleHint,
          isRequired: true,
        ),
        SelectField<ExamType>(
          label: l10n.examTypeLabel,
          value: _type,
          options: [for (final t in ExamType.values) (t, context.examTypeLabel(t))],
          onChanged: (v) => setState(() => _type = v),
        ),
        DateTimeField(
          label: l10n.examDateLabel,
          value: _date,
          isRequired: true,
          firstDayIndex: ref.watch(settingsProvider).firstDayOfWeek,
          errorText: _submitted && _date == null ? l10n.validationRequired : null,
          onChanged: (v) => setState(() => _date = v),
        ),
        StepperField(
          label: l10n.durationLabel,
          value: _duration,
          min: 15,
          max: 300,
          step: 15,
          format: (v) => l10n.minutesCount(fmt.n(v)),
          onChanged: (v) => setState(() => _duration = v),
        ),
        AppTextField(
          controller: _room,
          label: l10n.examRoomLabel,
          hint: l10n.examRoomHint,
          isRequired: true,
        ),
        AppTextField(controller: _seat, label: l10n.examSeatLabel, hint: l10n.examSeatHint),
        AppTextField(
          controller: _topics,
          label: l10n.examTopicsLabel,
          hint: l10n.examTopicsHint,
          maxLines: 3,
          minLines: 1,
        ),
        AppTextField(
          controller: _description,
          label: l10n.descriptionLabel,
          hint: l10n.descriptionHint,
          maxLines: 3,
          minLines: 1,
        ),
        StepperField(
          label: l10n.examPrepLabel,
          value: _prep,
          min: 0,
          max: 100,
          step: 10,
          format: (v) => l10n.percent(fmt.n(v)),
          onChanged: (v) => setState(() => _prep = v),
        ),
        ReminderField(value: _reminder, onChanged: (v) => setState(() => _reminder = v)),
      ],
    );
  }
}
