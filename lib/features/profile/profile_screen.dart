import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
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
import '../../services/image_store.dart';
import '../../services/lock_service.dart';
import '../lock/lock_controller.dart';
import '../lock/pin_pad.dart';
import 'profile_providers.dart';

/// SCR_06_Profile: student card + settings (theme, semesters, language,
/// data, notifications, default reminder, first day of week, lock).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _toggleNotifications(BuildContext context, WidgetRef ref, bool on) async {
    final l10n = context.l10n;
    final controller = ref.read(settingsProvider.notifier);
    final sync = ref.read(reminderSyncProvider);
    if (on) {
      final granted = await ref.read(notificationServiceProvider).requestPermission();
      if (!granted) {
        if (context.mounted) showAppSnackBar(context, l10n.notificationsPermissionDenied);
        return;
      }
      await controller.setNotificationsEnabled(true);
      await sync.resyncAll();
    } else {
      await controller.setNotificationsEnabled(false);
      await sync.cancelAll();
    }
  }

  Future<void> _pickLanguage(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final current = ref.read(settingsProvider).languageCode;
    final code = await showOptionsSheet<String>(
      context,
      title: l10n.settingsLanguage,
      selected: current,
      options: [('fa', l10n.languagePersianLong), ('en', l10n.languageEnglishLong)],
    );
    if (code == null || code == current) return;
    await ref.read(settingsProvider.notifier).setLanguage(code);
    // Notification texts are localized: reschedule them in the new language.
    await ref.read(reminderSyncProvider).resyncAll();
  }

  Future<void> _pickReminder(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final minutes = await showOptionsSheet<int>(
      context,
      title: l10n.settingsDefaultReminder,
      selected: ref.read(settingsProvider).defaultReminderMinutes,
      options: [for (final m in AppDefaults.reminderChoices) (m, context.reminderLabel(m))],
    );
    if (minutes != null) await ref.read(settingsProvider.notifier).setDefaultReminderMinutes(minutes);
  }

  Future<void> _pickFirstDay(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final day = await showOptionsSheet<int>(
      context,
      title: l10n.settingsFirstDay,
      selected: ref.read(settingsProvider).firstDayOfWeek,
      options: [
        for (final d in const [Weekday.saturday, Weekday.sunday, Weekday.monday])
          (d, fmt.weekdayOfIndex(d)),
      ],
    );
    if (day != null) await ref.read(settingsProvider.notifier).setFirstDayOfWeek(day);
  }

  Future<void> _togglePin(BuildContext context, WidgetRef ref, bool on) async {
    final l10n = context.l10n;
    final controller = ref.read(settingsProvider.notifier);
    if (on) {
      final pin = await showSetPinSheet(context);
      if (pin == null) return;
      await controller.enableLock(LockService.hashPin(pin));
      ref.read(lockControllerProvider.notifier).unlock();
      if (context.mounted) showAppSnackBar(context, l10n.pinEnabled);
    } else {
      await controller.disableLock();
      ref.read(lockControllerProvider.notifier).unlock();
      if (context.mounted) showAppSnackBar(context, l10n.pinDisabled);
    }
  }

  Future<void> _toggleBiometric(BuildContext context, WidgetRef ref, bool on) async {
    final l10n = context.l10n;
    if (!on) {
      await ref.read(settingsProvider.notifier).setBiometricEnabled(false);
      return;
    }
    final service = ref.read(lockServiceProvider);
    if (!await service.canUseBiometrics()) {
      if (context.mounted) showAppSnackBar(context, l10n.biometricUnavailable);
      return;
    }
    final ok = await service.authenticate(l10n.lockBiometricReason);
    if (ok) await ref.read(settingsProvider.notifier).setBiometricEnabled(true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final t = context.tokens;
    final settings = ref.watch(settingsProvider);
    final profile = ref.watch(profileProvider).valueOrNull;
    final semester = ref.watch(activeSemesterProvider).valueOrNull;
    final controller = ref.read(settingsProvider.notifier);

    final majorLine = [
      if (profile != null && profile.major.isNotEmpty) profile.major,
      if (profile != null && profile.faculty.isNotEmpty) profile.faculty,
      if (semester?.gpa != null) l10n.gpaValue(fmt.decimal(semester!.gpa!)),
    ].join(' • ');

    return Scaffold(
      body: Column(
        children: [
          AppTopBar(
            title: l10n.profileTitle,
            subtitle: l10n.profileSubtitle,
            actions: [
              IconButton(
                tooltip: l10n.profileEdit,
                icon: Icon(Icons.edit_outlined, color: t.primary),
                onPressed: () => context.push(Routes.profileEdit),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 32),
              children: [
                AppCard(
                  onTap: () => context.push(Routes.profileEdit),
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
                  child: Row(
                    children: [
                      _Avatar(path: profile?.photoPath),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (profile?.name.isNotEmpty ?? false) ? profile!.name : l10n.profileNoName,
                              style: context.text.titleMedium?.copyWith(fontSize: 15),
                            ),
                            if (majorLine.isNotEmpty) Text(majorLine, style: context.text.bodySmall),
                            if (profile?.studentId != null && profile!.studentId!.isNotEmpty)
                              Text(
                                l10n.studentIdValue(fmt.n(profile.studentId!)),
                                style: context.text.labelMedium?.copyWith(color: t.primary),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                SettingRow(
                  icon: Icons.palette_outlined,
                  title: l10n.settingsTheme,
                  trailing: _ThemeSegmented(
                    value: settings.themeMode,
                    onChanged: controller.setThemeMode,
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                SettingRow(
                  icon: Icons.event_note_outlined,
                  title: l10n.semestersTitle,
                  subtitle: semester == null ? l10n.noActiveSemester : l10n.activeSemesterValue(semester.title),
                  trailing: _chevron(context),
                  onTap: () => context.push(Routes.semesters),
                ),
                const SizedBox(height: AppSpacing.s12),
                SettingRow(
                  icon: Icons.language_rounded,
                  title: l10n.settingsLanguage,
                  subtitle: settings.isPersian ? l10n.languagePersianLong : l10n.languageEnglishLong,
                  trailing: _chevron(context),
                  onTap: () => _pickLanguage(context, ref),
                ),
                const SizedBox(height: AppSpacing.s12),
                SettingRow(
                  icon: Icons.storage_rounded,
                  title: l10n.dataTitleShort,
                  subtitle: l10n.dataSubtitleShort,
                  trailing: _chevron(context),
                  onTap: () => context.push(Routes.data),
                ),
                const SizedBox(height: AppSpacing.s16),
                GroupLabel(l10n.settingsNotificationsGroup),
                const SizedBox(height: AppSpacing.s8),
                SettingRow(
                  icon: Icons.notifications_active_outlined,
                  title: l10n.settingsNotifications,
                  subtitle: l10n.settingsNotificationsHint,
                  trailing: Switch(
                    value: settings.notificationsEnabled,
                    onChanged: (v) => _toggleNotifications(context, ref, v),
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                SettingRow(
                  icon: Icons.alarm_rounded,
                  title: l10n.settingsDefaultReminder,
                  subtitle: context.reminderLabel(settings.defaultReminderMinutes),
                  trailing: _chevron(context),
                  onTap: () => _pickReminder(context, ref),
                ),
                const SizedBox(height: AppSpacing.s12),
                SettingRow(
                  icon: Icons.alarm_on_outlined,
                  title: l10n.settingsExactAlarms,
                  subtitle: l10n.settingsExactAlarmsHint,
                  trailing: _chevron(context),
                  onTap: () => ref.read(notificationServiceProvider).requestExactAlarmPermission(),
                ),
                const SizedBox(height: AppSpacing.s12),
                SettingRow(
                  icon: Icons.view_week_outlined,
                  title: l10n.settingsFirstDay,
                  subtitle: fmt.weekdayOfIndex(settings.firstDayOfWeek),
                  trailing: _chevron(context),
                  onTap: () => _pickFirstDay(context, ref),
                ),
                const SizedBox(height: AppSpacing.s16),
                GroupLabel(l10n.settingsSecurityGroup),
                const SizedBox(height: AppSpacing.s8),
                SettingRow(
                  icon: Icons.lock_outline_rounded,
                  title: l10n.settingsPin,
                  subtitle: settings.lockEnabled ? l10n.stateOn : l10n.stateOff,
                  trailing: Switch(
                    value: settings.lockEnabled,
                    onChanged: (v) => _togglePin(context, ref, v),
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                SettingRow(
                  icon: Icons.fingerprint_rounded,
                  iconColor: t.secondary,
                  title: l10n.settingsBiometric,
                  subtitle: settings.lockEnabled ? l10n.settingsBiometricHint : l10n.settingsBiometricNeedsPin,
                  trailing: Switch(
                    value: settings.biometricEnabled,
                    onChanged: settings.lockEnabled ? (v) => _toggleBiometric(context, ref, v) : null,
                  ),
                ),
                const SizedBox(height: AppSpacing.s24),
                Center(child: Text(l10n.aboutVersion, style: context.text.labelSmall)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chevron(BuildContext context) => Icon(
        Directionality.of(context) == TextDirection.rtl
            ? Icons.chevron_left_rounded
            : Icons.chevron_right_rounded,
        color: context.tokens.onSurfaceVariant,
      );
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final hasPhoto = ImageStore.exists(path);
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: t.primaryContainer,
        shape: BoxShape.circle,
        image: hasPhoto ? DecorationImage(image: FileImage(File(path!)), fit: BoxFit.cover) : null,
      ),
      child: hasPhoto ? null : Icon(Icons.person_rounded, color: t.primary, size: 26),
    );
  }
}

/// ThemeSegmented (SCR_06): Light · Dark · System.
class _ThemeSegmented extends StatelessWidget {
  const _ThemeSegmented({required this.value, required this.onChanged});

  final ThemeMode value;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final options = [
      (ThemeMode.light, l10n.themeLight),
      (ThemeMode.dark, l10n.themeDark),
      (ThemeMode.system, l10n.themeSystem),
    ];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: t.surfaceVariant,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: t.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final o in options)
            Semantics(
              selected: o.$1 == value,
              button: true,
              child: Material(
                color: o.$1 == value ? t.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.xs),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                  onTap: () => onChanged(o.$1),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 5),
                    child: Text(
                      o.$2,
                      style: context.text.labelSmall?.copyWith(
                        color: o.$1 == value ? t.primary : t.onSurfaceVariant,
                        fontWeight: o.$1 == value ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
