import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/l10n/labels.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/color_utils.dart';
import '../../core/utils/date_utils.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/sections.dart';
import '../../data/providers.dart';
import '../../domain/enums.dart';
import '../../domain/models.dart';
import '../../domain/status.dart';
import '../activities/activity_cards.dart';
import '../notifications/notifications_screen.dart';

final dashboardProvider = StreamProvider<DashboardData>((ref) {
  final today = ref.watch(todayProvider);
  return ref.watch(overviewRepositoryProvider).watchDashboard(today);
});

/// SCR_01_Dashboard (RTL) / SCR_11_Dashboard_LTR.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final async = ref.watch(dashboardProvider);
    final now = ref.watch(nowProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: null, // several tabs keep a FAB alive at once
        tooltip: l10n.quickAddTitle,
        onPressed: () => showQuickAddSheet(context),
        child: const Icon(Icons.add_rounded),
      ),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
        data: (data) => Column(
          children: [
            _Header(data: data, now: now),
            Expanded(child: _Body(data: data, now: now)),
          ],
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.data, required this.now});

  final DashboardData data;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final fmt = context.fmt;
    final name = data.profile?.name ?? '';
    final pending = ref.watch(upcomingReminderCountProvider);
    final dateLine = data.semester == null
        ? fmt.fullDate(now)
        : '${fmt.fullDate(now)} • ${data.semester!.title}';
    return Material(
      color: t.surface,
      child: Column(
        children: [
          Container(height: MediaQuery.paddingOf(context).top, color: t.background),
          Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.outlineVariant))),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name.isEmpty ? l10n.greetingAnonymous : l10n.greeting(name),
                        style: context.text.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dateLine,
                        style: context.text.bodySmall?.copyWith(fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                RoundIconButton(
                  icon: Icons.search_rounded,
                  tooltip: l10n.searchTitle,
                  onPressed: () => context.push(Routes.search()),
                ),
                const SizedBox(width: 8),
                RoundIconButton(
                  icon: Icons.notifications_none_rounded,
                  tooltip: l10n.notificationsTitle,
                  badge: pending > 0,
                  onPressed: () => context.push(Routes.notifications),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.data, required this.now});

  final DashboardData data;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final t = context.tokens;

    if (data.isEmpty) {
      return EmptyState(
        icon: Icons.school_rounded,
        title: l10n.welcomeTitle,
        message: data.semester == null ? l10n.noActiveSemesterMessage : l10n.dashboardEmptyMessage,
        actionLabel: l10n.actionGetStarted,
        onAction: () => context.push(data.semester == null ? Routes.semesterNew : Routes.courseNew),
      );
    }

    final nowMinutes = now.hour * 60 + now.minute;
    final work = data.upcomingWork.take(3).toList();
    final gpa = data.semester?.gpa;

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 96),
      children: [
        Row(
          children: [
            Expanded(
              child: _KpiTile(
                label: l10n.kpiGpa,
                value: gpa == null ? '—' : fmt.decimal(gpa),
                color: t.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: _KpiTile(
                label: l10n.kpiCredits,
                value: l10n.creditsCount(fmt.n(data.totalCredits)),
                color: t.secondary,
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: _KpiTile(
                label: l10n.kpiActiveAssignments,
                value: l10n.assignmentsCount(fmt.n(data.activeAssignments)),
                color: t.tertiary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s20),
        SectionHeader(
          title: l10n.todayClasses(fmt.n(data.todaySessions.length)),
          actionLabel: l10n.viewSchedule,
          onAction: () => context.go(Routes.timetable),
        ),
        const SizedBox(height: AppSpacing.s12),
        if (data.todaySessions.isEmpty)
          AppCard(
            child: EmptyState(
              compact: true,
              icon: Icons.free_breakfast_outlined,
              title: l10n.noClassesTodayTitle,
              message: l10n.noClassesTodayMessage,
            ),
          )
        else
          for (final s in data.todaySessions)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s12),
              child: SessionCard(
                view: s,
                showRange: false,
                live: nowMinutes >= s.startMinutes && nowMinutes < s.endMinutes,
                onTap: () => context.push(Routes.course(s.course.id)),
              ),
            ),
        const SizedBox(height: AppSpacing.s8),
        SectionHeader(
          title: l10n.upcomingDeadlines,
          actionLabel: l10n.allAssignments,
          onAction: () => context.push(Routes.search(type: SearchItemType.assignment)),
        ),
        const SizedBox(height: AppSpacing.s12),
        if (work.isEmpty)
          AppCard(
            child: EmptyState(
              compact: true,
              icon: Icons.task_alt_rounded,
              title: l10n.noDeadlinesTitle,
              message: l10n.noDeadlinesMessage,
            ),
          )
        else
          for (final w in work)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s12),
              child: WorkItemCard(
                item: w,
                now: now,
                onTap: () => context.push(
                  w.isAssignment ? Routes.assignment(w.assignment!.id) : Routes.project(w.project!.id),
                ),
              ),
            ),
        if (data.nextExam != null) ...[
          const SizedBox(height: AppSpacing.s4),
          _AlertCard(
            icon: Icons.quiz_rounded,
            color: t.tertiary,
            title: l10n.examAlertTitle(
              data.nextExam!.exam.title,
              context.daysLeftLabel(daysUntil(data.nextExam!.date, now)),
            ),
            subtitle: [
              fmt.weekdayDayMonth(data.nextExam!.date),
              fmt.time(data.nextExam!.date),
              data.nextExam!.exam.classroom,
            ].join(' • '),
            onTap: () => context.push(Routes.exam(data.nextExam!.id)),
          ),
        ],
        if (data.nextEvent != null) ...[
          const SizedBox(height: AppSpacing.s12),
          _AlertCard(
            icon: Icons.celebration_rounded,
            color: t.warning,
            title: l10n.eventAlertTitle(
              data.nextEvent!.title,
              context.daysLeftLabel(daysUntil(DateUtilsX.fromMs(data.nextEvent!.eventDate), now)),
            ),
            subtitle:
                '${fmt.dayMonthTime(DateUtilsX.fromMs(data.nextEvent!.eventDate))} • ${data.nextEvent!.location}',
            onTap: () => context.push(Routes.event(data.nextEvent!.id)),
          ),
        ],
      ],
    );
  }
}

