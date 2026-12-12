import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/providers.dart';
import '../../../domain/enums.dart';
import '../../../domain/models.dart';
import '../../activities/activity_cards.dart';
import '../../activities/activity_providers.dart';
import '../../activities/extend_deadline_sheet.dart';

/// "تمرین‌ها": checklist cards with progress, complete/reopen and extend.
class AssignmentsTab extends ConsumerWidget {
  const AssignmentsTab({super.key, required this.courseId, required this.readOnly});

  final int courseId;
  final bool readOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final now = ref.watch(nowProvider);
    final async = ref.watch(assignmentsOfCourseProvider(courseId));
    return async.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(error: e),
      data: (items) {
        if (items.isEmpty) {
          return EmptyState(
            icon: Icons.assignment_outlined,
            title: l10n.assignmentsEmptyTitle,
            message: l10n.assignmentsEmptyMessage,
            actionLabel: readOnly ? null : l10n.assignmentAdd,
            onAction: readOnly ? null : () => context.push(Routes.assignmentNew(courseId: courseId)),
          );
        }
        // Unfinished first (by deadline), completed last.
        final sorted = [...items]..sort((a, b) {
            if (a.assignment.isCompleted != b.assignment.isCompleted) {
              return a.assignment.isCompleted ? 1 : -1;
            }
            return a.deadline.compareTo(b.deadline);
          });
        return ListView.builder(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 96),
          itemCount: sorted.length,
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s12),
            child: AssignmentCardActions(view: sorted[i], now: now),
          ),
        );
      },
    );
  }
}

/// [AssignmentFullCard] wired to the repository (used by the tab and search).
class AssignmentCardActions extends ConsumerWidget {
  const AssignmentCardActions({super.key, required this.view, required this.now});

  final AssignmentView view;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(activityRepositoryProvider);
    final l10n = context.l10n;
    return AssignmentFullCard(
      view: view,
      now: now,
      onOpen: () => context.push(Routes.assignment(view.id)),
      onToggleItem: (i, done) => repo.setChecklistItemDone(view.checklist[i], done),
      onToggleComplete: () async {
        final completed = !view.assignment.isCompleted;
        await repo.setAssignmentCompleted(view.id, completed);
        if (!context.mounted) return;
        showAppSnackBar(
          context,
          completed ? l10n.assignmentCompletedMessage : l10n.assignmentReopenedMessage,
          actionLabel: l10n.actionUndo,
          onAction: () => repo.setAssignmentCompleted(view.id, !completed),
        );
      },
      onExtend: () => showExtendDeadlineSheet(
        context,
        type: TargetType.assignment,
        id: view.id,
        itemTitle: view.assignment.title,
        originalDeadline: view.originalDeadline,
        currentDeadline: view.deadline,
      ),
    );
  }
}
