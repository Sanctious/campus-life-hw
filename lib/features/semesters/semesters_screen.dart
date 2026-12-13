import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/pill.dart';
import '../../data/providers.dart';
import '../../domain/models.dart';

final semesterStatsProvider = StreamProvider<List<SemesterStats>>(
  (ref) => ref.watch(semesterRepositoryProvider).watchAllWithStats(),
);

/// Shows SCR_Sup_05 (End Semester confirm) and archives the active semester.
/// Returns true when archived.
Future<bool> confirmAndArchiveSemester(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final ok = await showConfirmDialog(
    context,
    title: l10n.endSemesterTitle,
    message: l10n.endSemesterMessage,
    confirmLabel: l10n.endSemesterConfirm,
    icon: Icons.inventory_2_outlined,
  );
  if (!ok) return false;
  await ref.read(semesterRepositoryProvider).archiveActive();
  if (context.mounted) showAppSnackBar(context, l10n.semesterArchived);
  return true;
}

/// SCR_08_SemesterManagement.
class SemestersScreen extends ConsumerWidget {
  const SemestersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final t = context.tokens;
    final async = ref.watch(semesterStatsProvider);
    return Scaffold(
      body: Column(
        children: [
          AppTopBar(title: l10n.semestersTitle, subtitle: l10n.semestersSubtitle, showBack: true),
          Expanded(
            child: async.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(error: e),
              data: (all) {
                final active = all.where((s) => !s.semester.isArchived).firstOrNull;
                final archived = all.where((s) => s.semester.isArchived).toList();
                return ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 32),
                  children: [
                    if (active != null)
                      AppCard(
                        color: t.primaryContainer,
                        borderColor: t.primary,
                        elevated: false,
                        padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    active.semester.title,
                                    style: context.text.titleSmall?.copyWith(
                                      fontSize: 14,
                                      color: t.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                                Pill(
                                  label: l10n.activeSemesterTag,
                                  foreground: t.onPrimary,
                                  background: t.primary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n.semesterStats(fmt.n(active.courseCount), fmt.n(active.credits)),
                              style: context.text.bodySmall?.copyWith(color: t.onPrimaryContainer),
                            ),
                            Text(
                              '${fmt.dayMonthYear(DateTime.fromMillisecondsSinceEpoch(active.semester.startDate))}'
                              ' – ${fmt.dayMonthYear(DateTime.fromMillisecondsSinceEpoch(active.semester.endDate))}',
                              style: context.text.labelSmall?.copyWith(color: t.onPrimaryContainer),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                SmallActionButton(
                                  label: l10n.endSemester,
                                  icon: Icons.inventory_2_outlined,
                                  foreground: t.primary,
                                  background: t.surface,
                                  border: t.outline,
                                  onPressed: () => confirmAndArchiveSemester(context, ref),
                                ),
                                const SizedBox(width: 8),
                                SmallActionButton(
                                  label: l10n.actionEdit,
                                  icon: Icons.edit_outlined,
                                  foreground: t.onSurfaceVariant,
                                  background: t.surface,
                                  border: t.outline,
                                  onPressed: () => context.push(Routes.semesterEdit(active.semester.id)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    else
                      AppCard(
                        child: EmptyState(
                          compact: true,
                          icon: Icons.event_note_rounded,
                          title: l10n.noActiveSemester,
                          message: l10n.noActiveSemesterMessage,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.s16),
                    Text(l10n.archivedSemesters, style: context.text.titleSmall),
                    const SizedBox(height: AppSpacing.s12),
                    if (archived.isEmpty)
                      Text(l10n.archivedEmpty, style: context.text.bodySmall),
                    for (final s in archived)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                        child: AppCard(
                          radius: AppRadius.md,
                          onTap: () => context.push(Routes.semester(s.semester.id)),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s.semester.title, style: context.text.titleSmall?.copyWith(fontSize: 12)),
                                    const SizedBox(height: 3),
                                    Text(
                                      [
                                        if (s.semester.gpa != null) l10n.gpaValue(fmt.decimal(s.semester.gpa!)),
                                        l10n.creditsCount(fmt.n(s.credits)),
                                        l10n.coursesCount(fmt.n(s.courseCount)),
                                      ].join(' • '),
                                      style: context.text.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.inventory_2_outlined, color: t.onSurfaceVariant, size: 20),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.s8),
                    PrimaryButton(
                      label: l10n.semesterCreate,
                      icon: Icons.add_rounded,
                      onPressed: () async {
                        if (active != null) {
                          final archivedNow = await confirmAndArchiveSemester(context, ref);
                          if (!archivedNow || !context.mounted) return;
                        }
                        context.push(Routes.semesterNew);
                      },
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
