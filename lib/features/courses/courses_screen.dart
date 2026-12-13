import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/color_utils.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/inputs.dart';
import '../../core/widgets/pill.dart';
import '../../core/widgets/sections.dart';
import '../../data/providers.dart';
import '../../domain/models.dart';
import 'course_providers.dart';
import 'course_text.dart';

enum _CourseFilter { all, withProject, withExam, today }

/// SCR_02_CoursesList.
class CoursesScreen extends ConsumerStatefulWidget {
  const CoursesScreen({super.key});

  @override
  ConsumerState<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends ConsumerState<CoursesScreen> {
  _CourseFilter _filter = _CourseFilter.all;

  bool _matches(CourseSummary s, int todayIndex) {
    switch (_filter) {
      case _CourseFilter.all:
        return true;
      case _CourseFilter.withProject:
        return s.projectCount > 0;
      case _CourseFilter.withExam:
        return s.upcomingExams > 0;
      case _CourseFilter.today:
        return s.sessions.any((x) => x.dayOfWeek == todayIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final semester = ref.watch(activeSemesterProvider).valueOrNull;
    final summaries = ref.watch(activeCourseSummariesProvider);
    final todayIndex = DateUtilsX.dayIndexOf(ref.watch(todayProvider));
    final list = summaries.valueOrNull ?? const <CourseSummary>[];
    final credits = list.fold<int>(0, (sum, s) => sum + s.course.credits);

    return Scaffold(
      floatingActionButton: semester == null
          ? null
          : FloatingActionButton(
              heroTag: null, // several tabs keep a FAB alive at once
              tooltip: l10n.courseAdd,
              onPressed: () => context.push(Routes.courseNew),
              child: const Icon(Icons.add_rounded),
            ),
      body: Column(
        children: [
          AppTopBar(
            title: l10n.coursesTitle,
            subtitle: semester == null
                ? l10n.noActiveSemester
                : l10n.coursesSubtitle(fmt.n(list.length), fmt.n(credits)),
          ),
          Expanded(
            child: summaries.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(error: e),
              data: (all) {
                if (semester == null) {
                  return EmptyState(
                    icon: Icons.event_note_rounded,
                    title: l10n.noActiveSemester,
                    message: l10n.noActiveSemesterMessage,
                    actionLabel: l10n.semesterCreate,
                    onAction: () => context.push(Routes.semesterNew),
                  );
                }
                final visible = all.where((s) => _matches(s, todayIndex)).toList();
                return ListView.builder(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 96),
                  itemCount: 2 + (visible.isEmpty ? 1 : visible.length),
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                        child: AppSearchBar(
                          hint: l10n.coursesSearchHint,
                          onTap: () => context.push(Routes.search()),
                        ),
                      );
                    }
                    if (i == 1) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                        child: ChipRow(children: [
                          for (final f in _CourseFilter.values)
                            ChipPill(
                              label: _label(context, f),
                              selected: _filter == f,
                              onTap: () => setState(() => _filter = f),
                            ),
                        ]),
                      );
                    }
                    if (visible.isEmpty) {
                      return EmptyState(
                        icon: Icons.menu_book_rounded,
                        title: all.isEmpty ? l10n.coursesEmptyTitle : l10n.searchEmptyTitle,
                        message: all.isEmpty ? l10n.coursesEmptyMessage : l10n.coursesFilterEmpty,
                        actionLabel: all.isEmpty ? l10n.actionGetStarted : null,
                        onAction: all.isEmpty ? () => context.push(Routes.courseNew) : null,
                      );
                    }
                    final s = visible[i - 2];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                      child: CourseCard(
                        summary: s,
                        onTap: () => context.push(Routes.course(s.course.id)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _label(BuildContext context, _CourseFilter f) {
    final l10n = context.l10n;
    switch (f) {
      case _CourseFilter.all:
        return l10n.filterAll;
      case _CourseFilter.withProject:
        return l10n.filterWithProject;
      case _CourseFilter.withExam:
        return l10n.filterWithExam;
      case _CourseFilter.today:
        return l10n.filterToday;
    }
  }
}

/// CourseCard (SCR_02 / Component/Card/Course).
class CourseCard extends StatelessWidget {
  const CourseCard({super.key, required this.summary, this.onTap});

  final CourseSummary summary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final c = summary.course;
    final color = ColorUtils.fromHex(c.colorHex);
    return AppCard(
      onTap: onTap,
      semanticLabel: c.title,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 10),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AccentBar(color: color, height: null),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(c.title, style: context.text.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(
                      '${l10n.instructorLabel(c.instructor)} • ${sessionSummary(context, summary.sessions)}',
                      style: context.text.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      activitySummary(context, summary),
                      style: context.text.labelSmall?.copyWith(color: color),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Center(
              child: Pill(
                label: l10n.creditsCount(fmt.n(c.credits)),
                foreground: color,
                background: ColorUtils.tint(color),
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
