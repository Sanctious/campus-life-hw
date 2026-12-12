import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/l10n/labels.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/color_utils.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/pill.dart';
import '../../core/widgets/sections.dart';
import '../../data/providers.dart';
import '../../domain/enums.dart';
import '../../domain/models.dart';
import '../../domain/status.dart';
import 'activity_cards.dart';
import 'activity_providers.dart';
import 'assignment_detail_screen.dart';
import 'extend_deadline_sheet.dart';

/// Project details: phases → tasks, per-phase status/progress/extension.
class ProjectDetailScreen extends ConsumerWidget {
  const ProjectDetailScreen({super.key, required int this.projectId}) : phaseId = null;

  /// Opens the project that owns [phaseId] (calendar / reminder links).
  const ProjectDetailScreen.forPhase({super.key, required int this.phaseId}) : projectId = null;

  final int? projectId;
  final int? phaseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (projectId != null) return _ProjectView(projectId: projectId!, highlightPhase: null);
    final resolved = ref.watch(phaseProjectIdProvider(phaseId!));
    return resolved.when(
      loading: () => const Scaffold(body: LoadingView()),
      error: (e, _) => Scaffold(body: ErrorView(error: e)),
      data: (id) => id == null
          ? Scaffold(
              body: Column(children: [
                AppTopBar(title: context.l10n.projectTitle, showBack: true),
                const Expanded(child: NotFoundView()),
              ]),
            )
          : _ProjectView(projectId: id, highlightPhase: phaseId),
    );
  }
}

class _ProjectView extends ConsumerWidget {
  const _ProjectView({required this.projectId, required this.highlightPhase});

