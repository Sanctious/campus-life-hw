import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/l10n/l10n_ext.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/color_utils.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/choice_fields.dart';
import '../../core/widgets/date_pickers.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/form_page.dart';
import '../../core/widgets/inputs.dart';
import '../../data/db/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/course_repository.dart';
import '../courses/course_providers.dart';

final _sessionProvider = FutureProvider.autoDispose.family<TimetableSession?, int>(
  (ref, id) => ref.watch(courseRepositoryProvider).watchSession(id).first,
);

/// Create / edit a weekly class session; warns (doesn't block) on overlaps.
class SessionFormScreen extends ConsumerStatefulWidget {
  const SessionFormScreen({super.key, this.sessionId, this.courseId, this.day});

  final int? sessionId;
  final int? courseId;
  final int? day;

  @override
  ConsumerState<SessionFormScreen> createState() => _SessionFormScreenState();
}

class _SessionFormScreenState extends ConsumerState<SessionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _room = TextEditingController();
  final _topic = TextEditingController();
  int? _courseId;
  int _day = Weekday.saturday;
  int _start = 8 * 60;
  int _end = 10 * 60;
  bool _repeat = true;
  bool _saving = false;
  bool _loaded = false;
  bool _submitted = false;
  String? _timeError;

  bool get _isEdit => widget.sessionId != null;

  @override
  void initState() {
    super.initState();
    _courseId = widget.courseId;
    _day = widget.day ?? DateUtilsX.dayIndexOf(DateTime.now());
    if (_isEdit) {
      _load();
    } else {
      _loaded = true;
      if (_courseId != null) _prefillRoom(_courseId!);
    }
  }

  void _prefillRoom(int courseId) {
    if (_room.text.isNotEmpty) return;
    for (final c in ref.read(activeCoursesProvider)) {
      if (c.id == courseId && c.defaultRoom != null) _room.text = c.defaultRoom!;
    }
  }

  Future<void> _load() async {
    final s = await ref.read(_sessionProvider(widget.sessionId!).future);
    if (!mounted || s == null) return;
    setState(() {
      _courseId = s.courseId;
      _day = s.dayOfWeek;
      _start = DateUtilsX.parseHm(s.startTime);
      _end = DateUtilsX.parseHm(s.endTime);
      _room.text = s.classroom;
      _topic.text = s.topic ?? '';
      _repeat = s.repeatWeekly;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _room.dispose();
    _topic.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    setState(() {
      _submitted = true;
      _timeError = _end <= _start ? l10n.validationEndAfterStart : null;
    });
    if (!(_formKey.currentState?.validate() ?? false) || _courseId == null || _timeError != null) {
      return;
    }
    final repo = ref.read(courseRepositoryProvider);
    final startHm = DateUtilsX.formatHm(_start);
    final endHm = DateUtilsX.formatHm(_end);
    final conflicts = await repo.findConflicts(
      dayOfWeek: _day,
      startTime: startHm,
      endTime: endHm,
      excludeSessionId: widget.sessionId,
    );
    if (!mounted) return;
    if (conflicts.isNotEmpty) {
      final fmt = context.fmt;
      final names = conflicts
          .map((c) => '${c.course.title} (${fmt.hm(c.session.startTime)}–${fmt.hm(c.session.endTime)})')
          .join(l10n.listSeparator);
      final proceed = await showConfirmDialog(
        context,
        title: l10n.conflictTitle,
        message: l10n.conflictMessage(names),
        confirmLabel: l10n.conflictSaveAnyway,
        destructive: false,
        icon: Icons.warning_amber_rounded,
      );
      if (!proceed || !mounted) return;
    }
    setState(() => _saving = true);
    final input = SessionInput(
      courseId: _courseId!,
      dayOfWeek: _day,
      startTime: startHm,
      endTime: endHm,
      classroom: _room.text.trim(),
      repeatWeekly: _repeat,
      topic: _topic.text.trim().isEmpty ? null : _topic.text.trim(),
    );
    if (_isEdit) {
      await repo.updateSession(widget.sessionId!, input);
    } else {
      await repo.createSession(input);
    }
    if (!mounted) return;
    showAppSnackBar(context, l10n.savedMessage);
    context.pop();
  }

  Future<void> _delete() async {
    await ref.read(courseRepositoryProvider).deleteSession(widget.sessionId!);
    if (!mounted) return;
    showAppSnackBar(context, context.l10n.deletedMessage);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    if (!_loaded) return const Scaffold(body: LoadingView());
    final courses = ref.watch(activeCoursesProvider);
    final selected = courses.where((c) => c.id == _courseId).firstOrNull;
    return FormPage(
      title: _isEdit ? l10n.sessionEdit : l10n.sessionAdd,
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
      onDelete: _isEdit ? _delete : null,
      deleteConfirmMessage: l10n.sessionDeleteMessage,
      children: [
        SelectField<int>(
          label: l10n.courseLabelField,
          value: _courseId,
          options: [for (final c in courses) (c.id, c.title)],
          isRequired: true,
          errorText: _submitted && _courseId == null ? l10n.validationRequired : null,
          onChanged: (v) {
            setState(() => _courseId = v);
            _prefillRoom(v);
          },
        ),
        if (selected != null)
          AppCard(
            elevated: false,
            color: ColorUtils.tint(ColorUtils.fromHex(selected.colorHex), alpha: 0.08),
            child: Row(
              children: [
                AccentBar(color: ColorUtils.fromHex(selected.colorHex), height: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.sessionCourseInfo(selected.instructor),
                    style: context.text.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        SelectField<int>(
          label: l10n.dayLabel,
          value: _day,
          options: [for (final d in Weekday.all) (d, fmt.weekdayOfIndex(d))],
          onChanged: (v) => setState(() => _day = v),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TimeField(
                label: l10n.startTimeLabel,
                minutes: _start,
                onChanged: (v) => setState(() {
                  final length = _end - _start;
                  _start = v;
                  if (_end <= _start) _end = (_start + (length > 0 ? length : 90)).clamp(0, 1439).toInt();
                }),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TimeField(
                label: l10n.endTimeLabel,
                minutes: _end,
                onChanged: (v) => setState(() => _end = v),
              ),
            ),
          ],
        ),
        if (_timeError != null)
          Text(_timeError!, style: context.text.bodySmall?.copyWith(color: context.tokens.error)),
        AppTextField(
          controller: _room,
          label: l10n.classroomLabel,
          hint: l10n.courseRoomHint,
          isRequired: true,
        ),
        AppTextField(controller: _topic, label: l10n.topicFieldLabel, hint: l10n.topicFieldHint),
        SwitchRow(
          title: l10n.repeatWeekly,
          subtitle: l10n.repeatWeeklyHint,
          icon: Icons.repeat_rounded,
          value: _repeat,
          onChanged: (v) => setState(() => _repeat = v),
        ),
      ],
    );
  }
}
