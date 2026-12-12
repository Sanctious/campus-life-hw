import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n/l10n_ext.dart';
import '../../core/router/routes.dart';
import '../../core/widgets/choice_fields.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/inputs.dart';
import '../../data/providers.dart';
import '../../data/repositories/course_repository.dart';
import 'course_providers.dart';

/// Create / edit a course (built from Component/Input + Button, see CHANGES.md).
class CourseFormScreen extends ConsumerStatefulWidget {
  const CourseFormScreen({super.key, this.courseId});

  final int? courseId;

  @override
  ConsumerState<CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends ConsumerState<CourseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _code = TextEditingController();
  final _instructor = TextEditingController();
  final _room = TextEditingController();
  int _credits = 3;
  String _color = CoursePalette.hexes.first;
  bool _saving = false;
  bool _loaded = false;

  bool get _isEdit => widget.courseId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _load();
    } else {
      _loaded = true;
      // Suggest the next unused palette colour.
      final used = ref.read(activeCoursesProvider).map((c) => c.colorHex.toUpperCase()).toSet();
      _color = CoursePalette.hexes.firstWhere((h) => !used.contains(h), orElse: () => _color);
    }
  }

  Future<void> _load() async {
    final detail = await ref.read(courseDetailProvider(widget.courseId!).future);
    if (!mounted || detail == null) return;
    final c = detail.course;
    setState(() {
      _title.text = c.title;
      _code.text = c.code;
      _instructor.text = c.instructor;
      _room.text = c.defaultRoom ?? '';
      _credits = c.credits;
      _color = c.colorHex;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _code.dispose();
    _instructor.dispose();
    _room.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final semester = await ref.read(semesterRepositoryProvider).active();
    if (!mounted) return;
    if (semester == null && !_isEdit) {
      showAppSnackBar(context, context.l10n.noActiveSemester);
      return;
    }
    setState(() => _saving = true);
    final input = CourseInput(
      title: _title.text.trim(),
      code: _code.text.trim(),
      instructor: _instructor.text.trim(),
      credits: _credits,
      colorHex: _color,
      defaultRoom: _room.text.trim().isEmpty ? null : _room.text.trim(),
    );
    final repo = ref.read(courseRepositoryProvider);
    if (_isEdit) {
      await repo.updateCourse(widget.courseId!, input);
      if (!mounted) return;
      showAppSnackBar(context, context.l10n.savedMessage);
      context.pop();
    } else {
      final id = await repo.createCourse(semester!.id, input);
      if (!mounted) return;
      showAppSnackBar(context, context.l10n.courseCreated);
      context.pushReplacement(Routes.course(id));
    }
  }

  Future<void> _delete() async {
    await ref.read(courseRepositoryProvider).deleteCourse(widget.courseId!);
    if (!mounted) return;
    showAppSnackBar(context, context.l10n.deletedMessage);
    context.go(Routes.courses);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    if (!_loaded) return const Scaffold(body: LoadingView());
    return FormPage(
      title: _isEdit ? l10n.courseEdit : l10n.courseAdd,
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
      onDelete: _isEdit ? _delete : null,
      deleteConfirmTitle: l10n.courseDeleteTitle,
      deleteConfirmMessage: l10n.courseDeleteMessage,
      children: [
        AppTextField(
          controller: _title,
          label: l10n.courseTitleLabel,
          hint: l10n.courseTitleHint,
          isRequired: true,
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          controller: _code,
          label: l10n.courseCodeLabel,
          hint: l10n.courseCodeHint,
          isRequired: true,
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          controller: _instructor,
          label: l10n.courseInstructorLabel,
          hint: l10n.courseInstructorHint,
          isRequired: true,
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          controller: _room,
          label: l10n.courseRoomLabel,
          hint: l10n.courseRoomHint,
        ),
        StepperField(
          label: l10n.courseCreditsLabel,
          value: _credits,
          min: 1,
          max: 6,
          format: (v) => l10n.creditsCount(fmt.n(v)),
          onChanged: (v) => setState(() => _credits = v),
        ),
        ColorChoiceField(
          label: l10n.courseColorLabel,
          value: _color,
          onChanged: (v) => setState(() => _color = v),
        ),
      ],
    );
  }
}
