import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/providers.dart';
import '../../activities/activity_cards.dart';
import '../../activities/activity_providers.dart';

/// "آزمون‌ها": midterms, finals and quizzes with countdown and prep %.
class ExamsTab extends ConsumerWidget {
  const ExamsTab({super.key, required this.courseId, required this.readOnly});

  final int courseId;
  final bool readOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final now = ref.watch(nowProvider);
    final async = ref.watch(examsOfCourseProvider(courseId));
    return async.when(
      loading: () => const LoadingView(),
      error: (e, _) => ErrorView(error: e),
      data: (items) {
        if (items.isEmpty) {
          return EmptyState(
            icon: Icons.quiz_outlined,
            title: l10n.examsEmptyTitle,
            message: l10n.examsEmptyMessage,
            actionLabel: readOnly ? null : l10n.examAdd,
            onAction: readOnly ? null : () => context.push(Routes.examNew(courseId: courseId)),
          );
        }
        return ListView.builder(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 96),
          itemCount: items.length,
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s12),
            child: ExamCard(
              view: items[i],
              now: now,
              onTap: () => context.push(Routes.exam(items[i].id)),
            ),
          ),
        );
      },
    );
  }
}
