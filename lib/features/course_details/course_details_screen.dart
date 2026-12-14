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
import '../../core/widgets/sections.dart';
import '../../data/providers.dart';
import '../../domain/models.dart';
import '../courses/course_providers.dart';
import 'tabs/assignments_tab.dart';
import 'tabs/exams_tab.dart';
import 'tabs/overview_tab.dart';
import 'tabs/projects_tab.dart';

/// SCR_03_CourseDetails: Overview · Assignments · Projects · Exams & Quizzes.
class CourseDetailsScreen extends ConsumerStatefulWidget {
  const CourseDetailsScreen({super.key, required this.courseId, this.initialTab = 0});

  final int courseId;
  final int initialTab;

  @override
  ConsumerState<CourseDetailsScreen> createState() => _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends ConsumerState<CourseDetailsScreen> {
  late int _tab = widget.initialTab.clamp(0, 3).toInt();

  /// The route can be re-entered with another `?tab=` (e.g. a notification
  /// tap while this course is open) — follow it instead of keeping the old tab.
  @override
  void didUpdateWidget(CourseDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab) {
      _tab = widget.initialTab.clamp(0, 3).toInt();
    }
  }

  void _add(CourseDetail d) {
    switch (_tab) {
      case 0:
        context.push(Routes.sessionNew(courseId: d.course.id));
      case 1:
        context.push(Routes.assignmentNew(courseId: d.course.id));
      case 2:
        context.push(Routes.projectNew(courseId: d.course.id));
      default:
        context.push(Routes.examNew(courseId: d.course.id));
    }
  }

  Future<void> _delete(CourseDetail d) async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.courseDeleteTitle,
      message: l10n.courseDeleteMessage,
      confirmLabel: l10n.actionDelete,
      icon: Icons.delete_outline_rounded,
    );
    if (!ok) return;
    await ref.read(courseRepositoryProvider).deleteCourse(d.course.id);
    if (!mounted) return;
    showAppSnackBar(context, l10n.deletedMessage);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(courseDetailProvider(widget.courseId));
    return async.when(
      loading: () => const Scaffold(body: LoadingView()),
      error: (e, _) => Scaffold(body: ErrorView(error: e)),
      data: (detail) {
        if (detail == null) {
          return Scaffold(
            body: Column(children: [
              AppTopBar(title: l10n.courseDetailsTitle, showBack: true),
              const Expanded(child: NotFoundView()),
            ]),
          );
        }
        final c = detail.course;
        final t = context.tokens;
        final tabs = [l10n.tabOverview, l10n.tabAssignments, l10n.tabProjects, l10n.tabExams];
        final addLabels = [l10n.sessionAdd, l10n.assignmentAdd, l10n.projectAdd, l10n.examAdd];
        return Scaffold(
          floatingActionButton: detail.readOnly
              ? null
              : FloatingActionButton(
                  tooltip: addLabels[_tab],
                  onPressed: () => _add(detail),
                  child: const Icon(Icons.add_rounded),
                ),
          body: Column(
            children: [
              AppTopBar(
                title: c.title,
                subtitle: l10n.courseCodeInstructor(c.code, c.instructor),
                showBack: true,
                actions: [
                  if (!detail.readOnly)
                    PopupMenuButton<String>(
                      tooltip: l10n.actionMore,
                      icon: Icon(Icons.more_vert_rounded, color: t.onSurfaceVariant),
                      onSelected: (v) {
                        if (v == 'edit') context.push(Routes.courseEdit(c.id));
                        if (v == 'delete') _delete(detail);
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(value: 'edit', child: Text(l10n.actionEdit)),
                        PopupMenuItem(value: 'delete', child: Text(l10n.actionDelete)),
                      ],
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (detail.readOnly)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                        child: Pill(
                          icon: Icons.inventory_2_outlined,
                          label: l10n.archivedReadOnly(detail.semester.title),
                          foreground: t.onSurfaceVariant,
                          background: t.surfaceVariant,
                        ),
                      ),
                    SegmentedTabs(
                      labels: tabs,
                      selectedIndex: _tab,
                      onChanged: (i) => setState(() => _tab = i),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: [
                    OverviewTab(detail: detail),
                    AssignmentsTab(courseId: c.id, readOnly: detail.readOnly),
                    ProjectsTab(courseId: c.id, readOnly: detail.readOnly),
                    ExamsTab(courseId: c.id, readOnly: detail.readOnly),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
