import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/l10n/labels.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/inputs.dart';
import '../../core/widgets/sections.dart';
import '../../data/db/app_database.dart';
import '../../data/providers.dart';
import '../../domain/enums.dart';
import '../../domain/models.dart';
import 'activity_cards.dart';
import 'activity_providers.dart';
import 'extend_deadline_sheet.dart';

/// Assignment details (opened from course details, calendar, search,
/// dashboard and notifications).
class AssignmentDetailScreen extends ConsumerWidget {
  const AssignmentDetailScreen({super.key, required this.assignmentId});

  final int assignmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(assignmentProvider(assignmentId));
    final now = ref.watch(nowProvider);
    return Scaffold(
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
        data: (view) {
          if (view == null) {
            return Column(children: [
              AppTopBar(title: l10n.assignmentTitle, showBack: true),
              const Expanded(child: NotFoundView()),
            ]);
          }
          return Column(
            children: [
              AppTopBar(
                title: view.assignment.title,
                subtitle: view.course.title,
                showBack: true,
                actions: [
                  if (!view.readOnly)
                    IconButton(
                      tooltip: l10n.actionEdit,
                      icon: Icon(Icons.edit_outlined, color: context.tokens.primary),
                      onPressed: () => context.push(Routes.assignmentEdit(view.id)),
                    ),
                ],
              ),
              Expanded(child: _AssignmentBody(view: view, now: now)),
            ],
          );
        },
      ),
    );
  }
}

class _AssignmentBody extends ConsumerStatefulWidget {
  const _AssignmentBody({required this.view, required this.now});

  final AssignmentView view;
  final DateTime now;

  @override
  ConsumerState<_AssignmentBody> createState() => _AssignmentBodyState();
}

class _AssignmentBodyState extends ConsumerState<_AssignmentBody> {
  final _newItem = TextEditingController();

  @override
  void dispose() {
    _newItem.dispose();
    super.dispose();
  }

  Future<void> _addItem() async {
    final text = _newItem.text.trim();
    if (text.isEmpty) return;
    await ref.read(activityRepositoryProvider).addChecklistItem(widget.view.id, text);
    if (mounted) _newItem.clear();
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.deleteConfirmTitle,
      message: l10n.assignmentDeleteMessage,
      confirmLabel: l10n.actionDelete,
      icon: Icons.delete_outline_rounded,
    );
    if (!ok) return;
    await ref.read(activityRepositoryProvider).deleteAssignment(widget.view.id);
    if (!mounted) return;
    showAppSnackBar(context, l10n.deletedMessage);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final l10n = context.l10n;
    final fmt = context.fmt;
    final t = context.tokens;
    final repo = ref.read(activityRepositoryProvider);
    final status = view.statusAt(widget.now);
    final extended = context.statusColors.extended;
    final a = view.assignment;

    Widget kv(String k, String v, {Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Text(k, style: context.text.bodySmall),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  v,
                  textAlign: TextAlign.end,
                  style: context.text.titleSmall?.copyWith(fontSize: 12, color: color),
                ),
              ),
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 32),
      children: [
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(l10n.statusLabel, style: context.text.titleSmall)),
                  WorkStatusBadge(status: status, extendedDeadline: view.extendedDeadline),
                ],
              ),
              const SizedBox(height: 8),
              kv(l10n.officialDeadlineLabel, fmt.dayMonthYearTime(view.originalDeadline)),
              if (view.extendedDeadline != null)
                kv(l10n.extendedDeadlineLabel, fmt.dayMonthYearTime(view.extendedDeadline!),
                    color: extended.fg),
              if (a.assignedDate != null)
                kv(l10n.assignedDateLabel, fmt.dayMonthYear(DateUtilsX.fromMs(a.assignedDate!))),
              kv(l10n.reminderLabel, context.reminderLabel(a.reminderMinutes)),
              kv(l10n.timeLeftLabel, context.daysLeftLabel(DateUtilsX.daysBetween(widget.now, view.deadline))),
              const SizedBox(height: 8),
              ProgressTrack(value: view.progress, height: 8),
            ],
          ),
        ),
        if (a.description != null && a.description!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s12),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.descriptionLabel, style: context.text.titleSmall),
                const SizedBox(height: 6),
                Text(a.description!, style: context.text.bodyMedium?.copyWith(fontSize: 13)),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.s12),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.checklistHeader(fmt.n(view.doneCount), fmt.n(view.totalCount)),
                style: context.text.titleSmall,
              ),
              const SizedBox(height: 6),
              if (view.checklist.isEmpty)
                Text(l10n.checklistEmpty, style: context.text.bodySmall),
              for (final ChecklistItem item in view.checklist)
                ChecklistRow(
                  title: item.title,
                  done: item.isDone,
                  onChanged: view.readOnly ? null : (v) => repo.setChecklistItemDone(item, v),
                  trailing: view.readOnly
                      ? null
                      : IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: l10n.actionRemove,
                          icon: Icon(Icons.close_rounded, size: 18, color: t.onSurfaceVariant),
                          onPressed: () => repo.deleteChecklistItem(item.id),
                        ),
                ),
              if (!view.readOnly) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _newItem,
                        hint: l10n.checklistItemHint,
                        textInputAction: TextInputAction.done,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: l10n.checklistAdd,
                      onPressed: _addItem,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (view.extensions.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s12),
          ExtensionHistoryCard(extensions: view.extensions),
        ],
        if (!view.readOnly) ...[
          const SizedBox(height: AppSpacing.s20),
          PrimaryButton(
            label: a.isCompleted ? l10n.actionReopen : l10n.actionMarkDone,
            icon: a.isCompleted ? Icons.replay_rounded : Icons.check_rounded,
            variant: a.isCompleted ? AppButtonVariant.outline : AppButtonVariant.primary,
            onPressed: () async {
              await repo.setAssignmentCompleted(view.id, !a.isCompleted);
              if (!context.mounted) return;
              showAppSnackBar(
                context,
                a.isCompleted ? l10n.assignmentReopenedMessage : l10n.assignmentCompletedMessage,
              );
            },
          ),
          if (!a.isCompleted) ...[
            const SizedBox(height: AppSpacing.s12),
            PrimaryButton(
              label: l10n.actionExtend,
              icon: Icons.update_rounded,
              variant: AppButtonVariant.warning,
              onPressed: () => showExtendDeadlineSheet(
                context,
                type: TargetType.assignment,
                id: view.id,
                itemTitle: a.title,
                originalDeadline: view.originalDeadline,
                currentDeadline: view.deadline,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.s12),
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

/// Full extension history (deadline_extensions table).
class ExtensionHistoryCard extends StatelessWidget {
  const ExtensionHistoryCard({super.key, required this.extensions});

  final List<DeadlineExtension> extensions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final extended = context.statusColors.extended;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.extensionHistory, style: context.text.titleSmall),
          const SizedBox(height: 8),
          for (final x in extensions.reversed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.update_rounded, size: 18, color: extended.fg),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.extensionFromTo(
                            fmt.dayMonthTime(DateUtilsX.fromMs(x.previousDeadline)),
                            fmt.dayMonthTime(DateUtilsX.fromMs(x.newDeadline)),
                          ),
                          style: context.text.labelMedium?.copyWith(color: extended.fg),
                        ),
                        if (x.reason != null)
                          Text(x.reason!, style: context.text.bodySmall),
                        Text(
                          l10n.recordedOn(fmt.dayMonthYear(DateUtilsX.fromMs(x.createdAt))),
                          style: context.text.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
