import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/l10n_ext.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/typography.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/inputs.dart';
import '../../data/providers.dart';

/// SCR_Sup_01 (welcome) + SCR_Sup_02 (language, theme, name, semester).
/// Skippable; shown once (settings.onboardingDone).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  final _name = TextEditingController();
  final _semester = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill from the demo data so the fields show what will be kept.
    Future.microtask(() async {
      final semester = await ref.read(semesterRepositoryProvider).active();
      if (semester != null && mounted && _semester.text.isEmpty) _semester.text = semester.title;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _semester.dispose();
    super.dispose();
  }

  Future<void> _skip() async {
    await ref.read(notificationServiceProvider).requestPermission();
    await ref.read(settingsProvider.notifier).completeOnboarding();
  }

  Future<void> _finish() async {
    setState(() => _saving = true);
    final name = _name.text.trim();
    if (name.isNotEmpty) await ref.read(profileRepositoryProvider).saveName(name);
    final title = _semester.text.trim();
    if (title.isNotEmpty) await ref.read(semesterRepositoryProvider).renameActive(title);
    final notifications = ref.read(notificationServiceProvider);
    await notifications.requestPermission();
    await ref.read(reminderSyncProvider).resyncAll();
    await ref.read(settingsProvider.notifier).completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      backgroundColor: t.background,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: _step == 0 ? _welcome(context) : _setup(context),
        ),
      ),
    );
  }

  Widget _welcome(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return LayoutBuilder(
      key: const ValueKey('welcome'),
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(24, 48, 24, 32),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 80),
          child: Column(
            children: [
              Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(color: t.primaryContainer, shape: BoxShape.circle),
                padding: const EdgeInsets.all(26),
                child: Image.asset('assets/images/logo.png'),
              ),
              const SizedBox(height: AppSpacing.s24),
              Text(l10n.appBrandName, style: context.text.displaySmall),
              const SizedBox(height: AppSpacing.s12),
              Text(
                l10n.onboardingTagline,
                textAlign: TextAlign.center,
                style: context.text.titleSmall?.copyWith(fontSize: 15, color: t.primary),
              ),
              const SizedBox(height: AppSpacing.s16),
              Text(
                l10n.onboardingDescription,
                textAlign: TextAlign.center,
                style: context.text.bodyMedium?.copyWith(fontSize: 13, color: t.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.s48),
              PrimaryButton(
                label: l10n.onboardingStart,
                height: 52,
                onPressed: () => setState(() => _step = 1),
              ),
              const SizedBox(height: AppSpacing.s12),
              TextButton(
                onPressed: _skip,
                child: Text(
                  l10n.onboardingSkip,
                  style: context.text.labelMedium?.copyWith(
                    fontSize: 12,
                    color: t.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _setup(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    return SingleChildScrollView(
      key: const ValueKey('setup'),
      padding: const EdgeInsetsDirectional.fromSTEB(24, 32, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.onboardingSetupTitle, style: context.text.headlineMedium),
          const SizedBox(height: AppSpacing.s8),
          Text(
            l10n.onboardingSetupDescription,
            style: context.text.bodyMedium?.copyWith(fontSize: 13, color: t.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.s20),
          _LanguageOption(
            selected: settings.languageCode == 'fa',
            title: l10n.languagePersianLong,
            subtitle: l10n.languagePersianHint,
            fontFamily: AppFonts.persian,
            onTap: () => controller.setLanguage('fa'),
          ),
          const SizedBox(height: AppSpacing.s16),
          _LanguageOption(
            selected: settings.languageCode == 'en',
            title: l10n.languageEnglishLong,
            subtitle: l10n.languageEnglishHint,
            fontFamily: AppFonts.latin,
            onTap: () => controller.setLanguage('en'),
          ),
          const SizedBox(height: AppSpacing.s20),
          Text(l10n.onboardingThemeLabel, style: context.text.titleSmall?.copyWith(fontSize: 14)),
          const SizedBox(height: AppSpacing.s12),
          Row(
            children: [
              Expanded(
                child: _ThemeTile(
                  label: l10n.themeLight,
                  icon: Icons.light_mode_rounded,
                  selected: settings.themeMode == ThemeMode.light,
                  colors: AppColorTokens.light,
                  onTap: () => controller.setThemeMode(ThemeMode.light),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: _ThemeTile(
                  label: l10n.themeDark,
                  icon: Icons.dark_mode_rounded,
                  selected: settings.themeMode == ThemeMode.dark,
                  colors: AppColorTokens.dark,
                  onTap: () => controller.setThemeMode(ThemeMode.dark),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: _ThemeTile(
                  label: l10n.themeSystem,
                  icon: Icons.brightness_auto_rounded,
                  selected: settings.themeMode == ThemeMode.system,
                  colors: context.tokens,
                  onTap: () => controller.setThemeMode(ThemeMode.system),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s20),
          AppTextField(
            controller: _name,
            label: l10n.onboardingNameLabel,
            hint: l10n.onboardingNameHint,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.s12),
          AppTextField(
            controller: _semester,
            label: l10n.onboardingSemesterLabel,
            hint: l10n.semesterTitleHint,
          ),
          const SizedBox(height: AppSpacing.s24),
          PrimaryButton(
            label: l10n.onboardingFinish,
            height: 52,
            loading: _saving,
            onPressed: _finish,
          ),
          const SizedBox(height: AppSpacing.s8),
          TextButton(
            onPressed: () => setState(() => _step = 0),
            child: Text(l10n.actionBack),
          ),
        ],
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.fontFamily,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String subtitle;
  final String fontFamily;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? t.primaryContainer : t.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: selected ? t.primary : t.outlineVariant),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: context.text.titleSmall?.copyWith(
                          fontFamily: fontFamily,
                          fontSize: 14,
                          color: selected ? t.onPrimaryContainer : t.onSurface,
                        ),
                      ),
                      Text(subtitle, style: context.text.bodySmall?.copyWith(fontFamily: fontFamily)),
                    ],
                  ),
                ),
                Icon(
                  selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                  color: selected ? t.primary : t.outline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;

  /// The palette the tile previews (light tile is light, dark tile is dark).
  final AppColorTokens colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: selected ? t.primary : colors.outlineVariant, width: selected ? 1.5 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: SizedBox(
            height: 90,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: colors.primary),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleSmall?.copyWith(fontSize: 12, color: colors.onSurface),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
