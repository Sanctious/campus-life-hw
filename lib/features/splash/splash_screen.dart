import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n/l10n_ext.dart';
import '../../core/router/app_router.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/feedback.dart';
import '../../data/providers.dart';
import '../lock/lock_controller.dart';

/// Opens the DB (first launch seeds demo data), initialises notifications and
/// re-syncs reminders, keeping the splash on screen for a minimum time.
final bootstrapProvider = FutureProvider<void>((ref) async {
  final started = DateTime.now();
  final db = ref.read(databaseProvider);
  await db.customSelect('SELECT 1').get();
  final notifications = ref.read(notificationServiceProvider);
  await notifications.init();
  final settings = ref.read(settingsProvider);
  if (settings.onboardingDone && settings.notificationsEnabled) {
    // Android 13+: no-op when already granted, a system prompt otherwise.
    await notifications.requestPermission();
  }
  final sync = ref.read(reminderSyncProvider);
  await sync.purgeOrphans();
  await sync.resyncAll();
  final elapsed = DateTime.now().difference(started);
  if (elapsed < AppDefaults.splashMinimum) {
    await Future<void>.delayed(AppDefaults.splashMinimum - elapsed);
  }
});

/// SCR_Sup_00_Splash.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    ref.listen<AsyncValue<void>>(bootstrapProvider, (_, next) {
      if (next is AsyncData<void>) {
        ref.read(bootedProvider.notifier).state = true;
        final payload = ref.read(notificationServiceProvider).launchPayload;
        if (payload != null) {
          ref.read(notificationServiceProvider).launchPayload = null;
          final route = Routes.forPayload(payload);
          if (route != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ref.read(routerProvider).push(route);
            });
          }
        }
      }
    });
    final boot = ref.watch(bootstrapProvider);

    return Scaffold(
      backgroundColor: t.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(32, 40, 32, 56),
          // Full width: otherwise the column shrinks to its widest child and
          // sits at the start edge instead of centring on the screen.
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                Text(
                  l10n.splashVersion,
                  style: context.text.labelMedium?.copyWith(
                    fontFamily: AppFonts.latin,
                    color: t.disabled,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Container(
                  width: 148,
                  height: 148,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: t.surface,
                    borderRadius: BorderRadius.circular(AppRadius.xxl * 1.5),
                    border: Border.all(color: t.outlineVariant),
                  ),
                  child: Image.asset('assets/images/logo.png', fit: BoxFit.contain),
                ),
                const SizedBox(height: AppSpacing.s16),
                Text(l10n.appBrandName, style: context.text.displayMedium),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  l10n.brandLatin,
                  style: context.text.labelLarge?.copyWith(
                    fontFamily: AppFonts.latin,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: t.primary,
                  ),
                ),
                const Spacer(),
                if (boot.hasError)
                  ErrorView(error: boot.error!)
                else ...[
                  SizedBox(
                    width: 180,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                      child: LinearProgressIndicator(
                        minHeight: 5,
                        color: t.primary,
                        backgroundColor: t.surfaceContainerHighest,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  Text(l10n.splashLoading, style: context.text.bodySmall?.copyWith(fontSize: 12)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
