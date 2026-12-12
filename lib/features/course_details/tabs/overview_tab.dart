import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/color_utils.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/sections.dart';
import '../../../data/repositories/read_models.dart';
import '../../../domain/models.dart';
import '../../activities/activity_cards.dart';
import '../../activities/activity_providers.dart';

/// "نمای کلی": course info, weekly sessions and an activity summary.
class OverviewTab extends ConsumerWidget {
  const OverviewTab({super.key, required this.detail});

  final CourseDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final t = context.tokens;
    final c = detail.course;
    final color = ColorUtils.fromHex(c.colorHex);
    final assignments = ref.watch(assignmentsOfCourseProvider(c.id)).valueOrNull ?? const [];
    final projects = ref.watch(projectsOfCourseProvider(c.id)).valueOrNull ?? const [];
    final exams = ref.watch(examsOfCourseProvider(c.id)).valueOrNull ?? const [];
    final now = DateTime.now();
    final nextExam = exams.where((e) => !e.date.isBefore(now)).firstOrNull;
    final done = assignments.where((a) => a.assignment.isCompleted).length;
    final sessions = ReadModelLoader.withConflicts([
      for (final s in detail.sessions) SessionView(session: s, course: c),
    ]);

    Widget infoRow(IconData icon, String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 10),
              Text(label, style: context.text.bodySmall),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: context.text.titleSmall?.copyWith(fontSize: 12),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 96),
      children: [
        AppCard(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 10),
          child: Column(
            children: [
              infoRow(Icons.tag_rounded, l10n.courseCodeLabel, c.code),
              infoRow(Icons.person_rounded, l10n.courseInstructorLabel, c.instructor),
              infoRow(Icons.workspace_premium_rounded, l10n.courseCreditsLabel,
                  l10n.creditsCount(fmt.n(c.credits))),
              if (c.defaultRoom != null && c.defaultRoom!.isNotEmpty)
                infoRow(Icons.meeting_room_rounded, l10n.courseRoomLabel, c.defaultRoom!),
              infoRow(Icons.event_note_rounded, l10n.semesterLabel, detail.semester.title),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                label: l10n.tabAssignments,
                value: l10n.progressOf(fmt.n(done), fmt.n(assignments.length)),
                color: t.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: _StatTile(
                label: l10n.tabProjects,
                value: projects.isEmpty
                    ? fmt.n(0)
                    : l10n.percent(fmt.n((projects
                                .map((p) => p.progress)
                                .reduce((a, b) => a + b) /
                            projects.length *
                            100)
                        .round())),
                color: t.secondary,
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: _StatTile(
                label: l10n.nextExam,
                value: nextExam == null ? '—' : fmt.dayMonth(nextExam.date),
                color: t.tertiary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        SectionHeader(
          title: l10n.weeklySessions,
          actionLabel: detail.readOnly ? null : l10n.sessionAdd,
          onAction: () => context.push(Routes.sessionNew(courseId: c.id)),
        ),
        const SizedBox(height: AppSpacing.s8),
        if (sessions.isEmpty)
          Text(l10n.noSessions, style: context.text.bodySmall)
        else
          for (final s in sessions)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s8),
              child: SessionCard(
                view: s,
                onTap: detail.readOnly ? null : () => context.push(Routes.sessionEdit(s.session.id)),
                showRange: true,
                dayLabel: fmt.weekdayOfIndex(s.session.dayOfWeek),
              ),
            ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppRadius.md,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.text.labelMedium?.copyWith(color: context.tokens.onSurfaceVariant)),
          const SizedBox(height: 3),
          Text(
            value,
            style: context.text.titleSmall?.copyWith(fontSize: 15, color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
