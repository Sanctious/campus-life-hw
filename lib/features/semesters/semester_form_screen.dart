import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/digits.dart';
import '../../core/widgets/date_pickers.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/inputs.dart';
import '../../data/providers.dart';

/// Create a new semester (archives the current one) or edit one.
class SemesterFormScreen extends ConsumerStatefulWidget {
  const SemesterFormScreen({super.key, this.semesterId});

  final int? semesterId;

  @override
  ConsumerState<SemesterFormScreen> createState() => _SemesterFormScreenState();
}

class _SemesterFormScreenState extends ConsumerState<SemesterFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _gpa = TextEditingController();
  DateTime? _start;
  DateTime? _end;
  bool _saving = false;
  bool _loaded = false;
  String? _dateError;

  bool get _isEdit => widget.semesterId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _load();
    } else {
      final today = DateUtilsX.dateOnly(DateTime.now());
      _start = today;
      _end = DateUtilsX.addDays(today, 120);
      _loaded = true;
    }
  }

  Future<void> _load() async {
    final s = await ref.read(semesterRepositoryProvider).watchById(widget.semesterId!).first;
    if (!mounted || s == null) return;
    setState(() {
      _title.text = s.title;
      _start = DateUtilsX.fromMs(s.startDate);
      _end = DateUtilsX.fromMs(s.endDate);
      _gpa.text = s.gpa?.toStringAsFixed(2) ?? '';
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _gpa.dispose();
    super.dispose();
  }

  double? _parseGpa() {
    final text = Digits.toLatin(_gpa.text.trim()).replaceAll('٫', '.');
    return text.isEmpty ? null : double.tryParse(text);
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    setState(() {
      _dateError = (_start == null || _end == null || !_end!.isAfter(_start!))
          ? l10n.validationEndAfterStart
          : null;
    });
    if (!(_formKey.currentState?.validate() ?? false) || _dateError != null) return;
    setState(() => _saving = true);
    final repo = ref.read(semesterRepositoryProvider);
    if (_isEdit) {
      await repo.updateSemester(
        widget.semesterId!,
        title: _title.text.trim(),
        start: _start!,
        end: _end!,
        gpa: _parseGpa(),
      );
    } else {
      await repo.createSemester(title: _title.text.trim(), start: _start!, end: _end!, gpa: _parseGpa());
    }
    if (!mounted) return;
    showAppSnackBar(context, _isEdit ? l10n.savedMessage : l10n.semesterCreated);
    if (_isEdit) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!_loaded) return const Scaffold(body: LoadingView());
    final firstDay = ref.watch(settingsProvider).firstDayOfWeek;
    return FormPage(
      title: _isEdit ? l10n.semesterEdit : l10n.semesterCreate,
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
      children: [
        if (!_isEdit)
          Text(l10n.semesterCreateHint, style: context.text.bodySmall?.copyWith(fontSize: 12)),
        AppTextField(
          controller: _title,
          label: l10n.semesterTitleLabel,
          hint: l10n.semesterTitleHint,
          isRequired: true,
        ),
        DateTimeField(
          label: l10n.semesterStartLabel,
          value: _start,
          withTime: false,
          isRequired: true,
          firstDayIndex: firstDay,
          onChanged: (v) => setState(() => _start = v),
        ),
        DateTimeField(
          label: l10n.semesterEndLabel,
          value: _end,
          withTime: false,
          isRequired: true,
          firstDayIndex: firstDay,
          errorText: _dateError,
          onChanged: (v) => setState(() => _end = DateTime(v.year, v.month, v.day, 23, 59)),
        ),
        AppTextField(
          controller: _gpa,
          label: l10n.semesterGpaLabel,
          hint: l10n.semesterGpaHint,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return null;
            final g = _parseGpa();
            return (g == null || g < 0 || g > 20) ? l10n.validationGpa : null;
          },
        ),
      ],
    );
  }
}
