import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/feedback.dart';
import '../../activities/activity_cards.dart';
import '../../activities/activity_providers.dart';

/// "پروژه‌ها": multi-phase projects with aggregate progress.
class ProjectsTab extends ConsumerWidget {
  const ProjectsTab({super.key, required this.courseId, required this.readOnly});

  final int courseId;
  final bool readOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(projectsOfCourseProvider(courseId));
    return async.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(error: e),
      data: (items) {
        if (items.isEmpty) {
          return EmptyState(
            icon: Icons.account_tree_outlined,
            title: l10n.projectsEmptyTitle,
            message: l10n.projectsEmptyMessage,
            actionLabel: readOnly ? null : l10n.projectAdd,
            onAction: readOnly ? null : () => context.push(Routes.projectNew(courseId: courseId)),
          );
        }
        return ListView.builder(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 96),
          itemCount: items.length,
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s12),
            child: ProjectCard(
              view: items[i],
              onTap: () => context.push(Routes.project(items[i].id)),
            ),
          ),
        );
      },
    );
  }
}