/// KPI tile (KPIRow in SCR_01).
class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.label, required this.value, required this.color});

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
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.labelMedium?.copyWith(color: context.tokens.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: context.text.titleSmall?.copyWith(fontSize: 15, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// ExamAlertCard (SCR_01): tinted card with icon, title and meta.
class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strong = Color.lerp(color, context.tokens.onSurface, context.isDark ? 0.0 : 0.25)!;
    return AppCard(
      onTap: onTap,
      color: ColorUtils.tint(color, alpha: 0.08),
      borderColor: color,
      elevated: false,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 10),
      child: Row(
        children: [
          Icon(icon, color: strong, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.titleSmall?.copyWith(color: strong)),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: context.text.bodySmall?.copyWith(color: strong),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Quick-add shortcuts (Overview §3.1 "میانبرهایی برای ثبت سریع").
Future<void> showQuickAddSheet(BuildContext context) async {
  final l10n = context.l10n;
  final options = <(String, IconData, String)>[
    (l10n.assignmentAdd, Icons.post_add_rounded, Routes.assignmentNew()),
    (l10n.examAdd, Icons.quiz_rounded, Routes.examNew()),
    (l10n.eventAdd, Icons.celebration_rounded, Routes.eventNew()),
    (l10n.sessionAdd, Icons.schedule_rounded, Routes.sessionNew()),
    (l10n.courseAdd, Icons.menu_book_rounded, Routes.courseNew),
    (l10n.projectAdd, Icons.account_tree_rounded, Routes.projectNew()),
  ];
  final route = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      final t = ctx.tokens;
      return SheetScaffold(
        title: l10n.quickAddTitle,
        child: GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppSpacing.s12,
          crossAxisSpacing: AppSpacing.s12,
          childAspectRatio: 0.95,
          children: [
            for (final o in options)
              AppCard(
                elevated: false,
                color: t.surfaceContainerLow,
                radius: AppRadius.md,
                padding: const EdgeInsets.all(8),
                onTap: () => Navigator.of(ctx).pop(o.$3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconBox(icon: o.$2, background: t.primaryContainer, size: 44),
                    const SizedBox(height: 8),
                    Text(
                      o.$1,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ctx.text.labelMedium,
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );
  if (route != null && context.mounted) await context.push(route);
}
