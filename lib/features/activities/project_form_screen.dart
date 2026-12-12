import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/router/routes.dart';
import '../../core/widgets/choice_fields.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/inputs.dart';
import '../../data/providers.dart';
import '../../data/repositories/activity_repository.dart';
import '../courses/course_providers.dart';
import 'activity_providers.dart';

/// Create / edit a project (phases are managed on the project screen).
class ProjectFormScreen extends ConsumerStatefulWidget {
  const ProjectFormScreen({super.key, this.projectId, this.courseId});

  final int? projectId;
  final int? courseId;

  @override
  ConsumerState<ProjectFormScreen> createState() => _ProjectFormScreenState();
}

class _ProjectFormScreenState extends ConsumerState<ProjectFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  int? _courseId;
  String? _courseTitle;
  bool _group = false;
  bool _saving = false;
  bool _loaded = false;
  bool _submitted = false;

  bool get _isEdit => widget.projectId != null;

  @override
  void initState() {
    super.initState();
    _courseId = widget.courseId;
    if (_isEdit) {
      _load();
    } else {
      _loaded = true;
    }
  }

  Future<void> _load() async {
    final view = await ref.read(projectProvider(widget.projectId!).future);
    if (!mounted || view == null) return;
    setState(() {
      _title.text = view.project.title;
      _description.text = view.project.description ?? '';
      _courseId = view.project.courseId;
      _courseTitle = view.course.title;
      _group = view.project.isGroup;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (!(_formKey.currentState?.validate() ?? false) || _courseId == null) return;
    setState(() => _saving = true);
    final id = await ref.read(activityRepositoryProvider).saveProject(
          widget.projectId,
          ProjectInput(
            courseId: _courseId!,
            title: _title.text.trim(),
            description: _description.text.trim().isEmpty ? null : _description.text.trim(),
            isGroup: _group,
          ),
        );
    if (!mounted) return;
    showAppSnackBar(context, context.l10n.savedMessage);
    if (_isEdit) {
      context.pop();
    } else {
      context.pushReplacement(Routes.project(id));
    }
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
    return FormPage(
      title: _isEdit ? l10n.projectEdit : l10n.projectAdd,
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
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
          label: l10n.projectTitleLabel,
          hint: l10n.projectTitleHint,
          isRequired: true,
        ),
        AppTextField(
          controller: _description,
          label: l10n.descriptionLabel,
          hint: l10n.descriptionHint,
          maxLines: 4,
          minLines: 2,
        ),
        SwitchRow(
          title: l10n.projectGroup,
          subtitle: l10n.projectGroupHint,
          icon: Icons.groups_rounded,
          value: _group,
          onChanged: (v) => setState(() => _group = v),
        ),
      ],
    );
  }
}
