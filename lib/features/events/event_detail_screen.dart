import 'dart:io';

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
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/feedback.dart';
import '../../core/widgets/pill.dart';
import '../../data/providers.dart';
import '../../domain/enums.dart';
import '../../domain/status.dart';
import '../../services/image_store.dart';
import 'event_providers.dart';

/// Event details (composed from AppCard/Pill/buttons; no dedicated design).
class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final int eventId;

  Future<void> _delete(BuildContext context, WidgetRef ref, String? poster) async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.deleteConfirmTitle,
      message: l10n.eventDeleteMessage,
      confirmLabel: l10n.actionDelete,
      icon: Icons.delete_outline_rounded,
    );
    if (!ok) return;
    await ref.read(eventRepositoryProvider).deleteEvent(eventId);
    await ref.read(imageStoreProvider).delete(poster);
    if (!context.mounted) return;
    showAppSnackBar(context, l10n.deletedMessage);
    context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final t = context.tokens;
    final now = ref.watch(nowProvider);
    final async = ref.watch(eventProvider(eventId));
    return Scaffold(
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
        data: (e) {
          if (e == null) {
            return Column(children: [
              AppTopBar(title: l10n.eventTitle, showBack: true),
              const Expanded(child: NotFoundView()),
            ]);
          }
          final category = EventCategory.parse(e.category);
          final date = DateUtilsX.fromMs(e.eventDate);
          final accent = t.warning;

          Widget kv(IconData icon, String k, String v) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 18, color: accent),
                    const SizedBox(width: 10),
                    Text(k, style: context.text.bodySmall),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        v,
                        textAlign: TextAlign.end,
                        style: context.text.titleSmall?.copyWith(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              );

          return Column(
            children: [
              AppTopBar(
                title: e.title,
                subtitle: context.eventCategoryLabel(category),
                showBack: true,
                actions: [
                  IconButton(
                    tooltip: l10n.actionEdit,
                    icon: Icon(Icons.edit_outlined, color: t.primary),
                    onPressed: () => context.push(Routes.eventEdit(e.id)),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 32),
                  children: [
                    if (ImageStore.exists(e.posterPath)) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Image.file(File(e.posterPath!), fit: BoxFit.cover),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s12),
                    ],
                    AppCard(
                      color: ColorUtils.tint(accent, alpha: 0.08),
                      borderColor: accent.withValues(alpha: 0.5),
                      elevated: false,
                      padding: const EdgeInsets.all(AppSpacing.s16),
                      child: Row(
                        children: [
                          IconBox(icon: eventCategoryIcon(category), color: accent, background: t.surface),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(fmt.fullDate(date), style: context.text.titleSmall),
                                Text(l10n.atTime(fmt.time(date)), style: context.text.bodySmall),
                              ],
                            ),
                          ),
                          Pill(
                            label: context.daysLeftLabel(daysUntil(date, now)),
                            foreground: accent,
                            background: t.surface,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    AppCard(
                      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 10),
                      child: Column(
                        children: [
                          kv(Icons.category_outlined, l10n.eventCategoryLabel, context.eventCategoryLabel(category)),
                          kv(Icons.place_outlined, l10n.eventLocationLabel, e.location),
                          if (e.organizer != null)
                            kv(Icons.groups_outlined, l10n.eventOrganizerLabel, e.organizer!),
                          kv(Icons.notifications_active_outlined, l10n.reminderLabel,
                              context.reminderLabel(e.reminderMinutes)),
                        ],
                      ),
                    ),
                    if (e.description != null && e.description!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s12),
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.s16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.descriptionLabel, style: context.text.titleSmall),
                            const SizedBox(height: 6),
                            Text(e.description!, style: context.text.bodyMedium?.copyWith(fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.s20),
                    PrimaryButton(
                      label: l10n.actionDelete,
                      icon: Icons.delete_outline_rounded,
                      variant: AppButtonVariant.destructive,
                      onPressed: () => _delete(context, ref, e.posterPath),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
