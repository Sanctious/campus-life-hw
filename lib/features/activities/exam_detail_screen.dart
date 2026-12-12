import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/l10n/labels.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/pill.dart';
import '../../data/providers.dart';
import '../../domain/models.dart';
import 'activity_cards.dart';
import 'activity_providers.dart';

/// Exam / quiz details with the preparation slider (prep_percent).
class ExamDetailScreen extends ConsumerWidget {
  const ExamDetailScreen({super.key, required this.examId});

  final int examId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(examProvider(examId));
    final now = ref.watch(nowProvider);
    return Scaffold(
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
        data: (view) {
          if (view == null) {
            return Column(children: [
              AppTopBar(title: l10n.examTitle, showBack: true),
              const Expanded(child: NotFoundView()),
            ]);
          }
          return Column(
            children: [
              AppTopBar(
                title: view.exam.title,
                subtitle: view.course.title,
                showBack: true,
                actions: [
                  if (!view.readOnly)
                    IconButton(
                      tooltip: l10n.actionEdit,
                      icon: Icon(Icons.edit_outlined, color: context.tokens.primary),
                      onPressed: () => context.push(Routes.examEdit(view.id)),
                    ),
                ],
              ),
              Expanded(child: _ExamBody(view: view, now: now)),
            ],
          );
        },
      ),
    );
  }
}

class _ExamBody extends ConsumerStatefulWidget {
  const _ExamBody({required this.view, required this.now});

  final ExamView view;
  final DateTime now;

  @override
  ConsumerState<_ExamBody> createState() => _ExamBodyState();
}

class _ExamBodyState extends ConsumerState<_ExamBody> {
  double? _prepDraft;

  Future<void> _delete() async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.deleteConfirmTitle,
      message: l10n.examDeleteMessage,
      confirmLabel: l10n.actionDelete,
      icon: Icons.delete_outline_rounded,
    );
    if (!ok) return;
    await ref.read(activityRepositoryProvider).deleteExam(widget.view.id);
    if (!mounted) return;
    showAppSnackBar(context, l10n.deletedMessage);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final e = view.exam;
    final l10n = context.l10n;
    final fmt = context.fmt;
    final t = context.tokens;
    final prep = _prepDraft ?? e.prepPercent.toDouble();

    Widget kv(IconData icon, String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: t.tertiary),
              const SizedBox(width: 10),
              Text(k, style: context.text.bodySmall),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  v,
                  textAlign: TextAlign.end,
                  style: context.text.titleSmall?.copyWith(fontSize: 12),
                ),
              ),
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 32),
      children: [
        ExamCard(view: view, now: widget.now),
        const SizedBox(height: AppSpacing.s12),
        AppCard(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 10),
          child: Column(
            children: [
              kv(Icons.category_rounded, l10n.examTypeLabel, context.examTypeLabel(view.type)),
              kv(Icons.event_rounded, l10n.dateLabel, fmt.fullDate(view.date)),
              kv(Icons.schedule_rounded, l10n.timeLabel, fmt.time(view.date)),
              if (e.durationMinutes != null)
                kv(Icons.timer_outlined, l10n.durationLabel, l10n.minutesCount(fmt.n(e.durationMinutes!))),
              kv(Icons.meeting_room_rounded, l10n.examRoomLabel, e.classroom),
              if (e.seatNumber != null && e.seatNumber!.isNotEmpty)
                kv(Icons.event_seat_rounded, l10n.examSeatLabel, fmt.n(e.seatNumber!)),
              kv(Icons.notifications_active_outlined, l10n.reminderLabel,
                  context.reminderLabel(e.reminderMinutes)),
            ],
          ),
        ),
        if (view.topicList.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s12),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.examTopicsLabel, style: context.text.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final topic in view.topicList)
                      Pill(label: topic, foreground: t.tertiary, background: t.tertiary.withValues(alpha: 0.1)),
                  ],
                ),
              ],
            ),
          ),
        ],
        if (e.description != null && e.description!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s12),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Text(e.description!, style: context.text.bodyMedium?.copyWith(fontSize: 13)),
          ),
        ],
        const SizedBox(height: AppSpacing.s12),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(l10n.examPrepLabel, style: context.text.titleSmall)),
                  Text(
                    l10n.percent(fmt.n(prep.round())),
                    style: context.text.titleSmall?.copyWith(color: t.tertiary),
                  ),
                ],
              ),
              Slider(
                value: prep,
                min: 0,
                max: 100,
                divisions: 20,
                label: l10n.percent(fmt.n(prep.round())),
                onChanged: view.readOnly ? null : (v) => setState(() => _prepDraft = v),
                onChangeEnd: view.readOnly
                    ? null
                    : (v) async {
                        await ref.read(activityRepositoryProvider).setExamPrep(view.id, v.round());
                        if (mounted) setState(() => _prepDraft = null);
                      },
              ),
            ],
          ),
        ),
        if (!view.readOnly) ...[
          const SizedBox(height: AppSpacing.s20),
          PrimaryButton(
            label: l10n.actionDelete,
            icon: Icons.delete_outline_rounded,
            variant: AppButtonVariant.destructive,
            onPressed: _delete,
          ),
        ],
      ],
    );
  }
}