  final int projectId;
  final int? highlightPhase;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.deleteConfirmTitle,
      message: l10n.projectDeleteMessage,
      confirmLabel: l10n.actionDelete,
      icon: Icons.delete_outline_rounded,
    );
    if (!ok) return;
    await ref.read(activityRepositoryProvider).deleteProject(projectId);
    if (!context.mounted) return;
    showAppSnackBar(context, l10n.deletedMessage);
    context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final t = context.tokens;
    final now = ref.watch(nowProvider);
    final async = ref.watch(projectProvider(projectId));
    return Scaffold(
      floatingActionButton: async.valueOrNull == null || async.valueOrNull!.readOnly
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.push(Routes.phaseNew(projectId)),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.phaseAdd),
            ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
        data: (view) {
          if (view == null) {
            return Column(children: [
              AppTopBar(title: l10n.projectTitle, showBack: true),
              const Expanded(child: NotFoundView()),
            ]);
          }
          final teal = t.secondary;
          return Column(
            children: [
              AppTopBar(
                title: view.project.title,
                subtitle: view.course.title,
                showBack: true,
                actions: [
                  if (!view.readOnly)
                    PopupMenuButton<String>(
                      tooltip: l10n.actionMore,
                      icon: Icon(Icons.more_vert_rounded, color: t.onSurfaceVariant),
                      onSelected: (v) {
                        if (v == 'edit') context.push(Routes.projectEdit(view.id));
                        if (v == 'delete') _delete(context, ref);
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(value: 'edit', child: Text(l10n.actionEdit)),
                        PopupMenuItem(value: 'delete', child: Text(l10n.actionDelete)),
                      ],
                    ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 96),
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.s16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Pill(
                                label: view.project.isGroup ? l10n.projectGroup : l10n.projectSolo,
                                foreground: t.tertiary,
                                background: ColorUtils.tint(t.tertiary),
                              ),
                              const Spacer(),
                              Text(
                                l10n.percent(fmt.n((view.progress * 100).round())),
                                style: context.text.titleSmall?.copyWith(color: teal),
                              ),
                            ],
                          ),
                          if (view.project.description != null &&
                              view.project.description!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(view.project.description!, style: context.text.bodyMedium?.copyWith(fontSize: 13)),
                          ],
                          const SizedBox(height: 12),
                          ProgressTrack(value: view.progress, color: teal, height: 8),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    SectionHeader(title: l10n.phasesTitle(fmt.n(view.phases.length))),
                    const SizedBox(height: AppSpacing.s8),
                    if (view.phases.isEmpty)
                      EmptyState(
                        compact: true,
                        icon: Icons.account_tree_outlined,
                        title: l10n.phasesEmptyTitle,
                        message: l10n.phasesEmptyMessage,
                      ),
                    for (final p in view.phases)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                        child: PhaseCard(
                          phase: p,
                          now: now,
                          readOnly: view.readOnly,
                          highlighted: p.id == highlightPhase,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One phase with its tasks and actions.
class PhaseCard extends ConsumerStatefulWidget {
  const PhaseCard({
    super.key,
    required this.phase,
    required this.now,
    required this.readOnly,
    this.highlighted = false,
  });

  final PhaseView phase;
  final DateTime now;
  final bool readOnly;
  final bool highlighted;

  @override
  ConsumerState<PhaseCard> createState() => _PhaseCardState();
}

class _PhaseCardState extends ConsumerState<PhaseCard> {
  late bool _expanded = widget.highlighted || !widget.phase.phase.isCompleted;

  Future<void> _addTask() async {
    final l10n = context.l10n;
    final title = await showTextInputDialog(
      context,
      title: l10n.taskAdd,
      hint: l10n.taskHint,
      confirmLabel: l10n.actionAdd,
    );
    if (title != null && title.trim().isNotEmpty) {
      await ref.read(activityRepositoryProvider).addTask(widget.phase.id, title);
    }
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.deleteConfirmTitle,
      message: l10n.phaseDeleteMessage,
      confirmLabel: l10n.actionDelete,
      icon: Icons.delete_outline_rounded,
    );
    if (ok) await ref.read(activityRepositoryProvider).deletePhase(widget.phase.id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final t = context.tokens;
    final p = widget.phase;
    final status = p.statusAt(widget.now);
    final repo = ref.read(activityRepositoryProvider);
    final extended = context.statusColors.extended;
    return AppCard(
      borderColor: widget.highlighted ? t.primary : null,
      padding: const EdgeInsets.all(AppSpacing.s16),
      onTap: () => setState(() => _expanded = !_expanded),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(p.phase.title, style: context.text.titleSmall?.copyWith(fontSize: 14))),
              const SizedBox(width: 8),
              WorkStatusBadge(status: status, extendedDeadline: p.extendedDeadline),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            p.extendedDeadline == null
                ? l10n.deadlineLabel(fmt.dayMonthTime(p.originalDeadline))
                : l10n.deadlineExtendedLabel(
                    fmt.dayMonth(p.originalDeadline), fmt.dayMonthTime(p.extendedDeadline!)),
            style: context.text.bodySmall,
          ),
          const SizedBox(height: 8),
          ProgressTrack(
            value: p.progress,
            color: status == ActivityStatus.overdue ? context.statusColors.overdue.fg : t.secondary,
          ),
          if (_expanded) ...[
            if (p.phase.description != null && p.phase.description!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(p.phase.description!, style: context.text.bodySmall?.copyWith(fontSize: 12)),
            ],
            const SizedBox(height: 8),
            Text(
              l10n.tasksHeader(fmt.n(p.doneCount), fmt.n(p.totalCount)),
              style: context.text.labelMedium,
            ),
            for (final task in p.tasks)
              ChecklistRow(
                title: task.title,
                done: task.isCompleted,
                onChanged: widget.readOnly ? null : (v) => repo.setTaskDone(task, v),
                trailing: widget.readOnly
                    ? null
                    : IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: l10n.actionRemove,
                        icon: Icon(Icons.close_rounded, size: 18, color: t.onSurfaceVariant),
                        onPressed: () => repo.deleteTask(task.id),
                      ),
              ),
            if (p.extensions.isNotEmpty) ...[
              const SizedBox(height: 8),
              ExtensionHistoryCard(extensions: p.extensions),
            ],
            if (!widget.readOnly) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SmallActionButton(
                    label: l10n.taskAdd,
                    icon: Icons.add_rounded,
                    foreground: t.primary,
                    background: t.primaryContainer,
                    onPressed: _addTask,
                  ),
                  SmallActionButton(
                    label: p.phase.isCompleted ? l10n.actionReopen : l10n.actionMarkDone,
                    icon: p.phase.isCompleted ? Icons.replay_rounded : Icons.check_rounded,
                    foreground: context.statusColors.completed.fg,
                    background: context.statusColors.completed.bg,
                    onPressed: () => repo.setPhaseCompleted(p.id, !p.phase.isCompleted),
                  ),
                  if (!p.phase.isCompleted)
                    SmallActionButton(
                      label: l10n.actionExtend,
                      icon: Icons.update_rounded,
                      foreground: extended.fg,
                      background: extended.bg,
                      border: extended.fg.withValues(alpha: 0.3),
                      onPressed: () => showExtendDeadlineSheet(
                        context,
                        type: TargetType.phase,
                        id: p.id,
                        itemTitle: p.phase.title,
                        originalDeadline: p.originalDeadline,
                        currentDeadline: p.deadline,
                      ),
                    ),
                  SmallActionButton(
                    label: l10n.actionEdit,
                    icon: Icons.edit_outlined,
                    foreground: t.onSurfaceVariant,
                    background: t.surfaceVariant,
                    onPressed: () => context.push(Routes.phaseEdit(p.id)),
                  ),
                  SmallActionButton(
                    label: l10n.actionDelete,
                    icon: Icons.delete_outline_rounded,
                    foreground: context.statusColors.overdue.fg,
                    background: context.statusColors.overdue.bg,
                    onPressed: _delete,
                  ),
                ],
              ),
            ],
            const SizedBox(height: 4),
            Text(
              context.reminderLabel(p.phase.reminderMinutes),
              style: context.text.labelSmall,
            ),
          ],
        ],
      ),
    );
  }
}
