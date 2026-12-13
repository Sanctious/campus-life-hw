import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/pill.dart';
import '../../data/db/app_database.dart';
import '../../data/providers.dart';
import '../courses/course_providers.dart';
import '../courses/courses_screen.dart';

/// Browse an archived semester read-only (its courses open in read-only mode).
class ArchivedSemesterScreen extends ConsumerWidget {
  const ArchivedSemesterScreen({super.key, required this.semesterId});

  final int semesterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final t = context.tokens;
    final semester = ref.watch(_semesterProvider(semesterId)).valueOrNull;
    final courses = ref.watch(courseSummariesProvider(semesterId));
    return Scaffold(
      body: Column(
        children: [
          AppTopBar(
            title: semester?.title ?? l10n.semestersTitle,
            subtitle: l10n.archivedReadOnlyShort,
            showBack: true,
          ),
          Expanded(
            child: courses.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(error: e),
              data: (list) => ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 32),
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Pill(
                        icon: Icons.inventory_2_outlined,
                        label: l10n.archivedReadOnlyShort,
                        foreground: t.onSurfaceVariant,
                        background: t.surfaceVariant,
                      ),
                      if (semester?.gpa != null)
                        Pill(
                          label: l10n.gpaValue(fmt.decimal(semester!.gpa!)),
                          foreground: t.primary,
                          background: t.primaryContainer,
                        ),
                      Pill(
                        label: l10n.coursesCount(fmt.n(list.length)),
                        foreground: t.secondary,
                        background: t.secondary.withValues(alpha: 0.1),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  if (list.isEmpty)
                    EmptyState(
                      compact: true,
                      icon: Icons.menu_book_rounded,
                      title: l10n.coursesEmptyTitle,
                      message: l10n.archivedNoCourses,
                    ),
                  for (final s in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                      child: CourseCard(
                        summary: s,
                        onTap: () => context.push(Routes.course(s.course.id)),
                      ),
                    ),
                  Text(
                    l10n.archivedFootnote,
                    style: context.text.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final _semesterProvider = StreamProvider.family<Semester?, int>(
  (ref, id) => ref.watch(semesterRepositoryProvider).watchById(id),
);
