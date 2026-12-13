import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/l10n/labels.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/sections.dart';
import '../../data/providers.dart';
import '../../domain/enums.dart';
import '../../domain/models.dart';
import '../../domain/status.dart';

final remindersProvider = StreamProvider<List<ReminderView>>(
  (ref) => ref.watch(overviewRepositoryProvider).watchReminders(),
);

/// Reminders firing in the next 24 h (bell badge on the dashboard).
final upcomingReminderCountProvider = Provider<int>((ref) {
  final now = ref.watch(nowProvider);
  final list = ref.watch(remindersProvider).valueOrNull ?? const <ReminderView>[];
  final horizon = now.add(const Duration(hours: 24));
  return list.where((r) => r.fireAt.isAfter(now) && r.fireAt.isBefore(horizon)).length;
});

/// SCR_07_Notifications: upcoming and fired local reminders.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(reminderSyncProvider).markFired());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.tokens;
    final now = ref.watch(nowProvider);
    final enabled = ref.watch(settingsProvider.select((s) => s.notificationsEnabled));
    final async = ref.watch(remindersProvider);
    return Scaffold(
      body: Column(
        children: [
          AppTopBar(
            title: l10n.notificationsTitle,
            subtitle: l10n.notificationsSubtitle,
            showBack: true,
          ),
          Expanded(
            child: async.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(error: e),
              data: (list) {
                final upcoming = list.where((r) => r.fireAt.isAfter(now)).toList();
                final fired = list.where((r) => !r.fireAt.isAfter(now)).toList().reversed.toList();
                return ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 32),
                  children: [
                    if (!enabled)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                        child: AppCard(
                          color: context.statusColors.extended.bg,
                          borderColor: context.statusColors.extended.fg.withValues(alpha: 0.3),
                          elevated: false,
                          onTap: () => context.go(Routes.profile),
                          child: Row(
                            children: [
                              Icon(Icons.notifications_off_outlined, color: context.statusColors.extended.fg),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  l10n.notificationsDisabledBanner,
                                  style: context.text.bodySmall?.copyWith(
                                    color: context.statusColors.extended.fg,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (list.isEmpty)
                      EmptyState(
                        icon: Icons.notifications_none_rounded,
                        title: l10n.notificationsEmptyTitle,
                        message: l10n.notificationsEmptyMessage,
                      ),
                    if (upcoming.isNotEmpty) ...[
                      GroupLabel(l10n.notificationsUpcoming),
                      const SizedBox(height: AppSpacing.s8),
                      for (final r in upcoming) _ReminderCard(view: r, now: now),
                    ],
                    if (fired.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s8),
                      GroupLabel(l10n.notificationsPast),
                      const SizedBox(height: AppSpacing.s8),
                      for (final r in fired) _ReminderCard(view: r, now: now),
                    ],
                    if (list.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.s8),
                        child: Text(
                          l10n.notificationsFootnote,
                          style: context.text.bodySmall?.copyWith(color: t.onSurfaceVariant),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({required this.view, required this.now});

  final ReminderView view;
  final DateTime now;

  (IconData, Color) _style(BuildContext context) {
    final t = context.tokens;
    switch (view.type) {
      case TargetType.assignment:
        return (Icons.assignment_late_outlined, t.warning);
      case TargetType.phase:
        return (Icons.account_tree_outlined, t.secondary);
      case TargetType.exam:
        return (Icons.quiz_outlined, t.tertiary);
      case TargetType.event:
        return (Icons.celebration_outlined, t.primary);
      case TargetType.course:
        return (Icons.class_outlined, t.primary);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final (icon, color) = _style(context);
    final fired = !view.fireAt.isAfter(now);
    final chip = fired ? l10n.reminderFired : context.daysLeftLabel(daysUntil(view.targetTime, now));
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: AppCard(
        onTap: () => context.push(Routes.forTarget(view.type, view.reminder.targetId)),
        padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
        child: Row(
          children: [
            IconBox(icon: icon, color: color, size: 36, iconSize: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    view.title,
                    style: context.text.titleSmall?.copyWith(fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    view.subtitle,
                    style: context.text.labelSmall?.copyWith(fontWeight: FontWeight.w400),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    l10n.reminderAt(fmt.dayMonthTime(view.fireAt)),
                    style: context.text.labelSmall?.copyWith(fontWeight: FontWeight.w400),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              chip,
              style: context.text.labelSmall?.copyWith(color: fired ? context.tokens.success : color),
            ),
          ],
        ),
      ),
    );
  }
}
